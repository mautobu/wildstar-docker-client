#!/usr/bin/env bash
sudo curl -fsSL https://bezgelor.com/downloads/bezgelor-linux.sh > /config/wildstar/bezgelor-linux.sh
sudo curl https://bezgelor.com/downloads/field-kit.zip -o /tmp/field-kit.zip
sudo chmod +x /config/wildstar/bezgelor-linux.sh
sudo -u abc /config/wildstar/bezgelor-linux.sh install --client-dir /client --yes --no-warmup --no-packages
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
video.maxQualityLevel=4
video.useHDR=false
video.antiAliasingType=0
video.enableAntialiasingFiltering=false
video.enableMorphTargets=true
video.enableParticles=true
video.enableTerrainDetail=true
video.enableTerrainTextures=true
video.enableTerrainTessellation=false
video.enableHeightfieldShadows=true
video.enableLightmapping=true
video.enableReflections=true
video.enableReflectionCubemaps=true
video.enableShadows=true
video.enableSoftShadows=false
video.enableSpecialEffects=true
video.enableTransparencyAA=false
video.enableVolumetricLighting=false
video.enableWaterInteraction=true
video.enableWaterReflections=true
video.enableWindowReflections=false
video.enableDepthOfField=false
video.enableMotionBlur=false
video.fieldOfView=50
video.textureFilter=1
video.renderDistance=3
video.shadowMapResolution=1
video.particleQuality=2
video.groundFXQuality=2
video.targetFramerate=60
video.vsyncFrameLatency=1
video.targetResolution=0
video.useScreenSpaceReflections=false
video.enableVolumetricFog=false
video.enableScreenSpaceAmbientOcclusion=false
video.enableHeightfieldShadows=true
video.enableLensFlare=true
video.enablePostProcessing=true
video.enableDOF=false
video.enableMotionBlur=false
video.enableColorGrading=false
video.enableBrightness=true
audio.eventMasterVolume=100
audio.musicVolume=100
audio.effectVolume=100
audio.characterVolume=100
audio.enableMusic=true
audio.enableEffects=true
audio.enableCharacterAudio=true
audio.enableUIAudio=true
audio.enableInWorldAudio=true
audio.enableVoiceChat=true
interface.largeUI=false
interface.enableDebugUI=false
interface.enableCombatText=true
interface.enableFloatingDamage=true
interface.enableQuestTracker=true
interface.enableActionBars=true
interface.enableMinimap=true
interface.enableWorldMap=true
graphics.renderingMode=1
graphics.useLinearColorSpace=false
graphics.enableThreadedRendering=true
graphics.enableDeferredShading=false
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
