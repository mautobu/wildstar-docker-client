#!/usr/bin/env bash
sudo curl -fsSL https://bezgelor.com/downloads/bezgelor-linux.sh > /config/wildstar/bezgelor-linux.sh
sudo curl https://bezgelor.com/downloads/field-kit.zip -o /tmp/field-kit.zip
sudo chmod +x /config/wildstar/bezgelor-linux.sh
sudo -u abc /config/wildstar/bezgelor-linux.sh install --client-dir /client --yes
sudo unzip /tmp/field-kit.zip -d /config/wildstar-data/bezgelor/prefix/drive_c/users/steamuser/AppData/Roaming/NCSOFT/WildStar/Addons/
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

# Start DE
if [ "${SELKIES_DESKTOP,,}" == "true" ]; then
  exec dbus-launch --exit-with-session /usr/bin/openbox-session > /dev/null 2>&1 &
  OPENBOX_PID=$!
  sleep 1
  sudo -u abc /usr/local/bin/bezgelor-proton-play > /tmp/bezgelor-proton.log 2>&1 &
  selkies-desktop
  kill $OPENBOX_PID
else
  sudo -u abc /usr/local/bin/bezgelor-proton-play > /tmp/bezgelor-proton.log 2>&1 &
  exec dbus-launch --exit-with-session /usr/bin/openbox-session > /dev/null 2>&1
fi
