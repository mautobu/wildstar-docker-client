FROM ghcr.io/linuxserver/baseimage-selkies:ubunturesolute

ENV TITLE="Wildstar Client"

RUN sudo add-apt-repository universe && sudo dpkg --add-architecture i386 && sudo apt-get update

RUN sudo apt install -y libvulkan-dev zlib1g-dev libsdl2-dev nano libvulkan-dev vulkan-tools libsdl3-dev libvulkan-dev vulkan-tools \
    libc6-dev-i386 libvulkan1:i386 mesa-vulkan-drivers:i386 libvulkan1:i386
RUN sudo apt remove --allow-remove-essential -y libnvidia-gl-580:amd64 libnvidia-egl-xcb1:amd64 2>/dev/null || true && \
    sudo apt remove --allow-remove-essential -y libnvidia-gl-580:i386 libnvidia-egl-xcb1:i386 2>/dev/null || true && \
    sudo apt install -y libnvidia-gl-570 libnvidia-gl-570:i386 --no-install-recommends 2>&1 || true
RUN sudo apt-get clean

RUN sudo mkdir -p /config/wildstar
RUN sudo mkdir -p /config/wildstar /run/user/1000 && \
    sudo chown abc:abc /run/user/1000 && \
    sudo chmod 700 /run/user/1000

RUN sudo rm /defaults/autostart /defaults/autostart_wayland /defaults/startwm.sh /defaults/startwm_wayland.sh
COPY /root /

RUN sudo chmod 755 /usr/local/bin/bezgelor-proton-play

# Set up paths for Proton and Wine prefix
ENV INSTALL_REL='drive_c/Program Files (x86)/NCSOFT/WildStar' \
    UMU_REPO="Open-Wine-Components/umu-launcher" \
    XDG_DATA_HOME=/config/.local/share \
    XDG_CONFIG_HOME=/config/.config

# Create necessary directories and preload Proton
RUN sudo mkdir -p /config/wildstar /config/.local/share/wildstar/logs /config/.config/wildstar && \
    sudo chown -R abc:abc /config && \
    sudo -u abc bash -c ' \
      export WINEPREFIX=/config/.local/share/wildstar/prefix \
      export GAMEID=umu-default \
      export PROTONPATH=GE-Proton \
      export LOG_DIR=/config/.local/share/wildstar/logs && \
      mkdir -p "$WINEPREFIX" "$LOG_DIR" && \
      umu-run wineboot -u \
    ' || true

EXPOSE 3001

RUN sudo sysctl kernel.unprivileged_userns_clone=1

VOLUME /config