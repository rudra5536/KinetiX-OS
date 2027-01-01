FROM registry.fedoraproject.org/fedora:45

RUN dnf -y install \
    --setopt=install_weak_deps=False \
    mesa-dri-drivers \
    mesa-vulkan-drivers \
    mesa-libEGL \
    mesa-libGL \
    mesa-libgbm \
    libglvnd-egl \
    libglvnd-glx \
    libglvnd-opengl \
    libglvnd-gles \
    vulkan-loader \
    vulkan-tools \
    egl-utils \
    libdrm \
    libwayland-client \
    libwayland-server \
    libwayland-cursor \
    libwayland-egl \
    libxkbcommon \
    python3 \
    && dnf clean all

ENV LIBGL_ALWAYS_SOFTWARE=1
ENV EGL_PLATFORM=surfaceless
ENV XDG_RUNTIME_DIR=/tmp/kinetix-runtime

RUN mkdir -p /tmp/kinetix-runtime && \
    chmod 700 /tmp/kinetix-runtime

CMD ["/bin/bash"]
