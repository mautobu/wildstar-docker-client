FROM ghcr.io/linuxserver/baseimage-selkies:ubunturesolute

ENV TITLE="Wildstar Client"
    
RUN sudo add-apt-repository universe && sudo dpkg --add-architecture i386 && sudo apt-get update

RUN sudo apt install -y libvulkan-dev zlib1g-dev libsdl2-dev nano clang ffmpeg libavcodec-dev 
RUN sudo apt install -y libavformat-dev libavutil-dev libswscale-dev libswresample-dev libstdc++-14-dev spirv-tools-dev 
RUN sudo apt install -y libvulkan-dev vulkan-tools libsdl3-dev libvulkan-dev vulkan-tools wget screen 
RUN sudo apt install -y libc6-dev-i386 libvulkan1:i386 mesa-vulkan-drivers:i386 # libnvidia-gl-590:i386
RUN sudo apt-get clean

RUN sudo mkdir -p /config/wildstar /run/user/1000 && \
    sudo chown abc:abc /run/user/1000 && \
    sudo chmod 700 /run/user/1000

RUN echo hi

RUN sudo rm /defaults/autostart /defaults/autostart_wayland /defaults/startwm.sh /defaults/startwm_wayland.sh

COPY /root /

RUN sudo chmod 755 /usr/local/bin/bezgelor-proton-play

EXPOSE 3001

RUN sudo sysctl kernel.unprivileged_userns_clone=1

RUN sudo chown -R abc:abc /config/wildstar



VOLUME /config