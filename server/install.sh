#!/bin/sh
# Installs or updates the home server as a systemd service: sudo sh install.sh
# By default it gets its own user and folder. To keep the data inside the folder
# of another service, pass the data folder and the user of that service:
#   sudo sh install.sh /var/lib/other-service/cycle-tracker other-service
set -eu
cd "$(dirname "$0")"
[ "$(id -u)" -eq 0 ] || { echo "Please run with sudo: sudo sh $0"; exit 1; }

NAME=cycle-tracker-sync
UNIT=/etc/systemd/system/$NAME.service
# An update without arguments keeps the folder and user chosen before.
if [ $# -eq 0 ] && [ -f "$UNIT" ]; then
  set -- "$(sed -n 's/^ReadWritePaths=//p' "$UNIT")" "$(sed -n 's/^User=//p' "$UNIT")"
fi
DATA=${1:-/var/lib/$NAME}
RUN_AS=${2:-$NAME}
PORT=47475
if [ $# -eq 0 ]; then
  id $NAME >/dev/null 2>&1 ||
    useradd --system --home "$DATA" --shell /usr/sbin/nologin $NAME
else
  id "$RUN_AS" >/dev/null 2>&1 || { echo "There is no user $RUN_AS"; exit 1; }
  if [ -e "$DATA/config.json" ] && ! grep -qs "cycle-tracker" "$DATA/.service"; then
    echo "$DATA already belongs to another service, please choose a new folder."
    exit 1
  fi
fi
install -d -o "$RUN_AS" -g "$RUN_AS" -m 700 "$DATA"
echo cycle-tracker > "$DATA/.service"
install -D -m 755 cycle_tracker_sync.py /opt/$NAME/cycle_tracker_sync.py

if [ ! -f "$DATA/config.json" ]; then
  echo "Choose a passphrase. Enter the same one in the app."
  runuser -u "$RUN_AS" -- python3 /opt/$NAME/cycle_tracker_sync.py init --data "$DATA"
fi

sed -e "s|^User=.*|User=$RUN_AS|" -e "s|^Group=.*|Group=$RUN_AS|" \
  -e "s|/var/lib/$NAME|$DATA|" \
  $NAME.service > "$UNIT"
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
echo "Done. In the app: More -> Several phones -> Automatic sync -> address ${ADDR:-$(hostname)} and the passphrase."
echo "To sync away from home too, let a tunnel on this computer lead a public address"
echo "to http://localhost:$((PORT + 1000)), without a login page in front of it."
