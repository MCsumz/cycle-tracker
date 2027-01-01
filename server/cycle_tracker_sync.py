#!/usr/bin/env python3
"""Home server for Cycle Tracker.

Keeps an encrypted copy of the data on the home network so that two phones stay
the same. The server only ever sees ciphertext (AES-256-GCM): the phones derive
the key from the passphrase and never send it. Merging happens on the phones.

Standard library only, Python 3.8 or later:

    python3 cycle_tracker_sync.py init   --data DIR
    python3 cycle_tracker_sync.py serve  --data DIR [--port 47475]
    python3 cycle_tracker_sync.py status --data DIR

A frame is "CTSY", a 4 byte big endian length, the content. The server starts
with a random number, the phone proves the passphrase with an HMAC over it.

On a second port, 48475, it takes the same frames within a WebSocket, for a tunnel
such as Cloudflare's that runs on this computer. Only this computer reaches that
port. Whoever does not know the path, which comes from the passphrase, gets nothing
but 404.
"""

import argparse
import asyncio
import base64
import datetime
import getpass
import hashlib
import hmac
import json
import os
import re
import secrets
import struct
import sys
import tempfile
import time

MAGIC = b"CTSY"
HEADER = struct.Struct(">4sI")
DEFAULT_PORT = 47475
WEB_OFFSET = 1000
AUTH_SALT = b"Cycle Tracker home sync auth v1"
KDF_ITERATIONS = 150_000
KEEP_HISTORY = 30
LOG_LENGTH = 10
MAX_JSON = 64 * 1024
MAX_BUNDLE = 32 * 1024 * 1024
TIMEOUT = 15
MAX_CONNECTIONS = 20
PIECE = 64 * 1024
MAX_PIECE = 1024 * 1024
# So many wrong paths or passphrases through the tunnel within so many seconds,
# then nobody gets in that way for a while. At home it goes on.
MAX_WRONG = 10
WRONG_WINDOW = 600


def now():
    return datetime.datetime.now(datetime.timezone.utc).isoformat(timespec="seconds")


def log(text):
    print(now(), text, flush=True)


class Store:
    def __init__(self, folder):
        self.folder = folder
        self.config_path = os.path.join(folder, "config.json")
        self.state_path = os.path.join(folder, "state.json")
        self.versions = os.path.join(folder, "versions")

    def write(self, path, data):
        """Writes all or nothing, even if the power fails."""
        os.makedirs(os.path.dirname(path), exist_ok=True)
        fd, tmp = tempfile.mkstemp(dir=os.path.dirname(path))
        try:
            with os.fdopen(fd, "wb") as f:
                f.write(data)
                f.flush()
                os.fsync(f.fileno())
            os.replace(tmp, path)
        except BaseException:
            if os.path.exists(tmp):
                os.remove(tmp)
            raise

    def state(self):
        try:
            with open(self.state_path, encoding="utf-8") as f:
                state = json.load(f)
        except FileNotFoundError:
            state = {"version": 0, "lineage": None, "updatedAt": None, "updatedBy": None}
        # Written by an older version: only the last upload is known.
        if "log" not in state:
            state["log"] = [[state["updatedAt"], state["updatedBy"]]] if state["version"] else []
        return state

    def bundle_path(self, version):
        return os.path.join(self.versions, "%08d.bin" % version)

    def bundle(self, version):
        with open(self.bundle_path(version), "rb") as f:
            return f.read()

    def save(self, payload, device):
        old = self.state()
        at = now()
        state = {
            "version": old["version"] + 1,
            "lineage": old["lineage"] or secrets.token_hex(12),
            "updatedAt": at,
            "updatedBy": device,
            # The last uploads, newest first: [time, device].
            "log": ([[at, device]] + old["log"])[:LOG_LENGTH],
        }
        # The content first, then the reference to it.
        self.write(self.bundle_path(state["version"]), payload)
        self.write(self.state_path, json.dumps(state).encode())
        for name in sorted(os.listdir(self.versions))[:-KEEP_HISTORY]:
            os.remove(os.path.join(self.versions, name))
        return state


async def read_frame(reader, limit):
    head = await asyncio.wait_for(reader.readexactly(HEADER.size), TIMEOUT)
    magic, length = HEADER.unpack(head)
    if magic != MAGIC or length > limit:
        raise ValueError("not a valid frame")
    # The time limit is for each piece: over mobile data a large one takes long.
    data = bytearray()
    while len(data) < length:
        data += await asyncio.wait_for(reader.readexactly(min(PIECE, length - len(data))), TIMEOUT)
    return bytes(data)


async def write_frame(writer, data):
    data = HEADER.pack(MAGIC, len(data)) + data
    for i in range(0, len(data), PIECE):
        writer.write(data[i:i + PIECE])
        await asyncio.wait_for(writer.drain(), TIMEOUT)


async def write_json(writer, obj):
    await write_frame(writer, json.dumps(obj).encode())


class WebStream:
    """What lies within the messages of a WebSocket, as if it were a plain connection."""

    def __init__(self, reader, writer):
        self.reader, self.writer = reader, writer
        self.buffer = bytearray()

    @staticmethod
    def frame(opcode, data):
        n = len(data)
        size = bytes([n]) if n < 126 else b"\x7e" + struct.pack(">H", n) if n < 65536 else b"\x7f" + struct.pack(">Q", n)
        return bytes([0x80 | opcode]) + size + data

    async def message(self):
        first, second = await self.reader.readexactly(2)
        opcode, n = first & 15, second & 127
        # A phone always masks what it sends; no extension was agreed on.
        if first & 0x70 or not second & 0x80:
            raise ValueError("not a valid message")
        if n == 126:
            n = struct.unpack(">H", await self.reader.readexactly(2))[0]
        elif n == 127:
            n = struct.unpack(">Q", await self.reader.readexactly(8))[0]
        if n > (MAX_PIECE if opcode < 8 else 125):
            raise ValueError("message too large")
        mask = await self.reader.readexactly(4)
        data = await self.reader.readexactly(n)
        if n:
            key = (mask * (n // 4 + 1))[:n]
            data = (int.from_bytes(data, "big") ^ int.from_bytes(key, "big")).to_bytes(n, "big")
        if opcode in (0, 2):
            self.buffer += data
        elif opcode == 8:
            raise ConnectionError("closed")
        elif opcode == 9:
            self.writer.write(self.frame(10, data))
        elif opcode != 10:
            raise ValueError("not a valid message")

    async def readexactly(self, n):
        while len(self.buffer) < n:
            await self.message()
        data = bytes(self.buffer[:n])
        del self.buffer[:n]
        return data

    def write(self, data):
        self.writer.write(self.frame(2, data))

    async def drain(self):
        await self.writer.drain()


class Server:
    def __init__(self, store):
        self.store = store
        with open(store.config_path, encoding="utf-8") as f:
            self.auth_key = bytes.fromhex(json.load(f)["authKey"])
        self.lock = asyncio.Lock()
        self.connections = 0
        self.web_connections = 0
        self.wrong = []
        self.web_path = "/" + hmac.new(self.auth_key, b"web path", hashlib.sha256).hexdigest()[:32]

    async def handle(self, reader, writer):
        peer = (writer.get_extra_info("peername") or ["?"])[0]
        self.connections += 1
        try:
            if self.connections <= MAX_CONNECTIONS:
                await self.serve(reader, writer, peer)
        except (asyncio.IncompleteReadError, asyncio.TimeoutError, ConnectionError):
            pass
        except (ValueError, TypeError, AttributeError) as e:
            log("%s: invalid request (%s)" % (peer, e))
        finally:
            self.connections -= 1
            writer.close()

    def shut(self):
        """Too many wrong attempts through the tunnel lately."""
        now = time.monotonic()
        self.wrong = [t for t in self.wrong if now - t < WRONG_WINDOW]
        return len(self.wrong) >= MAX_WRONG

    async def handle_web(self, reader, writer):
        self.web_connections += 1
        try:
            if self.web_connections <= MAX_CONNECTIONS:
                await self.serve_web(reader, writer)
        except (asyncio.IncompleteReadError, asyncio.LimitOverrunError, asyncio.TimeoutError, ConnectionError):
            pass
        except (ValueError, TypeError, AttributeError) as e:
            log("tunnel: invalid request (%s)" % e)
        finally:
            self.web_connections -= 1
            writer.close()

    async def serve_web(self, reader, writer):
        head = await asyncio.wait_for(reader.readuntil(b"\r\n\r\n"), TIMEOUT)
        lines = head.decode("latin-1").split("\r\n")
        method, path, _ = lines[0].split(" ", 2)
        headers = {}
        for line in lines[1:]:
            name, colon, value = line.partition(":")
            if colon:
                headers[name.strip().lower()] = value.strip()
        known = hmac.compare_digest(path.encode(), self.web_path.encode())
        # Anything else is not a phone with another passphrase, only someone who
        # looks for open doors.
        guess = re.fullmatch("/[0-9a-f]{32}", path) is not None
        if guess and not known and not self.shut():
            log("tunnel: wrong passphrase")
            self.wrong.append(time.monotonic())
        key = headers.get("sec-websocket-key")
        if not known or self.shut() or method != "GET" or not key or headers.get("upgrade", "").lower() != "websocket":
            writer.write(b"HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\nConnection: close\r\n\r\n")
            await asyncio.wait_for(writer.drain(), TIMEOUT)
            return
        accept = hashlib.sha1((key + "258EAFA5-E914-47DA-95CA-C5AB0DC85B11").encode()).digest()
        writer.write(
            b"HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\n"
            b"Sec-WebSocket-Accept: " + base64.b64encode(accept) + b"\r\n\r\n"
        )
        stream = WebStream(reader, writer)
        await self.serve(stream, stream, "tunnel")
        writer.write(WebStream.frame(8, struct.pack(">H", 1000)))
        await asyncio.wait_for(writer.drain(), TIMEOUT)

    async def serve(self, reader, writer, peer):
        nonce = secrets.token_bytes(32)
        await write_json(writer, {"service": "cycle-tracker-sync", "nonce": nonce.hex()})
        request = json.loads(await read_frame(reader, MAX_JSON))
        op = str(request.get("op"))
        expected = hmac.new(self.auth_key, nonce + op.encode(), hashlib.sha256).digest()
        if not hmac.compare_digest(bytes.fromhex(request.get("proof", "")), expected):
            log("%s: wrong passphrase" % peer)
            if peer == "tunnel":
                self.wrong.append(time.monotonic())
            await asyncio.sleep(1)
            await write_json(writer, {"ok": False, "error": "auth"})
        elif op == "status":
            await write_json(writer, {"ok": True, **self.store.state()})
        elif op == "pull":
            async with self.lock:
                state = self.store.state()
                data = self.store.bundle(state["version"]) if state["version"] else None
            await write_json(writer, {"ok": True, **state})
            if data is not None:
                await write_frame(writer, data)
        elif op == "push":
            await self.push(request, reader, writer, peer)
        else:
            await write_json(writer, {"ok": False, "error": "bad_request"})

    async def push(self, request, reader, writer, peer):
        base = (request.get("baseVersion"), request.get("lineage"))
        device = str(request.get("device") or "?")[:40]
        async with self.lock:
            state = self.store.state()
            if base != (state["version"], state["lineage"]):
                await write_json(writer, {"ok": False, "error": "conflict"})
                return
            await write_json(writer, {"ok": True})
            saved = self.store.save(await read_frame(reader, MAX_BUNDLE), device)
        log("%s: version %d from %s" % (peer, saved["version"], device))
        await write_json(writer, {"ok": True, **saved})


def init(args):
    store = Store(args.data)
    if os.path.exists(store.config_path) and not args.force:
        sys.exit("Already set up. Use --force to set a new passphrase.")
    if args.passphrase_file:
        with open(args.passphrase_file, encoding="utf-8") as f:
            passphrase = f.read().strip()
    else:
        passphrase = getpass.getpass("Passphrase (at least 8 characters): ")
        if passphrase != getpass.getpass("Again: "):
            sys.exit("The entries differ.")
    if len(passphrase) < 8:
        sys.exit("At least 8 characters.")
    key = hashlib.pbkdf2_hmac("sha256", passphrase.encode(), AUTH_SALT, KDF_ITERATIONS, 32)
    store.write(store.config_path, json.dumps({"authKey": key.hex()}).encode())
    print("Done.")


def serve(args):
    store = Store(args.data)
    if not os.path.exists(store.config_path):
        sys.exit("Run `init` first.")

    async def run():
        app = Server(store)
        server = await asyncio.start_server(app.handle, args.bind, args.port)
        port = args.port + WEB_OFFSET if args.web is None else args.web
        web = None
        if port:
            try:
                web = await asyncio.start_server(app.handle_web, "127.0.0.1", port)
                log("for a tunnel: http://localhost:%d" % port)
            except (OSError, OverflowError) as e:
                # At home it works all the same.
                log("no port %d for a tunnel (%s)" % (port, e))
        log("Cycle Tracker server on port %d" % args.port)
        async with server:
            await server.serve_forever()

    try:
        asyncio.run(run())
    except KeyboardInterrupt:
        pass


def status(args):
    print(json.dumps(Store(args.data).state(), indent=2))


def main():
    parser = argparse.ArgumentParser(description="Home server for Cycle Tracker")
    sub = parser.add_subparsers(dest="command", required=True)
    for name, func in (("init", init), ("serve", serve), ("status", status)):
        p = sub.add_parser(name)
        p.add_argument("--data", required=True)
        p.set_defaults(func=func)
        if name == "init":
            p.add_argument("--passphrase-file")
            p.add_argument("--force", action="store_true")
        if name == "serve":
            p.add_argument("--bind", default="0.0.0.0")
            p.add_argument("--port", type=int, default=DEFAULT_PORT)
            p.add_argument("--web", type=int, help="port for a tunnel, 0 for none; 1000 above the other one by default")
    args = parser.parse_args()
    args.func(args)


if __name__ == "__main__":
    main()
