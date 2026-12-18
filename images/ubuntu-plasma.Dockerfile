ARG UBUNTU_VERSION=resolute

FROM ubuntu:${UBUNTU_VERSION}

ARG KWIN_URL
ARG XWAYLAND_URL
ARG MESA_URL
ARG XCLIPSE_URL

RUN set -eux; \
    export DEBIAN_FRONTEND=noninteractive; \
    : "${KWIN_URL:?KWIN_URL must be provided}"; \
    : "${XWAYLAND_URL:?XWAYLAND_URL must be provided}"; \
    : "${MESA_URL:?MESA_URL must be provided}"; \
    : "${XCLIPSE_URL:?XCLIPSE_URL must be provided}"; \
    apt update; \
    apt install -y --no-install-recommends \
        apt-transport-https \
        bash-completion \
        ca-certificates \
        curl \
        dbus-x11 \
        dolphin \
        kde-config-screenlocker \
        kde-plasma-desktop \
        kde-spectacle \
        kinfocenter \
        konsole \
        kscreen \
        kwin-wayland \
        kwrite \
        libcanberra-pulse \
        libegl-mesa0 \
        libgbm1 \
        libgl1-mesa-dri \
        libglx-mesa0 \
        libllvm21 \
        libstdc++6 \
        libvulkan1 \
        libwayland-client0 \
        libx11-xcb1 \
        libxcb1 \
        libxcb-dri3-0 \
        libxcb-present0 \
        libxcb-randr0 \
        libxcb-shm0 \
        libxcb-sync1 \
        libxcb-xfixes0 \
        libxshmfence1 \
        locales \
        mesa-libgallium \
        mesa-vulkan-drivers \
        pipewire-audio \
        pipewire-libcamera \
        plasma-pa \
        plasma-session-wayland \
        plasma-systemmonitor \
        psmisc \
        powerdevil \
        sudo \
        systemsettings \
        unzip \
        xwayland; \
    curl --fail --location --show-error --output /tmp/xwayland.deb "${XWAYLAND_URL}"; \
    apt reinstall -y --allow-downgrades /tmp/xwayland.deb; \
    curl --fail --location --show-error --output /tmp/kwin.zip "${KWIN_URL}"; \
    mkdir -p /tmp/kwin-debs-install; \
    unzip -q /tmp/kwin.zip -d /tmp/kwin-debs-install; \
    test -n "$(find /tmp/kwin-debs-install -type f -name '*.deb' -print -quit)"; \
    find /tmp/kwin-debs-install -type f -name '*.deb' \
        -exec apt reinstall -y --allow-downgrades {} +; \
    curl --fail --location --show-error --output /tmp/mesa.tar.gz "${MESA_URL}"; \
    tar -zxvf /tmp/mesa.tar.gz -C /; \
    curl --fail --location --show-error --output /tmp/xclipse.zip "${XCLIPSE_URL}"; \
    echo "457b19ef3d26a7a8593b798697df6acec7fbaff5039cd6aff9f91c4801f8fef7  /tmp/xclipse.zip" | sha256sum -c -; \
    mkdir -p /tmp/xclipse-install; \
    unzip -q /tmp/xclipse.zip -d /tmp/xclipse-install; \
    xclipse_install="$(find /tmp/xclipse-install -type f -name install.sh -print -quit)"; \
    test -n "$xclipse_install"; \
    sh "$xclipse_install"; \
    test -s /usr/lib/xclipse/libvulkan_radeon.so; \
    test -s /usr/share/vulkan/icd.d/radeon_xclipse_icd.aarch64.json; \
    for library in /usr/lib/aarch64-linux-gnu/libEGL_mesa.so.0 /usr/lib/xclipse/libvulkan_radeon.so; do \
        deps="$(ldd "$library")"; \
        if echo "$deps" | grep 'not found'; then exit 1; fi; \
    done; \
    printf '%s\n' \
        'Package: xwayland libegl-mesa0 libgbm1 libgl1-mesa-dri libglx-mesa0 mesa-libgallium mesa-vulkan-drivers kwin-common kwin-data kwin-wayland libkwin6' \
        'Pin: release *' \
        'Pin-Priority: -1' \
        > /etc/apt/preferences.d/hold-anland-package; \
    apt clean; \
    rm -rf \
        /tmp/xwayland.deb \
        /tmp/kwin.zip \
        /tmp/kwin-debs-install \
        /tmp/mesa.tar.gz \
        /tmp/xclipse.zip \
        /tmp/xclipse-install \
        /var/lib/apt/lists/*

RUN install -d -m 0755 /opt/lfdevs/anland

COPY --chmod=0755 scripts/startplasma-anland.sh /opt/lfdevs/anland/startplasma-anland

RUN printf '%s\n' 'export PATH="/opt/lfdevs/anland:${PATH}"' \
    > /etc/profile.d/anland-path.sh \
    && chmod 0644 /etc/profile.d/anland-path.sh

ENV PATH="/opt/lfdevs/anland:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
