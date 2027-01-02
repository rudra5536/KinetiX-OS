FROM kinetix-apps-fixed:0.3.3

USER root

RUN dnf install -y \
    --setopt=install_weak_deps=False \
    qt6-qtbase \
    qt6-qtbase-gui \
    qt6-qtdeclarative \
    qt6-qtdeclarative-devel \
    qt6-qtwayland \
    qt6-qtsvg \
    qt6-qtimageformats \
    libxkbcommon \
    xkeyboard-config \
    fontconfig \
    dejavu-sans-fonts \
    python3 \
    && dnf clean all

RUN test -x /usr/lib64/qt6/bin/qml \
    && test -f /usr/lib64/qt6/plugins/platforms/libqwayland.so

ENV QT_QPA_PLATFORM=wayland
ENV QT_QUICK_BACKEND=software
ENV QML_DISABLE_DISK_CACHE=1
ENV MOZ_ENABLE_WAYLAND=1
ENV SDL_VIDEODRIVER=wayland

CMD ["/usr/bin/bash"]
