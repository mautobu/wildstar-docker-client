#!/usr/bin/env bash
sudo curl -fsSL https://bezgelor.com/downloads/bezgelor-linux.sh > /config/wildstar/bezgelor-linux.sh
sudo chmod +x /config/wildstar/bezgelor-linux.sh
sudo -u abc /config/wildstar/bezgelor-linux.sh install --client-dir /client --yes
sudo chmod 755 /config/wildstar* -Rf
sudo chown -R abc:abc /config/wildstar*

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

if  [ ${SEED:-true} == "true" ]; then
  aria2c /config/bloodborne/Bloodborne_GOTY_Patch_PKGS_archive.torrent --enable-dht=true > /dev/null 2>&1 &
fi
