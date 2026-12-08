FROM ghcr.io/linuxserver/baseimage-selkies:ubunturesolute

ENV TITLE="Wildstar Client"

RUN sudo add-apt-repository universe && sudo dpkg --add-architecture i386 && sudo apt-get update

RUN sudo apt install -y libvulkan-dev vulkan-tools zlib1g-dev libsdl2-dev libsdl3-dev nano \
    libc6-dev-i386 libvulkan1:i386 mesa-vulkan-drivers:i386 xserver-common libunwind8 libmspack0t64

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

RUN sudo apt install -y unzip curl
RUN sudo apt clean

# Keep Proton outside /config so a mounted volume cannot hide it.
ARG GE_PROTON_VERSION=GE-Proton11-16
ARG GE_PROTON_SHA256=dc417e33fe61216e69bae03bea13cc0dba6296909c4ebfd8b165ce62f01cdf6d
RUN curl -fsSL "https://github.com/GloriousEggroll/proton-ge-custom/releases/download/${GE_PROTON_VERSION}/${GE_PROTON_VERSION}-x86_64.tar.gz" -o /tmp/ge-proton.tar.gz && \
    echo "${GE_PROTON_SHA256}  /tmp/ge-proton.tar.gz" | sha256sum -c - && \
    sudo mkdir -p /opt/wildstar/GE-Proton && \
    sudo tar -xzf /tmp/ge-proton.tar.gz -C /opt/wildstar/GE-Proton --strip-components=1 && \
    test -x /opt/wildstar/GE-Proton/proton && \
    sudo chown -R abc:abc /opt/wildstar/GE-Proton && \
    rm /tmp/ge-proton.tar.gz

RUN sudo mkdir -p /config/wildstar /run/user/1000 && \
    sudo chown abc:abc /run/user/1000 /config && \
    sudo chmod 700 /run/user/1000

RUN sudo rm /defaults/autostart /defaults/autostart_wayland /defaults/startwm.sh /defaults/startwm_wayland.sh
COPY /root /

RUN sudo chmod 755 /usr/local/bin/bezgelor-proton-play /usr/local/bin/wildstar-apply-fonts /usr/local/bin/wildstar-supervise

EXPOSE 3001

VOLUME /config