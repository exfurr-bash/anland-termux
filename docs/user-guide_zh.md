# Anland：Termux 用户指南

[English](user-guide.md) | **中文**

---

本文将逐步介绍 [Anland: Termux](https://github.com/exfurr-bash/anland-termux) 的下载、安装和使用方法。

## 前提

Anland: Termux 提供两种显示 APK，请按已安装的 Termux App 来源选择：

| Termux 来源 | 显示 APK | 传输方式 |
| --- | --- | --- |
| [GitHub 官方 Releases](https://github.com/termux/termux-app/releases) | `AnlandTermux-<version>.apk` | Shared UID 和直接 Unix socket 连接 |
| [F-Droid](https://f-droid.org/packages/com.termux/) 或 ZeroTermux 等变体 | `AnlandTermux-<version>-compatible.apk` | Termux 侧 socket 和 Binder fd 传递 |

两种 APK 使用相同的 application ID 和 versionCode，不能同时安装。切换传输版本前请先卸载旧的 Anland Termux APK。

```sh
# 在 Termux 运行这条命令；输出为 F_DROID 时请选择 compatible APK。
echo $TERMUX_APP__APK_RELEASE
```

## 下载

请从 [Xclipse 预览版](https://github.com/exfurr-bash/anland-termux/releases/tag/5.13.4.1-xclipse.1) 下载与运行环境对应的文件。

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

“Android Display App”和“Termux Daemon”是必需的。请先按上表选择显示 APK，再根据实际运行环境选择“XWayland”、“KWin”、“Weston”和“Mutter”的版本。

<details>
<summary>示例</summary>

例如，在 Debian 13 的 PRoot 容器中使用 F-Droid Termux 运行 Anland: Termux 和 KDE Plasma，需要下载 `AnlandTermux-5.13.4.1-compatible.apk`、`anland_5.13.4.1+xclipse2_aarch64.deb`、`xwayland_24.1.6-92_arm64.deb` 和 `kwin_anland-5.13-debian-4_6.3.6-96.zip` 四个文件。

又如，在 Ubuntu 26.04 的 Chroot 容器中使用 GitHub Termux 运行 Anland: Termux 和 Weston，需要下载 `AnlandTermux-5.13.4.1.apk`、`anland_5.13.4.1+xclipse2_aarch64.deb`、`xwayland_24.1.10-92_arm64.deb` 和 `weston_anland-5.13-ubuntu-14.0.2-92.zip` 四个文件。

再如，在 Termux 原生环境使用 GitHub Termux 运行 Anland: Termux 和 GNOME，需要下载 `AnlandTermux-5.13.4.1.apk`、`anland_5.13.4.1+xclipse2_aarch64.deb`、`xwayland_24.1.15+anland1_aarch64.deb` 和 `termux-mutter-aarch64.zip` 四个文件。

</details>

## 安装

1. 在 Android 安装显示应用：GitHub Termux 使用 `AnlandTermux-5.13.4.1.apk`，F-Droid Termux 使用 `AnlandTermux-5.13.4.1-compatible.apk`。安装完成后，可以**长按应用图标**，进入设置界面，按照你的偏好调整各项设置。

2. 在 Termux 安装守护程序，如 `anland_5.13.4.1+xclipse2_aarch64.deb`。

   ```sh
   pkg reinstall ./anland_5.13.4.1+xclipse2_aarch64.deb
   ```

> [!TIP]
> 如果你接下来打算在 [PRoot-Distro](https://github.com/termux/proot-distro) 容器中使用 Anland，则可以直接使用本项目构建的系统镜像。
> <details>
> <summary>预构建镜像的安装和使用方法</summary>
>
> 安装方法如下：
>
> ```sh
> pkg install proot-distro
> proot-distro clear-cache # 清除缓存以保证拉取最新镜像
> # 使用 Debian 13 的 KDE Plasma：
> proot-distro install ghcr.io/exfurr-bash/debian:trixie-anland-plasma --name debian-anland
> # 使用 Ubuntu 26.04 的 KDE Plasma：
> proot-distro install ghcr.io/exfurr-bash/ubuntu:resolute-anland-plasma --name ubuntu-anland
> # 使用 Debian 13 的 Weston：
> proot-distro install ghcr.io/exfurr-bash/debian:trixie-anland-weston --name debian-anland-weston
> # 使用 Ubuntu 26.04 的 Weston：
> proot-distro install ghcr.io/exfurr-bash/ubuntu:resolute-anland-weston --name ubuntu-anland-weston
> # 使用 Debian 13 的 GNOME：
> proot-distro install ghcr.io/exfurr-bash/debian:trixie-anland-gnome --name debian-anland-gnome
> # 使用 Ubuntu 26.04 的 GNOME：
> proot-distro install ghcr.io/exfurr-bash/ubuntu:resolute-anland-gnome --name ubuntu-anland-gnome
> ```
>
> 使用方法如下。它将会启动 KDE Plasma、Weston 或 GNOME，然后请切换到 Android 的“Anland Termux”应用。命令中的环境变量 `ANLAND_WESTON_SCALE` 为 Weston 的缩放倍数，请根据实际需要设置为整数。
>
> ```sh
> # 启动守护程序：
> killall anland > /dev/null 2>&1; anland > /dev/null 2>&1 &
> # 此版本守护程序会自动启动 Binder 桥。
> # 使用 Debian 13 的 KDE Plasma：
> proot-distro login debian-anland --shared-tmp -- bash -c "startplasma-anland"
> # 使用 Ubuntu 26.04 的 KDE Plasma：
> proot-distro login ubuntu-anland --shared-tmp -- bash -c "startplasma-anland"
> # 使用 Debian 13 的 Weston：
> proot-distro login debian-anland-weston --shared-tmp -- bash -c "ANLAND_WESTON_SCALE=2 startweston-anland"
> # 使用 Ubuntu 26.04 的 Weston：
> proot-distro login ubuntu-anland-weston --shared-tmp -- bash -c "ANLAND_WESTON_SCALE=2 startweston-anland"
> # 使用 Debian 13 的 GNOME：
> proot-distro login debian-anland-gnome --shared-tmp -- bash -c "startgnome-anland"
> # 使用 Ubuntu 26.04 的 GNOME：
> proot-distro login ubuntu-anland-gnome --shared-tmp -- bash -c "startgnome-anland"
> ```
>
> </details>

3. 在实际运行环境中完成 KDE Plasma、Weston 或 GNOME 的安装后，使用软件包管理器安装本项目的 XWayland，然后根据你的需要安装本项目的 KWin、Weston 或 Mutter。**如果是 `.zip` 格式的压缩包，则需要先解压才能得到实际的安装包。**

   <details>
   <summary>示例</summary>

   比如，在 Termux Native 中安装 XWayland 和 KWin：

   ```sh
   pkg install plasma-desktop plasma-workspace konsole ./layer-shell-qt_6.8.0+really6.7.5-1_aarch64.deb ./xwayland_24.1.15+anland1_aarch64.deb ./kwin_6.7.5+anland1_aarch64.deb
   ```

   又如，在 Termux Native 中安装 XWayland 和 Mutter：

   ```sh
   pkg reinstall ./xwayland_24.1.15+anland1_aarch64.deb
   unzip termux-mutter-aarch64.zip -d gnome-debs-install/
   pkg reinstall ./gnome-debs-install/*.deb
   rm -rf gnome-debs-install/
   ```

   又如，在 Debian 13 容器中安装 XWayland 和 KWin：

   ```sh
   sudo apt reinstall ./xwayland_24.1.6-92_arm64.deb
   unzip kwin_anland-5.13-debian-4_6.3.6-96.zip -d kwin-debs-install/
   sudo apt reinstall ./kwin-debs-install/*.deb
   rm -rf kwin-debs-install/
   ```

   再如，在 Ubuntu 26.04 容器中安装 XWayland 和 Weston：

   ```sh
   sudo apt reinstall ./xwayland_24.1.10-92_arm64.deb
   unzip weston_anland-5.13-ubuntu-14.0.2-92.zip -d weston-debs-install/
   sudo apt reinstall ./weston-debs-install/*.deb
   rm -rf weston-debs-install/
   ```

   </details>

> [!NOTE]
>
> * 建议额外安装 [Termux API](https://github.com/termux/termux-api)，它将提高在 Termux Native 和 PRoot 容器中运行桌面的稳定性。
> * 在 Termux Native 中运行 KDE Plasma Wayland，还需额外安装修改版的 LayerShellQt：<https://github.com/exfurr-bash/anland-termux/releases/tag/5.13.4.1-xclipse.1>

4. 在实际运行环境中安装显卡驱动。

   <details>
   <summary>高通 Adreno（Freedreno / Turnip）</summary>

   对于 Termux Native：`pkg install tur-repo && pkg install mfac-mesa mfac-mesa-global`

   对于 Linux 容器，请按照该页面的说明进行安装：<https://github.com/lfdevs/mesa-for-android-container/releases/latest>

   </details>

   <details>
   <summary>三星 Xclipse（修改版 Mesa RadeonSI/RADV 或 Zink + RADV）</summary>

   在 Termux 原生环境中，一键脚本会通过 `MESA_XCLIPSE_PREFIX` 选择并验证修改版 Mesa Xclipse 构建（RadeonSI OpenGL/GLES 以及 RADV Vulkan）来加速三星 Xclipse GPU。如果未选择有效的原生 Mesa 前缀，则回退到 Termux 自带的 Mesa 和 `mesa-vulkan-icd-radeon` 软件包，通过 Mesa Zink + RADV 运行。Linux 容器则通过 Mesa Zink 使用 glibc 版 RADV Xclipse 驱动。所有路径都依赖 Mesa EGL/GLES，并且需要可读的渲染节点，例如 `sgpu` 驱动提供的 `/dev/dri/renderD128`。

   **Termux 原生环境（修改版 Mesa）**

   请从 [mesa-xclipse-patches](https://github.com/exfurr-bash/mesa-xclipse-patches) 构建或安装修改版 Mesa Xclipse 到独立前缀，例如 `$HOME/opt/mesa-xclipse-6633133`（修订版 `6633133`，Mesa 26.3.0-devel）。该前缀需要包含 `lib/libEGL_mesa.so`（或 `libEGL_mesa.so.0`）、`lib/dri/radeonsi_dri.so`、`lib/libvulkan_radeon.so`、`share/glvnd/egl_vendor.d/50_mesa.json` 以及 `share/vulkan/icd.d/*radeon*.json` 文件。

   已验证的配置将环境设置保存在 `~/.config/mesa-xclipse/env.sh` 中；该文件导出 `MESA_XCLIPSE_PREFIX` 并根据它设置驱动路径，同时由 `~/.profile`、`~/.bashrc` 和 `~/.zshrc` 加载：

   ```sh
   [ -r "$HOME/.config/mesa-xclipse/env.sh" ] && . "$HOME/.config/mesa-xclipse/env.sh"
   ```

   一键启动脚本只需导出 `MESA_XCLIPSE_PREFIX`，脚本会自行验证该前缀并配置会话变量。对于其他应用，请加载 `env.sh`，以便同时设置 `LD_LIBRARY_PATH`、`LIBGL_DRIVERS_PATH`、GLVND EGL/GLX 变量、`VK_DRIVER_FILES`、`MESA_LOADER_DRIVER_OVERRIDE=radeonsi`、`GALLIUM_DRIVER=radeonsi`、`MESA_XCLIPSE_DRM_DEVICE` 和 `LIBGL_KOPPER_DISABLE=1`。如果设备上的 `sgpu` 渲染节点不是 `/dev/dri/renderD128`，请修改 `env.sh` 中的 `MESA_XCLIPSE_DRM_DEVICE`；一键脚本会自动检测并设置该路径。

   如需选择其他前缀，请修改 `env.sh` 中的 `MESA_XCLIPSE_PREFIX`，或在运行一键脚本前导出该变量，然后打开新终端。可使用以下命令确认驱动已被识别：

   ```sh
   vulkaninfo --summary
   ```

   输出中应显示 `AMD Radeon Graphics (RADV ...)`，且设备为 `.sgpu`；同时，`EGL_PLATFORM=surfaceless eglinfo` 等 EGL 查询应显示 Xclipse 适配器上的 RadeonSI（`radeonsi`）。

   > [!NOTE]
   > 修改版 Mesa 会阻止外部内存以及 PRIME/DMA-BUF 导入，以避免受影响的 Xclipse 设备出现已知的 `sgpu` 内核故障。依赖外部缓冲区导入的应用可能无法打开或呈现窗口，合成器的加速呈现也仍在验证中。请保留下方原版 RADV/Zink 回退方案。

   **Termux 原生环境回退方案（原版 RADV + Zink）**

   如果未设置 `MESA_XCLIPSE_PREFIX`，或其指向的前缀不完整，一键脚本会使用 Termux 原版 RADV 软件包。请先安装提供 Zink 的 Mesa 和 Vulkan 加载器，再安装 `mesa-vulkan-icd-radeon` 软件包。该软件包由 Xclipse 分支的 `termux-packages` 构建；请从 <https://github.com/NoNameWasDefined/termux-packages/actions/runs/40779260304> 下载 `debs-aarch64-*.tar` 构建产物，解压后安装其中的 `mesa-vulkan-icd-radeon_27.0.0_aarch64.deb`：

   ```sh
   pkg install mesa vulkan-loader vulkan-tools
   echo "a7bd6642565c935d5f139aa509579bc656ce64ab56d39df2a73279c2d0557938  mesa-vulkan-icd-radeon_27.0.0_aarch64.deb" | sha256sum -c - &&
       pkg reinstall ./mesa-vulkan-icd-radeon_27.0.0_aarch64.deb
   ```

   可使用以下命令确认驱动已被识别：

   ```sh
   VK_DRIVER_FILES=$PREFIX/share/vulkan/icd.d/radeon_icd.json vulkaninfo --summary
   ```

   输出中应显示 `AMD Radeon Graphics (RADV ...)`，且设备为 `.sgpu`。

   **Linux 容器**

   本项目构建的 Debian 13 和 Ubuntu 26.04 容器镜像已经内置 glibc 版本的 RADV Xclipse 驱动：`/usr/lib/xclipse/libvulkan_radeon.so` 及 ICD 文件 `/usr/share/vulkan/icd.d/radeon_xclipse_icd.aarch64.json`。

   如需在 Debian/Ubuntu 容器中手动安装，请安装 X11/xcb、Wayland、Vulkan 加载器和 C++ 运行库，从 <https://github.com/JimVulkan/radv-xclipse/releases/tag/v1.9.5> 下载 `radv-xclipse-glibc-27.0.0-devel-1fb017b.zip`，解压后以 root 身份运行其中的 `install.sh`：

   ```sh
   # Ubuntu 26.04 使用本项目的 Mesa 时还需安装 libllvm21
   sudo apt install unzip vulkan-tools libvulkan1 libstdc++6 libwayland-client0 libx11-xcb1 \
       libxcb1 libxcb-dri3-0 libxcb-present0 libxcb-randr0 libxcb-shm0 \
       libxcb-sync1 libxcb-xfixes0 libxshmfence1
   echo "457b19ef3d26a7a8593b798697df6acec7fbaff5039cd6aff9f91c4801f8fef7  radv-xclipse-glibc-27.0.0-devel-1fb017b.zip" | sha256sum -c - &&
   unzip radv-xclipse-glibc-27.0.0-devel-1fb017b.zip -d /tmp/radv-xclipse &&
   sudo sh /tmp/radv-xclipse/radv-xclipse-glibc-27.0.0-devel-1fb017b/install.sh
   ```

   可使用以下命令确认驱动已被识别：

   ```sh
   VK_DRIVER_FILES=/usr/share/vulkan/icd.d/radeon_xclipse_icd.aarch64.json vulkaninfo --summary
   ```

   请确保容器内的 `/dev/dri/renderD*` 可读；`proot-distro` 默认会绑定 `/dev`。

   一键脚本会自动配置 Xclipse 图形路径：

   * **原生修改版 Mesa：** 当 `/dev/kgsl-3d0` 不可读、存在可读渲染节点，并且设置了 `TERMUX_VERSION`、`PREFIX` 和有效的 `MESA_XCLIPSE_PREFIX` 时，脚本会导出 `MESA_XCLIPSE_PREFIX`、`LD_LIBRARY_PATH="$MESA_XCLIPSE_PREFIX/lib:$PREFIX/lib"`、`LIBGL_DRIVERS_PATH="$MESA_XCLIPSE_PREFIX/lib/dri"`、`__EGL_VENDOR_LIBRARY_FILENAMES="$MESA_XCLIPSE_PREFIX/share/glvnd/egl_vendor.d/50_mesa.json"`、`__GLX_VENDOR_LIBRARY_NAME=mesa`、`MESA_LOADER_DRIVER_OVERRIDE=radeonsi`、`GALLIUM_DRIVER=radeonsi`、`LIBGL_KOPPER_DISABLE=1`、`MESA_XCLIPSE_DRM_DEVICE=<渲染节点>`，并将 `VK_DRIVER_FILES` 指向该前缀中的 RADV ICD。
   * **原版原生回退：** 当修改版 Mesa 前缀缺失或不完整时，脚本会导出 `MESA_LOADER_DRIVER_OVERRIDE=zink`、`GALLIUM_DRIVER=zink` 和 `VK_DRIVER_FILES=$PREFIX/share/vulkan/icd.d/radeon_icd.json`。
   * **glibc 容器：** 容器内的 glibc ICD 与 `libvulkan_radeon.so` 优先，并配置 Zink + RADV。脚本会清除继承的 `TERMUX_VERSION`、`PREFIX`、`MESA_XCLIPSE_PREFIX` 及原生 Mesa 驱动变量，避免 Termux 环境影响容器驱动。
   * **渲染节点：** 正常情况下，KWin 会收到指向检测到的 `sgpu` 渲染节点的 `ANLAND_DRM_DEVICE`；若无法确定，会依次回退到 `/dev/dri/renderD128` 和第一个可读的渲染节点。
   * **Surfaceless 回退：** 运行脚本时设置 `ANLAND_XCLIPSE_SURFACELESS=1`，可以保留所选的修改版 Mesa/RADV 或 Zink/RADV 配置，但改为设置 `ANLAND_NO_DRM_DEVICE=1` 和 `EGL_PLATFORM=surfaceless`，不向 KWin 传递 DRM 设备。该方案主要用于 KWin；Weston 和 Mutter 的 Anland 后端本身已使用 surfaceless EGL。

5. 锁定 XWayland、KWin、Weston、Mutter 和 Mesa 等软件包的版本，避免其受到更新的影响。

   比如在 Termux Native 中：

   ```sh
   apt-mark hold xwayland kwin weston layer-shell-qt mutter libical spidermonkey mesa mesa-vulkan-icd-radeon
   ```

   又如在 Debian 13 或 Ubuntu 26.04 容器中：

   ```sh
   sudo apt-mark hold xwayland libegl-mesa0 libgbm1 libgl1-mesa-dri libglx-mesa0 mesa-libgallium mesa-vulkan-drivers weston libweston-* kwin-common kwin-data kwin-wayland libkwin6 gir1.2-mutter-* libmutter-* mutter mutter-common mutter-common-bin
   ```

> [!TIP]
> 上述方法会在每次手动安装/更新相关的软件包时自动解除版本锁定。如需“一劳永逸”，可以添加软件包管理器的配置文件。
>
> <details>
> <summary>对于 Termux Native</summary>
>
> 添加文件 `$PREFIX/etc/apt/preferences.d/hold-anland-package`：
>
> ```text
> Package: xwayland kwin weston layer-shell-qt mutter libical spidermonkey mesa mesa-vulkan-icd-radeon
> Pin: release *
> Pin-Priority: -1
> ```
>
> </details>
> <details>
> <summary>对于 Debian 13 或 Ubuntu 26.04</summary>
>
> 添加文件 `/etc/apt/preferences.d/hold-anland-package`：
>
> ```text
> Package: xwayland libegl-mesa0 libgbm1 libgl1-mesa-dri libglx-mesa0 mesa-libgallium mesa-vulkan-drivers weston libweston-* kwin-common kwin-data kwin-wayland libkwin6 gir1.2-mutter-* libmutter-* mutter mutter-common mutter-common-bin
> Pin: release *
> Pin-Priority: -1
> ```
>
> </details>
>
> 如果后续遇到安装或更新其他软件包失败的问题，可以执行 `apt-mark unhold <包名>` 命令并删除 `hold-anland-package` 配置文件以解除版本锁定。
>
> 安装在 `$HOME/opt` 下的原生修改版 Mesa 独立于 Termux 软件包管理器；锁定或更新系统 Mesa 软件包时，请保留这些文件。

## 使用

1. 在 Termux 启动守护程序：

   ```sh
   killall anland > /dev/null 2>&1; anland > /dev/null 2>&1 &
   # 此版本守护程序会自动启动 Binder 桥。
   ```

2. 如果实际运行环境是 Linux 容器的话，需要将 Termux 的 `$TMPDIR/anland` 目录绑定挂载到容器内部的 `/tmp/anland`。

   比如 PRoot-Distro 容器在登录时需添加 `--shared-tmp` 选项：

   ```sh
   proot-distro login debian --shared-tmp
   ```

3. 进入实际运行环境后，下载并运行以下一键脚本。

> [!TIP]
> 为了使音频服务正常运行，执行脚本前请先确认 PipeWire 已安装。如 Termux 中的 `pipewire` 包，Debian/Ubuntu 中的 `pipewire-audio`、`pipewire-libcamera` 和 `libcanberra-pulse` 包。

   KDE Plasma：[startplasma-anland.sh](../scripts/startplasma-anland.sh)

   ```sh
   curl -LO https://github.com/exfurr-bash/anland-termux/raw/refs/heads/main/scripts/startplasma-anland.sh
   chmod +x ./startplasma-anland.sh
   ./startplasma-anland.sh
   ```

   Weston：[startweston-anland.sh](../scripts/startweston-anland.sh)

   ```sh
   curl -LO https://github.com/exfurr-bash/anland-termux/raw/refs/heads/main/scripts/startweston-anland.sh
   chmod +x ./startweston-anland.sh
   ./startweston-anland.sh
   ```

   GNOME：[startgnome-anland.sh](../scripts/startgnome-anland.sh)

   ```sh
   curl -LO https://github.com/exfurr-bash/anland-termux/raw/refs/heads/main/scripts/startgnome-anland.sh
   chmod +x ./startgnome-anland.sh
   ./startgnome-anland.sh
   ```

4. 切换到 Android 的“Anland Termux”应用，开始享受 Wayland 桌面。

> [!TIP]
>
> * 如果桌面黑屏的话，可以尝试先打开“Anland Termux”应用并将其放在后台，然后再运行一键脚本。
> * 如果使用一键脚本无法进入 KDE Plasma 桌面或者桌面会话容易崩溃的话，则可以根据实际运行环境使用以下的命令手动启动桌面会话。**请留意命令中的注释，根据实际情况进行选择。** 目前以下命令的限制是无法启动 PipeWire 音频服务，还需要在“Anland Termux”应用的设置里**关闭麦克风和摄像头的转发** 。对于搭载三星 Xclipse GPU 的设备，请按实际情况使用下方注释中的修改版 Mesa（Termux 原生环境）或 Zink + RADV（Linux 容器及原生回退方案）替换 Freedreno (KGSL) 方案。在手动启动命令中，请将 `VK_DRIVER_FILES` 指向检测到的 Xclipse ICD，并将 `ANLAND_DRM_DEVICE` 设置为 `sgpu` 渲染节点（例如 `/dev/dri/renderD128`），或保留 surfaceless 回退设置（`ANLAND_NO_DRM_DEVICE=1` 和 `EGL_PLATFORM=surfaceless`）。使用一键脚本时会自动选择 `ANLAND_DRM_DEVICE`，也可通过 `ANLAND_XCLIPSE_SURFACELESS=1` 启用 surfaceless 回退方案。
>
>   <details>
>   <summary>Linux 容器</summary>
>
>   ```sh
>   #!/bin/bash
>   sudo chmod -R 777 /tmp/anland
>   killall plasmashell > /dev/null 2>&1; killall kwin_wayland > /dev/null 2>&1; killall startplasma > /dev/null 2>&1;
>   unset DISPLAY
>   export QT_QPA_PLATFORM=wayland XDG_CURRENT_DESKTOP=KDE XDG_SESSION_DESKTOP=KDE
>   export ANLAND_SOCKET=/tmp/anland/display_daemon.sock ANLAND=1
>   
>   # 无法直接使用 DRM 设备时，使用以下回退配置
>   # unset ANLAND_DRM_DEVICE
>   # export ANLAND_NO_DRM_DEVICE=1 EGL_PLATFORM=surfaceless
>   
>   # 常规路径，使用可读的渲染节点
>   export ANLAND_DRM_DEVICE=/dev/dri/renderD128
>   
>   # 开启 DMA-BUF 同步优化
>   export ANLAND_SKIP_IMPLICIT_SYNC_WAIT=1
>   
>   # 为搭载 Adreno GPU 的设备启用 Freedreno (KGSL) 驱动
>   export MESA_LOADER_DRIVER_OVERRIDE=kgsl TURNIP_KMD=kgsl GALLIUM_DRIVER=freedreno FD_FORCE_KGSL=1 XWAYLAND_FORCE_KGSL_SURFACELESS=1
>   
>   # 对于 Linux 容器中搭载三星 Xclipse GPU 的设备，改用 Zink + RADV Xclipse 驱动（并取消上面的 KGSL 变量）：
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
>   # 如果 startplasma-wayland 不能正常进入桌面（尤其在不是 Adreno GPU 的设备上），则可以尝试 plasmashell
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
>   <summary>Termux 原生环境</summary>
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
>   # 开启 DMA-BUF 同步优化
>   export ANLAND_SKIP_IMPLICIT_SYNC_WAIT=1
>   
>   # 为搭载 Adreno GPU 的设备启用 Freedreno (KGSL) 驱动
>   export MESA_LOADER_DRIVER_OVERRIDE=kgsl TURNIP_KMD=kgsl GALLIUM_DRIVER=freedreno FD_FORCE_KGSL=1 XWAYLAND_FORCE_KGSL_SURFACELESS=1
>   
>   # 对于搭载三星 Xclipse GPU 的设备，使用修改版原生 Mesa 时，请先加载 ~/.config/mesa-xclipse/env.sh，取消上面的 KGSL 行，并设置：
>   # unset TURNIP_KMD FD_FORCE_KGSL XWAYLAND_FORCE_KGSL_SURFACELESS VK_ICD_FILENAMES VK_ADD_DRIVER_FILES ANLAND_NO_DRM_DEVICE EGL_PLATFORM
>   # export ANLAND_DRM_DEVICE=/dev/dri/renderD128
>
>   # 如果改用 Termux 原版 RADV 软件包，还需清除修改版 Mesa 变量并使用 Zink + RADV：
>   # unset LD_LIBRARY_PATH LIBGL_DRIVERS_PATH __EGL_VENDOR_LIBRARY_FILENAMES __GLX_VENDOR_LIBRARY_NAME LIBGL_KOPPER_DISABLE MESA_XCLIPSE_PREFIX MESA_XCLIPSE_DRM_DEVICE
>   # export MESA_LOADER_DRIVER_OVERRIDE=zink GALLIUM_DRIVER=zink VK_DRIVER_FILES=$PREFIX/share/vulkan/icd.d/radeon_icd.json
>
>   rm -f $XDG_RUNTIME_DIR/wayland-* > /dev/null 2>&1
>   dbus-run-session startplasma-wayland > /dev/null 2>&1
>   ```
>
>   </details>
>
