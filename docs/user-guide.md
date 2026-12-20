# Anland: Termux User Guide

**English** | [中文](user-guide_zh.md)

---

This guide walks you through downloading, installing, and using [Anland: Termux](https://github.com/exfurr-bash/anland-termux).

## Prerequisites

Anland: Termux provides two display APKs. Choose the one that matches the installed Termux app:

| Termux source | Display APK | Transport |
| --- | --- | --- |
| [Official GitHub releases](https://github.com/termux/termux-app/releases) | `AnlandTermux-<version>.apk` | Shared UID and direct Unix socket connection |
| [F-Droid](https://f-droid.org/packages/com.termux/) or variants such as ZeroTermux | `AnlandTermux-<version>-compatible.apk` | Termux-side socket plus Binder fd transfer |

The two APKs use the same application ID and versionCode, so they cannot be installed side by side. Uninstall the previous Anland Termux APK before switching transport variants.

```sh
# Run this command in Termux. Use the compatible APK when it reports F_DROID.
echo $TERMUX_APP__APK_RELEASE
```

## Download

Download the files for your environment from the [Xclipse preview](https://github.com/exfurr-bash/anland-termux/releases/tag/5.13.4.1-xclipse.1).

| Item | Filename |
| :---: | --- |
| Android Display App (Standard) | `AnlandTermux-5.13.4.1.apk` |
| Android Display App (Compatible) | `AnlandTermux-5.13.4.1-compatible.apk` |
| Termux Daemon | `anland_5.13.4.1+xclipse2_aarch64.deb` |

| | XWayland | KWin | Weston | Mutter |
| :---: | --- | --- | --- | --- |
| Termux Native | `xwayland_24.1.15+anland1_aarch64.deb` | `kwin_6.7.5+anland1_aarch64.deb` | `weston_16.0.2+anland1_aarch64.deb` | `termux-mutter-aarch64.zip` |
| Ubuntu 26.04 | `xwayland_24.1.10-92_arm64.deb` | `kwin_anland-5.13-4_6.6.6-0ubuntu91.zip` | `weston_anland-5.13-ubuntu-14.0.2-92.zip` | `mutter_anland-5.13-50.1-0ubuntu91.zip` |
| Debian 13 | `xwayland_24.1.6-92_arm64.deb` | `kwin_anland-5.13-debian-4_6.3.6-96.zip` | `weston_anland-5.13-debian-14.0.2-92.zip` | `mutter_anland-5.13-debian-48.7-91.zip` |

The Android Display App and Termux Daemon are required. Choose the display APK according to the table above, then choose the XWayland, KWin, Weston, and Mutter versions that match your runtime environment.

<details>
<summary>Examples</summary>

For example, to run Anland: Termux with KDE Plasma in a Debian 13 PRoot container using F-Droid Termux, download these four files: `AnlandTermux-5.13.4.1-compatible.apk`, `anland_5.13.4.1+xclipse2_aarch64.deb`, `xwayland_24.1.6-92_arm64.deb`, and `kwin_anland-5.13-debian-4_6.3.6-96.zip`.

Or, to run Anland: Termux with Weston in an Ubuntu 26.04 Chroot container using the GitHub Termux release, download these four files: `AnlandTermux-5.13.4.1.apk`, `anland_5.13.4.1+xclipse2_aarch64.deb`, `xwayland_24.1.10-92_arm64.deb`, and `weston_anland-5.13-ubuntu-14.0.2-92.zip`.

Or, to run Anland: Termux with GNOME in Termux Native using the GitHub Termux release, download `AnlandTermux-5.13.4.1.apk`, `anland_5.13.4.1+xclipse2_aarch64.deb`, `xwayland_24.1.15+anland1_aarch64.deb`, and `termux-mutter-aarch64.zip`.

</details>

## Installation

1. Install the display app on Android: use `AnlandTermux-5.13.4.1.apk` with GitHub Termux, or `AnlandTermux-5.13.4.1-compatible.apk` with F-Droid Termux. After installation, **long-press the app icon** to open its settings interface and adjust the settings to your preferences.

2. Install the daemon in Termux, such as `anland_5.13.4.1+xclipse2_aarch64.deb`.

   ```sh
   pkg reinstall ./anland_5.13.4.1+xclipse2_aarch64.deb
   ```

> [!TIP]
> If you plan to use Anland in a [PRoot-Distro](https://github.com/termux/proot-distro) container, you can use the system images built by this project directly.
> <details>
> <summary>Install and use a prebuilt image</summary>
>
> To install one, run the following commands:
>
> ```sh
> pkg install proot-distro
> proot-distro clear-cache # Clear the cache to ensure the latest image is downloaded
> # Debian 13 with KDE Plasma:
> proot-distro install ghcr.io/exfurr-bash/debian:trixie-anland-plasma --name debian-anland
> # Ubuntu 26.04 with KDE Plasma:
> proot-distro install ghcr.io/exfurr-bash/ubuntu:resolute-anland-plasma --name ubuntu-anland
> # Debian 13 with Weston:
> proot-distro install ghcr.io/exfurr-bash/debian:trixie-anland-weston --name debian-anland-weston
> # Ubuntu 26.04 with Weston:
> proot-distro install ghcr.io/exfurr-bash/ubuntu:resolute-anland-weston --name ubuntu-anland-weston
> # Debian 13 with GNOME:
> proot-distro install ghcr.io/exfurr-bash/debian:trixie-anland-gnome --name debian-anland-gnome
> # Ubuntu 26.04 with GNOME:
> proot-distro install ghcr.io/exfurr-bash/ubuntu:resolute-anland-gnome --name ubuntu-anland-gnome
> ```
>
> To use it, run the following commands. This starts KDE Plasma, Weston, or GNOME. Then switch to the “Anland Termux” app on Android. The `ANLAND_WESTON_SCALE` environment variable in the commands sets Weston’s scaling factor; set it to an integer that suits your needs.
>
> ```sh
> # Start the daemon:
> killall anland > /dev/null 2>&1; anland > /dev/null 2>&1 &
> # This daemon starts the compatible Binder bridge automatically.
> # Debian 13 with KDE Plasma:
> proot-distro login debian-anland --shared-tmp -- bash -c "startplasma-anland"
> # Ubuntu 26.04 with KDE Plasma:
> proot-distro login ubuntu-anland --shared-tmp -- bash -c "startplasma-anland"
> # Debian 13 with Weston:
> proot-distro login debian-anland-weston --shared-tmp -- bash -c "ANLAND_WESTON_SCALE=2 startweston-anland"
> # Ubuntu 26.04 with Weston:
> proot-distro login ubuntu-anland-weston --shared-tmp -- bash -c "ANLAND_WESTON_SCALE=2 startweston-anland"
> # Debian 13 with GNOME:
> proot-distro login debian-anland-gnome --shared-tmp -- bash -c "startgnome-anland"
> # Ubuntu 26.04 with GNOME:
> proot-distro login ubuntu-anland-gnome --shared-tmp -- bash -c "startgnome-anland"
> ```
>
> </details>

3. After installing KDE Plasma, Weston, or GNOME in your runtime environment, install this project’s XWayland through its package manager, then install this project’s KWin, Weston, or Mutter as needed. **If a file is a `.zip` archive, extract it first to obtain the actual installation packages.**

   <details>
   <summary>Examples</summary>

   For example, to install XWayland and KWin in Termux Native:

   ```sh
   pkg install plasma-desktop plasma-workspace konsole ./layer-shell-qt_6.8.0+really6.7.5-1_aarch64.deb ./xwayland_24.1.15+anland1_aarch64.deb ./kwin_6.7.5+anland1_aarch64.deb
   ```

   Or, to install XWayland and Mutter in Termux Native:

   ```sh
   pkg reinstall ./xwayland_24.1.15+anland1_aarch64.deb
   unzip termux-mutter-aarch64.zip -d gnome-debs-install/
   pkg reinstall ./gnome-debs-install/*.deb
   rm -rf gnome-debs-install/
   ```

   Or, to install XWayland and KWin in a Debian 13 container:

   ```sh
   sudo apt reinstall ./xwayland_24.1.6-92_arm64.deb
   unzip kwin_anland-5.13-debian-4_6.3.6-96.zip -d kwin-debs-install/
   sudo apt reinstall ./kwin-debs-install/*.deb
   rm -rf kwin-debs-install/
   ```

   Or, to install XWayland and Weston in an Ubuntu 26.04 container:

   ```sh
   sudo apt reinstall ./xwayland_24.1.10-92_arm64.deb
   unzip weston_anland-5.13-ubuntu-14.0.2-92.zip -d weston-debs-install/
   sudo apt reinstall ./weston-debs-install/*.deb
   rm -rf weston-debs-install/
   ```

   Or, to install XWayland and Mutter in a Debian 13 container:

   ```sh
   sudo apt reinstall ./xwayland_24.1.6-92_arm64.deb
   unzip mutter_anland-5.13-debian-48.7-91.zip -d mutter-debs-install/
   sudo apt reinstall ./mutter-debs-install/*.deb
   rm -rf mutter-debs-install/
   ```

   </details>

> [!NOTE]
>
> * Installing [Termux:API](https://github.com/termux/termux-api) is recommended; it improves desktop stability in Termux Native and PRoot containers.
> * When running KDE Plasma Wayland in Termux Native, you must also install the modified LayerShellQt package: <https://github.com/exfurr-bash/anland-termux/releases/tag/5.13.4.1-xclipse.1>

4. Install the graphics driver in your runtime environment.

   <details>
   <summary>Qualcomm Adreno (Freedreno / Turnip)</summary>

   For Termux Native: `pkg install tur-repo && pkg install mfac-mesa mfac-mesa-global`

   For Linux containers, follow the instructions on this page: <https://github.com/lfdevs/mesa-for-android-container/releases/latest>

   </details>

   <details>
   <summary>Samsung Xclipse (patched Mesa RadeonSI/RADV or Zink over RADV)</summary>

   The helper scripts accelerate Samsung Xclipse GPUs in Termux Native with the patched Mesa Xclipse build (RadeonSI OpenGL/GLES plus RADV Vulkan) when it is selected through `MESA_XCLIPSE_PREFIX`. If no valid native Mesa prefix is selected, they fall back to the stock Termux Mesa and `mesa-vulkan-icd-radeon` package using Mesa Zink over RADV. Linux containers use the glibc RADV Xclipse driver through Mesa Zink. All paths rely on Mesa EGL/GLES and require a readable render node such as `/dev/dri/renderD128` on the `sgpu` driver.

   **Termux Native (patched Mesa)**

   Build or install the patched Mesa Xclipse package from [mesa-xclipse-patches](https://github.com/exfurr-bash/mesa-xclipse-patches) into its own prefix, for example `$HOME/opt/mesa-xclipse-6633133` (revision `6633133`, Mesa 26.3.0-devel). The prefix must provide `lib/libEGL_mesa.so` (or `libEGL_mesa.so.0`), `lib/dri/radeonsi_dri.so`, `lib/libvulkan_radeon.so`, `share/glvnd/egl_vendor.d/50_mesa.json`, and a `share/vulkan/icd.d/*radeon*.json` file.

   The tested setup stores the environment in `~/.config/mesa-xclipse/env.sh`, which exports `MESA_XCLIPSE_PREFIX` and derives the driver paths from it, and sources that file from `~/.profile`, `~/.bashrc`, and `~/.zshrc`:

   ```sh
   [ -r "$HOME/.config/mesa-xclipse/env.sh" ] && . "$HOME/.config/mesa-xclipse/env.sh"
   ```

   The helper startup scripts only need `MESA_XCLIPSE_PREFIX` to be exported; they validate the prefix and configure the session variables themselves. For other applications, source `env.sh` so `LD_LIBRARY_PATH`, `LIBGL_DRIVERS_PATH`, the GLVND EGL/GLX variables, `VK_DRIVER_FILES`, `MESA_LOADER_DRIVER_OVERRIDE=radeonsi`, `GALLIUM_DRIVER=radeonsi`, `MESA_XCLIPSE_DRM_DEVICE`, and `LIBGL_KOPPER_DISABLE=1` are also set. On devices whose `sgpu` render node is not `/dev/dri/renderD128`, update `MESA_XCLIPSE_DRM_DEVICE` in `env.sh`; the helper scripts detect and set this path automatically.

   To select a different prefix, change `MESA_XCLIPSE_PREFIX` in `env.sh` or export it before running the helper script, then start a new shell. Verify that the driver is detected:

   ```sh
   vulkaninfo --summary
   ```

   The output should report `AMD Radeon Graphics (RADV ...)` with an `.sgpu` device, and an EGL query such as `EGL_PLATFORM=surfaceless eglinfo` should report RadeonSI (`radeonsi`) on the Xclipse adapter.

   > [!NOTE]
   > The patched Mesa build blocks external memory and PRIME/DMA-BUF imports to avoid a known `sgpu` kernel failure on affected Xclipse devices. Applications that require external buffer imports may fail to open or present windows, and accelerated compositor presentation remains under validation. Keep the stock RADV/Zink fallback below available.

   **Termux Native fallback (stock RADV + Zink)**

   If `MESA_XCLIPSE_PREFIX` is unset or does not contain a complete patched Mesa prefix, the helper scripts use the stock Termux RADV package. Install Mesa (which provides Zink) and the Vulkan loader, then install the `mesa-vulkan-icd-radeon` package. The package is built from the Xclipse `termux-packages` branch; download the `debs-aarch64-*.tar` artifact from <https://github.com/NoNameWasDefined/termux-packages/actions/runs/40779260304>, extract it, and install `mesa-vulkan-icd-radeon_27.0.0_aarch64.deb`:

   ```sh
   pkg install mesa vulkan-loader vulkan-tools
   echo "a7bd6642565c935d5f139aa509579bc656ce64ab56d39df2a73279c2d0557938  mesa-vulkan-icd-radeon_27.0.0_aarch64.deb" | sha256sum -c - &&
       pkg reinstall ./mesa-vulkan-icd-radeon_27.0.0_aarch64.deb
   ```

   Verify that the driver is detected:

   ```sh
   VK_DRIVER_FILES=$PREFIX/share/vulkan/icd.d/radeon_icd.json vulkaninfo --summary
   ```

   The output should report `AMD Radeon Graphics (RADV ...)` with an `.sgpu` device.

   **Linux containers**

   The project’s Debian 13 and Ubuntu 26.04 container images already install the glibc build of the RADV Xclipse driver at `/usr/lib/xclipse/libvulkan_radeon.so` with the ICD file `/usr/share/vulkan/icd.d/radeon_xclipse_icd.aarch64.json`.

   To install it manually in a Debian/Ubuntu container, install the X11/xcb, Wayland, Vulkan loader, and C++ runtime libraries, download `radv-xclipse-glibc-27.0.0-devel-1fb017b.zip` from <https://github.com/JimVulkan/radv-xclipse/releases/tag/v1.9.5>, extract it, and run its `install.sh` as root:

   ```sh
   # On Ubuntu 26.04 also install libllvm21 when using the project Mesa build.
   sudo apt install unzip vulkan-tools libvulkan1 libstdc++6 libwayland-client0 libx11-xcb1 \
       libxcb1 libxcb-dri3-0 libxcb-present0 libxcb-randr0 libxcb-shm0 \
       libxcb-sync1 libxcb-xfixes0 libxshmfence1
   echo "457b19ef3d26a7a8593b798697df6acec7fbaff5039cd6aff9f91c4801f8fef7  radv-xclipse-glibc-27.0.0-devel-1fb017b.zip" | sha256sum -c - &&
   unzip radv-xclipse-glibc-27.0.0-devel-1fb017b.zip -d /tmp/radv-xclipse &&
   sudo sh /tmp/radv-xclipse/radv-xclipse-glibc-27.0.0-devel-1fb017b/install.sh
   ```

   Verify that the driver is detected:

   ```sh
   VK_DRIVER_FILES=/usr/share/vulkan/icd.d/radeon_xclipse_icd.aarch64.json vulkaninfo --summary
   ```

   Make sure `/dev/dri/renderD*` is readable inside the container; `proot-distro` binds `/dev` by default.

   The helper startup scripts configure the Xclipse path automatically:

   * **Patched native Mesa:** when `/dev/kgsl-3d0` is not readable, a readable render node exists, and `TERMUX_VERSION`, `PREFIX`, and a valid `MESA_XCLIPSE_PREFIX` are present, the scripts export `MESA_XCLIPSE_PREFIX`, `LD_LIBRARY_PATH="$MESA_XCLIPSE_PREFIX/lib:$PREFIX/lib"`, `LIBGL_DRIVERS_PATH="$MESA_XCLIPSE_PREFIX/lib/dri"`, `__EGL_VENDOR_LIBRARY_FILENAMES="$MESA_XCLIPSE_PREFIX/share/glvnd/egl_vendor.d/50_mesa.json"`, `__GLX_VENDOR_LIBRARY_NAME=mesa`, `MESA_LOADER_DRIVER_OVERRIDE=radeonsi`, `GALLIUM_DRIVER=radeonsi`, `LIBGL_KOPPER_DISABLE=1`, `MESA_XCLIPSE_DRM_DEVICE=<render node>`, and `VK_DRIVER_FILES` pointing to the prefix’s RADV ICD.
   * **Stock native fallback:** when the patched Mesa prefix is missing or incomplete, the scripts export `MESA_LOADER_DRIVER_OVERRIDE=zink`, `GALLIUM_DRIVER=zink`, and `VK_DRIVER_FILES=$PREFIX/share/vulkan/icd.d/radeon_icd.json`.
   * **Glibc containers:** the glibc container ICD and `libvulkan_radeon.so` take priority and configure Zink over RADV. Inherited `TERMUX_VERSION`, `PREFIX`, `MESA_XCLIPSE_PREFIX`, and native Mesa driver variables are cleared so a Termux environment cannot override the container driver.
   * **Render node:** KWin receives `ANLAND_DRM_DEVICE` set to the detected `sgpu` render node, with fallbacks to `/dev/dri/renderD128` and then the first readable render node.
   * **Surfaceless fallback:** start the script with `ANLAND_XCLIPSE_SURFACELESS=1` to keep the selected patched Mesa/RADV or Zink/RADV configuration but set `ANLAND_NO_DRM_DEVICE=1` and `EGL_PLATFORM=surfaceless` instead of passing KWin a DRM device. This is mainly useful for KWin; Weston and Mutter already use surfaceless EGL in their Anland backends.

5. Hold the XWayland, KWin, Weston, Mutter, and Mesa packages to prevent them from being affected by updates.

   For example, in Termux Native:

   ```sh
   apt-mark hold xwayland kwin weston layer-shell-qt mutter libical spidermonkey mesa mesa-vulkan-icd-radeon
   ```

   Or in Debian 13 or Ubuntu 26.04 containers:

   ```sh
   sudo apt-mark hold xwayland libegl-mesa0 libgbm1 libgl1-mesa-dri libglx-mesa0 mesa-libgallium mesa-vulkan-drivers weston libweston-* kwin-common kwin-data kwin-wayland libkwin6 gir1.2-mutter-* libmutter-* mutter mutter-common mutter-common-bin
   ```

> [!TIP]
> The method above automatically removes the version lock whenever you manually install or update a related package. To make it permanent, add a package-manager configuration file.
>
> <details>
> <summary>For Termux Native</summary>
>
> Create `$PREFIX/etc/apt/preferences.d/hold-anland-package`:
>
> ```text
> Package: xwayland kwin weston layer-shell-qt mutter libical spidermonkey mesa mesa-vulkan-icd-radeon
> Pin: release *
> Pin-Priority: -1
> ```
>
> </details>
> <details>
> <summary>For Debian 13 or Ubuntu 26.04</summary>
>
> Create `/etc/apt/preferences.d/hold-anland-package`:
>
> ```text
> Package: xwayland libegl-mesa0 libgbm1 libgl1-mesa-dri libglx-mesa0 mesa-libgallium mesa-vulkan-drivers weston libweston-* kwin-common kwin-data kwin-wayland libkwin6 gir1.2-mutter-* libmutter-* mutter mutter-common mutter-common-bin
> Pin: release *
> Pin-Priority: -1
> ```
>
> </details>
>
> If installing or updating another package fails later, run `apt-mark unhold <package-name>` and remove the `hold-anland-package` configuration file to remove the version lock.
>
> Native patched Mesa builds installed under `$HOME/opt` are independent of the Termux package manager; keep them installed when holding or updating the system Mesa packages.

## Usage

1. Start the daemon in Termux:

   ```sh
   killall anland > /dev/null 2>&1; anland > /dev/null 2>&1 &
   # This daemon starts the compatible Binder bridge automatically.
   ```

2. If your runtime environment is a Linux container, bind-mount Termux’s `$TMPDIR/anland` directory to `/tmp/anland` inside the container.

   For example, add the `--shared-tmp` option when logging into a PRoot-Distro container:

   ```sh
   proot-distro login debian --shared-tmp
   ```

3. After entering the runtime environment, download and run the following helper scripts.

> [!TIP]
> To ensure that audio services work correctly, make sure PipeWire is installed before running either script. For example, install the `pipewire` package in Termux or the `pipewire-audio`, `pipewire-libcamera` and `libcanberra-pulse` packages in Debian/Ubuntu.

   KDE Plasma: [startplasma-anland.sh](../scripts/startplasma-anland.sh)

   ```sh
   curl -LO https://github.com/exfurr-bash/anland-termux/raw/refs/heads/main/scripts/startplasma-anland.sh
   chmod +x ./startplasma-anland.sh
   ./startplasma-anland.sh
   ```

   Weston: [startweston-anland.sh](../scripts/startweston-anland.sh)

   ```sh
   curl -LO https://github.com/exfurr-bash/anland-termux/raw/refs/heads/main/scripts/startweston-anland.sh
   chmod +x ./startweston-anland.sh
   ./startweston-anland.sh
   ```

   GNOME: [startgnome-anland.sh](../scripts/startgnome-anland.sh)

   ```sh
   curl -LO https://github.com/exfurr-bash/anland-termux/raw/refs/heads/main/scripts/startgnome-anland.sh
   chmod +x ./startgnome-anland.sh
   ./startgnome-anland.sh
   ```

4. Switch to the “Anland Termux” app on Android and enjoy your Wayland desktop.

> [!TIP]
>
> * If the desktop shows a black screen, try opening the “Anland Termux” app and leaving it in the background before running the helper script.
> * If the helper script cannot enter the KDE Plasma desktop or the desktop session is unstable, you can manually start the desktop session with the following commands for your runtime environment. **Pay close attention to the comments in the commands and choose the appropriate options.** These commands currently cannot start the PipeWire audio service; you must also **disable microphone and camera forwarding** in the “Anland Termux” app’s settings. For Samsung Xclipse GPUs, use the commented patched Mesa (Termux Native) or Zink + RADV (Linux containers and the stock native fallback) lines instead of the Freedreno (KGSL) lines. In the manual commands, point `VK_DRIVER_FILES` to the detected Xclipse ICD and either set `ANLAND_DRM_DEVICE` to the `sgpu` render node (for example `/dev/dri/renderD128`) or keep the surfaceless fallback (`ANLAND_NO_DRM_DEVICE=1` and `EGL_PLATFORM=surfaceless`). In the helper scripts, `ANLAND_DRM_DEVICE` is selected automatically, and `ANLAND_XCLIPSE_SURFACELESS=1` enables the surfaceless fallback.
>
>   <details>
>   <summary>Linux containers</summary>
>
>   ```sh
>   #!/bin/bash
>   sudo chmod -R 777 /tmp/anland
>   killall plasmashell > /dev/null 2>&1; killall kwin_wayland > /dev/null 2>&1; killall startplasma > /dev/null 2>&1;
>   unset DISPLAY
>   export QT_QPA_PLATFORM=wayland XDG_CURRENT_DESKTOP=KDE XDG_SESSION_DESKTOP=KDE
>   export ANLAND_SOCKET=/tmp/anland/display_daemon.sock ANLAND=1
>
>   # Surfaceless fallback when a DRM device is unavailable
>   # unset ANLAND_DRM_DEVICE
>   # export ANLAND_NO_DRM_DEVICE=1 EGL_PLATFORM=surfaceless
>
>   # Normal path with a readable render node
>   export ANLAND_DRM_DEVICE=/dev/dri/renderD128
>
>   # Enable optimizations for DMA-BUF synchronization
>   export ANLAND_SKIP_IMPLICIT_SYNC_WAIT=1
>   
>   # Enable Freedreno (KGSL) driver for devices with Adreno GPU
>   export MESA_LOADER_DRIVER_OVERRIDE=kgsl TURNIP_KMD=kgsl GALLIUM_DRIVER=freedreno FD_FORCE_KGSL=1 XWAYLAND_FORCE_KGSL_SURFACELESS=1
>
>   # For Samsung Xclipse GPUs in Linux containers, use Zink + RADV Xclipse instead (and remove the KGSL variables above).
>   # unset TURNIP_KMD FD_FORCE_KGSL XWAYLAND_FORCE_KGSL_SURFACELESS VK_ICD_FILENAMES VK_ADD_DRIVER_FILES
>   # unset ANLAND_NO_DRM_DEVICE EGL_PLATFORM
>   # export ANLAND_DRM_DEVICE=/dev/dri/renderD128
>   # export MESA_LOADER_DRIVER_OVERRIDE=zink GALLIUM_DRIVER=zink VK_DRIVER_FILES=/usr/share/vulkan/icd.d/radeon_xclipse_icd.aarch64.json
>
>   export XDG_RUNTIME_DIR=/run/user/$(id -u)
>   sudo mkdir -p /run/user/$(id -u)
>   sudo chown $(id -un):$(id -gn) /run/user/$(id -u)
>   chmod 700 /run/user/$(id -u)
>   rm -f $XDG_RUNTIME_DIR/wayland-* > /dev/null 2>&1
>   sudo mkdir -p /tmp/.X11-unix
>   sudo chmod 1777 /tmp/.X11-unix
>   dbus-run-session startplasma-wayland > /dev/null 2>&1
>
>   # If startplasma-wayland cannot enter the desktop normally (especially on devices without Adreno GPU), you can use plasmashell
>   dbus-run-session -- bash -lc '
>       kwin_wayland plasmashell > /dev/null 2>&1 &
>       sleep 2
>       konsole > /dev/null 2>&1
>       wait
>   '
>   ```
>
>   </details>
>
>   <details>
>   <summary>Termux Native</summary>
>
>   ```sh
>   #!/data/data/com.termux/files/usr/bin/bash
>   mkdir -p $TMPDIR/run
>   chown -R $(id -un):$(id -gn) $TMPDIR/run
>   chmod -R 700 $TMPDIR/run
>   mkdir -p $TMPDIR/.X11-unix
>   chmod 1777 $TMPDIR/.X11-unix
>   killall anland > /dev/null 2>&1
>   anland > /dev/null 2>&1 &
>   killall plasmashell > /dev/null 2>&1; killall kwin_wayland > /dev/null 2>&1; killall startplasma > /dev/null 2>&1;
>   unset DISPLAY
>   unset PULSE_SERVER
>   export XDG_RUNTIME_DIR=$TMPDIR/run
>   export QT_QPA_PLATFORM=wayland XDG_CURRENT_DESKTOP=KDE XDG_SESSION_DESKTOP=KDE
>   export ANLAND_SOCKET=$TMPDIR/anland/display_daemon.sock ANLAND=1 ANLAND_NO_DRM_DEVICE=1 EGL_PLATFORM=surfaceless
>
>   # Enable optimizations for DMA-BUF synchronization
>   export ANLAND_SKIP_IMPLICIT_SYNC_WAIT=1
>   
>   # Enable Freedreno (KGSL) driver for devices with Adreno GPU
>   export MESA_LOADER_DRIVER_OVERRIDE=kgsl TURNIP_KMD=kgsl GALLIUM_DRIVER=freedreno FD_FORCE_KGSL=1 XWAYLAND_FORCE_KGSL_SURFACELESS=1
>
>   # For Samsung Xclipse GPUs with the patched native Mesa, source ~/.config/mesa-xclipse/env.sh, remove the KGSL line above, and set:
>   # unset TURNIP_KMD FD_FORCE_KGSL XWAYLAND_FORCE_KGSL_SURFACELESS VK_ICD_FILENAMES VK_ADD_DRIVER_FILES ANLAND_NO_DRM_DEVICE EGL_PLATFORM
>   # export ANLAND_DRM_DEVICE=/dev/dri/renderD128
>
>   # For the stock Termux RADV package instead, also clear any patched Mesa variables and use Zink + RADV:
>   # unset LD_LIBRARY_PATH LIBGL_DRIVERS_PATH __EGL_VENDOR_LIBRARY_FILENAMES __GLX_VENDOR_LIBRARY_NAME LIBGL_KOPPER_DISABLE MESA_XCLIPSE_PREFIX MESA_XCLIPSE_DRM_DEVICE
>   # export MESA_LOADER_DRIVER_OVERRIDE=zink GALLIUM_DRIVER=zink VK_DRIVER_FILES=$PREFIX/share/vulkan/icd.d/radeon_icd.json
>
>   rm -f $XDG_RUNTIME_DIR/wayland-* > /dev/null 2>&1
>   dbus-run-session startplasma-wayland > /dev/null 2>&1
>   ```
>
>   </details>
>
