#!/usr/bin/env bash
set -euo pipefail

image="${1:-ubuntu:wildstar-client}"
docker run --rm -i --entrypoint bash "$image" -s <<'TEST'
set -euo pipefail
mkdir -p /tmp/data/bezgelor /tmp/client/Client64 /tmp/proton /run/user/1000
touch /tmp/data/bezgelor/wildstar-start.exe
export XDG_DATA_HOME=/tmp/data CLIENT_LOCATION=/tmp/client PROTON_DIR=/tmp/proton

cat > /tmp/proton/proton <<'PROTON'
#!/usr/bin/env bash
echo launch >> /tmp/launches
while [[ ! -f /tmp/close-game ]]; do sleep 0.1; done
rm /tmp/close-game
PROTON
chmod +x /tmp/proton/proton

# Simulate an existing Openbox autostart winning the race.
/usr/local/bin/bezgelor-proton-play > /tmp/legacy.log 2>&1 &
legacy=$!
for _ in {1..50}; do [[ -f /tmp/launches ]] && break; sleep 0.1; done
[[ -f /tmp/launches ]]
/usr/local/bin/wildstar-supervise > /tmp/supervisor.log 2>&1 &
supervisor=$!
for _ in {1..50}; do grep -q "already launching or running" /tmp/supervisor.log && break; sleep 0.1; done
grep -q "already launching or running" /tmp/supervisor.log
[[ $(wc -l < /tmp/launches) -eq 1 ]]
touch /tmp/close-game
wait "$legacy"
for _ in {1..100}; do [[ $(wc -l < /tmp/launches) -eq 2 ]] && break; sleep 0.1; done
[[ $(wc -l < /tmp/launches) -eq 2 ]]
kill -TERM "$supervisor"
wait "$supervisor"
if flock -n /run/user/1000/wildstar-game.lock true; then
    echo "Game lock released while the game is still running" >&2
    exit 1
fi
touch /tmp/close-game
for _ in {1..50}; do flock -n /run/user/1000/wildstar-game.lock true && break; sleep 0.1; done
flock -n /run/user/1000/wildstar-game.lock true
sleep 3
[[ $(wc -l < /tmp/launches) -eq 2 ]]

cat > /tmp/proton/proton <<'PROTON'
#!/usr/bin/env bash
exit 1
PROTON
/usr/local/bin/wildstar-supervise > /tmp/backoff.log 2>&1 &
supervisor=$!
for _ in {1..90}; do grep -q "restarting in 8 seconds" /tmp/backoff.log && break; sleep 0.1; done
grep -q "status 1; restarting in 2 seconds" /tmp/backoff.log
grep -q "status 1; restarting in 4 seconds" /tmp/backoff.log
grep -q "status 1; restarting in 8 seconds" /tmp/backoff.log
kill -TERM "$supervisor"
wait "$supervisor"
flock -n /run/user/1000/wildstar-supervisor.lock true
echo "Supervision tests passed"
TEST
