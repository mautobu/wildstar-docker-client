FROM ghcr.io/linuxserver/baseimage-selkies:ubunturesolute

ENV TITLE="Wildstar Client"

RUN sudo add-apt-repository universe && sudo dpkg --add-architecture i386 && sudo apt-get update

RUN sudo apt install -y libvulkan-dev zlib1g-dev libsdl2-dev nano libvulkan-dev vulkan-tools libsdl3-dev libvulkan-dev vulkan-tools \
    libc6-dev-i386 libvulkan1:i386 mesa-vulkan-drivers:i386 libvulkan1:i386 xserver-common libunwind8 libmspack0t64

# The NVIDIA container runtime injects the host's 64-bit driver libraries at start-up, so none are installed here.
# It cannot inject 32-bit ones (the host has none), and they must match the host kernel module exactly. Ubuntu 26.04
# has no 570 packages (libnvidia-gl-570 is a transitional package for 580), so take them from NVIDIA's installer.
# NVIDIA_DRIVER_VERSION must equal the host's driver version (nvidia-smi).
ARG NVIDIA_DRIVER_VERSION=570.133.07
ARG NVIDIA_DRIVER_SHA256=2d43e64c581be5ef554de9888b1aa90037ef6d45f54284d3d9dcedc08dc4dc26
RUN cd /tmp && \
    curl -fsSLO https://us.download.nvidia.com/XFree86/Linux-x86_64/${NVIDIA_DRIVER_VERSION}/NVIDIA-Linux-x86_64-${NVIDIA_DRIVER_VERSION}.run && \
    echo "${NVIDIA_DRIVER_SHA256}  NVIDIA-Linux-x86_64-${NVIDIA_DRIVER_VERSION}.run" | sha256sum -c - && \
    sh NVIDIA-Linux-x86_64-${NVIDIA_DRIVER_VERSION}.run -x && \
    cd NVIDIA-Linux-x86_64-${NVIDIA_DRIVER_VERSION}/32 && \
    sudo install -m 755 -t /usr/lib/i386-linux-gnu \
        libGLX_nvidia.so.${NVIDIA_DRIVER_VERSION} libEGL_nvidia.so.${NVIDIA_DRIVER_VERSION} \
        libGLESv1_CM_nvidia.so.${NVIDIA_DRIVER_VERSION} libGLESv2_nvidia.so.${NVIDIA_DRIVER_VERSION} \
        libnvidia-eglcore.so.${NVIDIA_DRIVER_VERSION} libnvidia-glcore.so.${NVIDIA_DRIVER_VERSION} \
        libnvidia-glsi.so.${NVIDIA_DRIVER_VERSION} libnvidia-glvkspirv.so.${NVIDIA_DRIVER_VERSION} \
        libnvidia-gpucomp.so.${NVIDIA_DRIVER_VERSION} libnvidia-tls.so.${NVIDIA_DRIVER_VERSION} \
        libnvidia-allocator.so.${NVIDIA_DRIVER_VERSION} && \
    sudo ldconfig && \
    cd / && rm -rf /tmp/NVIDIA-Linux-x86_64-${NVIDIA_DRIVER_VERSION}*

RUN sudo apt install -y cabextract unzip p7zip-full curl wget xvfb
RUN sudo apt clean

RUN sudo mkdir -p /config/wildstar /config/wildstar-data/bezgelor/prefix{,123} 
RUN sudo mkdir -p /config/wildstar /run/user/1000 && \
    sudo chown abc:abc /run/user/1000 /config && \
    sudo chmod 700 /run/user/1000
    
# Disabled: this cannot work at build time. The URL below is an HTML page rather than winetricks, the image has no
# `wine` for winetricks to drive (the game uses Proton's), and /config is a volume whose existing contents shadow
# anything baked in here. Proton already ships DXVK and VKD3D. If d3dcompiler_47 / vcrun2022 are wanted, install them
# at runtime into the live prefix with Proton's own wine.
# RUN curl -fsSL https://githubusercontent.com -k -o /usr/local/bin/winetricks \
#     && chmod +x /usr/local/bin/winetricks
#
# RUN sudo -u abc WINEPREFIX=/config/wildstar-data/bezgelor/prefix xvfb-run -a /usr/local/bin/winetricks -q dxvk vkd3d vcrun2022 d3dcompiler_47

RUN sudo rm /defaults/autostart /defaults/autostart_wayland /defaults/startwm.sh /defaults/startwm_wayland.sh
COPY /root /

RUN sudo chmod 755 /usr/local/bin/bezgelor-proton-play /usr/local/bin/wildstar-apply-fonts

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