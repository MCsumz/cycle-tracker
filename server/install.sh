#!/bin/sh
# Installs or updates the home server as a systemd service: sudo sh install.sh
# It gets its own user, folder and port.
set -eu
cd "$(dirname "$0")"
[ "$(id -u)" -eq 0 ] || { echo "Please run with sudo: sudo sh $0"; exit 1; }

NAME=cycle-tracker-sync
DATA=/var/lib/$NAME
PORT=47475
id $NAME >/dev/null 2>&1 ||
  useradd --system --home "$DATA" --shell /usr/sbin/nologin $NAME
install -d -o $NAME -g $NAME -m 700 "$DATA"
install -D -m 755 cycle_tracker_sync.py /opt/$NAME/cycle_tracker_sync.py

if [ ! -f "$DATA/config.json" ]; then
  echo "Choose a passphrase. Enter the same one in the app."
  runuser -u $NAME -- python3 /opt/$NAME/cycle_tracker_sync.py init --data "$DATA"
fi

install -m 644 $NAME.service /etc/systemd/system/$NAME.service
systemctl daemon-reload
systemctl enable $NAME >/dev/null
systemctl restart $NAME

if command -v ufw >/dev/null 2>&1 && ufw status | grep -q "Status: active"; then
  for net in 192.168.0.0/16 10.0.0.0/8 172.16.0.0/12; do
    ufw allow from "$net" to any port $PORT proto tcp comment "Cycle Tracker" >/dev/null
  done
  echo "Firewall: port $PORT opened for the home network only."
fi

sleep 1
systemctl --no-pager --lines=5 status $NAME || true
ADDR=$(hostname -I | tr ' ' '\n' | grep -E '^(192\.168\.|10\.|172\.(1[6-9]|2[0-9]|3[01])\.)' | head -n 1)
echo
echo "Done. In the app: More -> Automatic at home -> address ${ADDR:-$(hostname)} and the passphrase."
