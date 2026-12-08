#!/usr/bin/env bash
sudo mkdir -p /config/wildstar
sudo chown abc:abc /config/wildstar
sudo install -d -m 700 -o abc -g abc /run/user/1000
if ! sudo curl -fsSL https://bezgelor.com/downloads/bezgelor-linux.sh -o /config/wildstar/bezgelor-linux.sh; then
  echo "Error: could not download the Bezgelor installer." >&2
  exit 1
fi
if ! sudo curl -fsSL https://bezgelor.com/downloads/field-kit.zip -o /tmp/field-kit.zip; then
  echo "Error: could not download the field kit." >&2
  exit 1
fi
sudo chmod +x /config/wildstar/bezgelor-linux.sh
sudo -u abc env XDG_DATA_HOME="${XDG_DATA_HOME:-/config/wildstar-data}" \
  XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-/config/wildstar-config}" \
  /config/wildstar/bezgelor-linux.sh install --client-dir /client --yes --no-warmup --no-packages \
  || echo "Warning: Bezgelor installer reported problems; see the startup log." >&2
ADDONS="/config/wildstar-data/bezgelor/prefix/drive_c/users/steamuser/AppData/Roaming/NCSOFT/WildStar/Addons"
sudo mkdir -p "$ADDONS"
sudo unzip /tmp/field-kit.zip -d "$ADDONS" || echo "Warning: could not extract the field kit." >&2
sudo chmod 755 /config/wildstar* -Rf && sudo chown -R abc:abc /config/wildstar*


TARGET="/config/wildstar-data/bezgelor/prefix/drive_c/users/steamuser/AppData/Roaming/NCSOFT/WildStar/User.ini"
if [ ! -f "$TARGET" ]; then
    mkdir -p "$(dirname "$TARGET")"
    cat << 'EOF' > "$TARGET"
lod.defaults=2
player.doubleTapToDash=true
video.exclusive=true
video.exclusiveDisplayMode=1920,1080,60
video.fullscreen=true
video.verticalSync=false
EOF
fi

sed "s/^video.exclusiveDisplayMode.*/video\.exclusiveDisplayMode\=${SELKIES_MANUAL_WIDTH:-1920},${SELKIES_MANUAL_HEIGHT:-1080},60/"\
  /config/wildstar-data/bezgelor/prefix/drive_c/users/steamuser/AppData/Roaming/NCSOFT/WildStar/User.ini

start_supervisor() {
  sudo -u abc env XDG_DATA_HOME="${XDG_DATA_HOME:-/config/wildstar-data}" \
    CLIENT_LOCATION=/client PROTON_DIR="${PROTON_DIR:-}" \
    /usr/local/bin/wildstar-supervise >> /tmp/bezgelor-proton.log 2>&1 &
  SUPERVISOR_PID=$!
}

SUPERVISOR_PID=
DESKTOP_PID=
OPENBOX_PID=
cleanup() {
  trap - TERM INT HUP
  if [ -n "$SUPERVISOR_PID" ]; then
    kill "$SUPERVISOR_PID" 2>/dev/null || true
    wait "$SUPERVISOR_PID" 2>/dev/null || true
  fi
  if [ -n "$DESKTOP_PID" ]; then
    kill "$DESKTOP_PID" 2>/dev/null || true
    wait "$DESKTOP_PID" 2>/dev/null || true
  fi
  if [ -n "$OPENBOX_PID" ]; then
    kill "$OPENBOX_PID" 2>/dev/null || true
    wait "$OPENBOX_PID" 2>/dev/null || true
  fi
}
trap 'cleanup; exit 0' TERM INT HUP

# Start DE
if [ "${SELKIES_DESKTOP,,}" == "true" ]; then
  dbus-launch --exit-with-session /usr/bin/openbox-session > /dev/null 2>&1 &
  OPENBOX_PID=$!
  sleep 1
  start_supervisor
  selkies-desktop &
  DESKTOP_PID=$!
  wait "$DESKTOP_PID"
  DESKTOP_PID=
else
  start_supervisor
  dbus-launch --exit-with-session /usr/bin/openbox-session > /dev/null 2>&1 &
  OPENBOX_PID=$!
  wait "$OPENBOX_PID"
  OPENBOX_PID=
fi
cleanup
