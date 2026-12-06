FROM ghcr.io/linuxserver/baseimage-selkies:ubunturesolute

ENV TITLE="Wildstar Client"
    
RUN sudo add-apt-repository universe && sudo dpkg --add-architecture i386 && sudo apt-get update

RUN sudo apt install -y libvulkan-dev zlib1g-dev libsdl2-dev nano libvulkan-dev vulkan-tools libsdl3-dev libvulkan-dev vulkan-tools libc6-dev-i386 libvulkan1:i386 mesa-vulkan-drivers:i386
RUN sudo apt-get clean

RUN sudo mkdir -p /config/wildstar
RUN sudo mkdir -p /config/wildstar /run/user/1000 && \
    sudo chown abc:abc /run/user/1000 && \
    sudo chmod 700 /run/user/1000

RUN sudo rm /defaults/autostart /defaults/autostart_wayland /defaults/startwm.sh /defaults/startwm_wayland.sh
COPY /root /

RUN sudo chmod 755 /usr/local/bin/bezgelor-proton-play

RUN INSTALL_REL='drive_c/Program Files (x86)/NCSOFT/WildStar' && \
    UMU_REPO="Open-Wine-Components/umu-launcher" && \
    run mkdir -p "$PREFIX" "$LOG_DIR" && \
    with_progress "preparing Proton and the prefix" "$LOG_DIR/prefix-setup.log" \
    env WINEPREFIX="$PREFIX" GAMEID=umu-default PROTONPATH=GE-Proton "$umu" wineboot -u || problem "the Proton setup failed; see $LOG_DIR/prefix-setup.log. Check the network connection and run this installer again."



EXPOSE 3001

RUN sudo sysctl kernel.unprivileged_userns_clone=1

RUN sudo chown -R abc:abc /config/wildstar



VOLUME /config