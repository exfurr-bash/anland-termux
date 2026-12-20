# Anland: Termux Developer Documentation

**English** | [中文](developer-guide_zh.md)

---

## Project Structure

Based on Anland, this project connects the Android display client, the Termux daemon, and Wayland compositors in containers. Its main directories are:

- `app/`: Android display app.
  - The Java layer handles interactions including activities, settings, input, clipboard, camera, and audio.
  - `app/src/main/jni/` contains native code for Surface, dma-buf, Unix sockets, and the JNI bridge.
  - Its package name is `com.anland.termux` and its app name is `Anland Termux`.
  - The `standard` flavor uses the shared UID `com.termux` and is signed with `app/testkey_untrusted.jks` for the GitHub version of Termux.
  - The `compatible` flavor omits `sharedUserId`, keeps the same application ID, versionCode, and signing key, and appends `-compatible` to versionName.
- `termux/anland/`: the `anland` daemon on the Termux side, which relays control messages and file descriptors between the Android display client and the Wayland producer. Its default socket is `$TMPDIR/anland/display_daemon.sock`; if `TMPDIR` is unset, it falls back to `/data/data/com.termux/files/usr/tmp/anland/display_daemon.sock`.
- `termux/anland/AnlandBridge.java`: entry point bundled in the Termux package. It detects the installed APK and starts `CompatibleBridge` when needed.
- `packages/anland/`: draft Termux Packages recipe for building the daemon as a Termux package.
- `scripts/`: Helper startup scripts for KDE Plasma, GNOME, and Weston in the Termux native environment and PRoot, Chroot, and LXC containers.
- `images/`: ARM64 PRoot container image definitions for Debian 13 and Ubuntu 26.04. `images/packages.json` records download URLs for KWin, Mutter, Weston, XWayland, Mesa, and the glibc RADV Xclipse driver build artifacts.
- `tools/`: local build entry points for the Android app and the Termux daemon.
- `.github/workflows/`: GitHub Actions workflows for APKs, Debian packages, and container images.
- `docs/`: English and Chinese user and developer documentation; Chinese files use the `_zh.md` suffix.
- `out/`: local build output directory for APKs and the daemon; do not commit it to Git.

## Transports

### Standard Transport

The standard APK relies on Android's shared-UID mechanism and is intended for the GitHub release of Termux:

1. The `standard` flavor manifest declares `android:sharedUserId="com.termux"` and is signed with `app/testkey_untrusted.jks`. During installation, Android verifies that its signature matches the installed Termux package; when it does, both apps run under the same Linux UID.
2. The `anland` daemon listens on `display_daemon.sock` as the Termux UID. Because the standard APK runs with that UID too, its display client can access the Unix socket without cross-UID socket permissions or an extra bridge process.
3. After `MainActivity` configures the default or user-selected socket path, the native consumer calls `connect_to_deamon()` outside compatible mode. That function calls `connect_unix()` to connect directly to the daemon. This path does not use Binder.
4. Once the control connection is established, the native display context sends the consumer hello and its display-side file descriptors. The daemon registers it as the consumer, then relays screen information and required file descriptors when the Wayland producer connects.

This transport depends on the Termux and standard APK signatures matching. F-Droid Termux and variants signed with a different key cannot meet that condition, so Android rejects installation or updates of the standard APK; use the compatible APK in those environments. Use the `anland` command for either variant.

### Compatible Transport

The compatible APK follows the standalone Termux:X11 transport and does not need
the F-Droid signing key:

1. Once it is listening, `anland` passes the resolved socket path to a child process. The child uses `/system/bin/app_process` to start `com.anland.termux.AnlandBridge` from the Termux package's `anland-bridge.jar`. It does not execute code from the installed APK.
2. The entry point checks whether the installed app declares a shared UID. For the standard APK or if no APK is found, the child exits and the daemon keeps listening. For the compatible APK, it starts `CompatibleBridge`, which sends a package-targeted broadcast containing an `ICompatibleBridge` Binder.
3. `MainActivity` calls `getConnection()` only once the Surface is ready. The bridge then connects to the daemon as the Termux UID and returns a duplicate socket fd. `Native.nativeSetCompatibleFd()` supplies it to `connect_to_deamon_with_fd()`. Do not connect ahead of time: the daemon waits for the consumer hello synchronously.
4. The native display context owns that fd for its lifetime. The existing fallback protocol can still redeposit data/fence/audio fds over the same connection without changes to the producer. The bridge continues to broadcast its Binder so a recreated Activity can reconnect.

The daemon manages the bridge child's lifetime. For debugging, `anland --daemon-only` skips the bridge. Both `anland PATH` and `anland --socket PATH` still select a socket path. When using a custom path with the standard APK, set the same path in the app. In PRoot, continue to use `--shared-tmp` to share the socket directory.

The APK retains `CompatibleBridge.main()` and its R8 keep rule for older Termux packages. The new package builds the bridge from the same Java and AIDL sources without loading the entry point from the APK.

## Debugging

Set debugging variables before running the startup script. The examples below work in both the Termux native environment and containers. PRoot-Distro must be entered with `--shared-tmp`; Chroot and LXC containers must share the directory containing the Anland socket with Termux.

### Helper Startup Scripts

All three helper startup scripts select a graphics path at startup and configure the session environment after clearing inherited driver-selection variables:

- **Freedreno / Turnip (KGSL):** used when `/dev/kgsl-3d0` is readable. The scripts set `MESA_LOADER_DRIVER_OVERRIDE=kgsl`, `TURNIP_KMD=kgsl`, `GALLIUM_DRIVER=freedreno`, `FD_FORCE_KGSL=1`, and `XWAYLAND_FORCE_KGSL_SURFACELESS=1`.
- **Samsung Xclipse — Termux native patched Mesa:** used when KGSL is unavailable, a readable `/dev/dri/renderD*` node exists, and `TERMUX_VERSION`, `PREFIX`, and `MESA_XCLIPSE_PREFIX` are set. The scripts validate the prefix by requiring readable `lib/libEGL_mesa.so` (or `libEGL_mesa.so.0`), `lib/dri/radeonsi_dri.so`, `lib/libvulkan_radeon.so`, `share/glvnd/egl_vendor.d/50_mesa.json`, and a `share/vulkan/icd.d/*radeon*.json` file, and select the first matching `radeon*.json` as the ICD. They set `MESA_XCLIPSE_PREFIX` (normalized without a trailing slash), `MESA_LOADER_DRIVER_OVERRIDE=radeonsi`, `GALLIUM_DRIVER=radeonsi`, `LIBGL_DRIVERS_PATH=$prefix/lib/dri`, `LD_LIBRARY_PATH=$prefix/lib:$PREFIX/lib`, `__EGL_VENDOR_LIBRARY_FILENAMES=$prefix/share/glvnd/egl_vendor.d/50_mesa.json`, `__GLX_VENDOR_LIBRARY_NAME=mesa`, `MESA_XCLIPSE_DRM_DEVICE=<render node>`, `LIBGL_KOPPER_DISABLE=1`, and `VK_DRIVER_FILES` to the prefix ICD.
- **Samsung Xclipse — fallback and containers:** if no valid native patched Mesa prefix is selected, the scripts configure Mesa Zink over the RADV Xclipse driver. ICD discovery prefers the glibc container driver (`/usr/share/vulkan/icd.d/radeon_xclipse_icd.aarch64.json` with `/usr/lib/xclipse/libvulkan_radeon.so`), then the stock Termux native driver (`$PREFIX/share/vulkan/icd.d/radeon_icd.json` with `$PREFIX/lib/libvulkan_radeon.so`) when `TERMUX_VERSION` and `PREFIX` are set. Presence of a container Xclipse ICD or library under `/usr` unsets inherited `TERMUX_VERSION`, `PREFIX`, and `MESA_XCLIPSE_PREFIX`, keeping container selection and session setup in the container runtime. This path sets `MESA_LOADER_DRIVER_OVERRIDE=zink`, `GALLIUM_DRIVER=zink`, and `VK_DRIVER_FILES` to the detected ICD. An Xclipse path is selected only when a readable ICD and its `libvulkan_radeon.so` are both available and a readable `/dev/dri/renderD*` node exists.
- **Render-node detection:** scans readable `/dev/dri/renderD*` nodes, prefers one whose `/sys/class/drm/<node>/device/uevent` contains `DRIVER=sgpu` (or whose driver symlink resolves to `sgpu`), and otherwise falls back to `/dev/dri/renderD128` and then the first readable node. KWin receives `ANLAND_DRM_DEVICE` set to the detected render node, and the patched Mesa path also uses it for `MESA_XCLIPSE_DRM_DEVICE`.
- **Surfaceless fallback:** set `ANLAND_XCLIPSE_SURFACELESS=1` before starting any helper script to keep the selected Xclipse stack (patched Mesa/RADV or Zink/RADV) but unset `ANLAND_DRM_DEVICE` and set `ANLAND_NO_DRM_DEVICE=1` and `EGL_PLATFORM=surfaceless` instead of passing KWin a DRM device. This is mainly useful for KWin when the normal Xclipse device path cannot initialize; the Weston and Mutter Anland backends already use surfaceless EGL.

Common environment setup clears inherited `ANLAND_DRM_DEVICE`, `ANLAND_NO_DRM_DEVICE`, `EGL_PLATFORM`, `MESA_LOADER_DRIVER_OVERRIDE`, `TURNIP_KMD`, `GALLIUM_DRIVER`, `LD_LIBRARY_PATH`, `LIBGL_DRIVERS_PATH`, `LIBGL_ALWAYS_SOFTWARE`, `LIBGL_ALWAYS_INDIRECT`, `LIBGL_KOPPER_DISABLE`, `__EGL_VENDOR_LIBRARY_FILENAMES`, `__GLX_VENDOR_LIBRARY_NAME`, `MESA_XCLIPSE_PREFIX`, `MESA_XCLIPSE_DRM_DEVICE`, `FD_FORCE_KGSL`, `XWAYLAND_FORCE_KGSL_SURFACELESS`, `VK_DRIVER_FILES`, `VK_ICD_FILENAMES`, and `VK_ADD_DRIVER_FILES`. Detection runs before this reset; `enable_xclipse` re-exports `MESA_XCLIPSE_PREFIX` only when the native patched Mesa path is active. `ANLAND_XCLIPSE_SURFACELESS` is intentionally preserved so the fallback survives this reset.

#### KDE Plasma

Script: `scripts/startplasma-anland.sh`

- `ANLAND_PLASMA_DEBUG=1`: stops redirecting standard output and standard error from `startplasma-wayland`, KWin, and the Plasma session, so startup logs are displayed directly in the current terminal. The default is `0`. This variable does not change Qt logging categories; for more detailed KWin logs, also set `QT_LOGGING_RULES`.
- `ANLAND_AUDIO_DEBUG=1`: enables verbose logging for PipeWire, `pipewire-pulse`, and WirePlumber by setting the script’s `PIPEWIRE_DEBUG` and `WIREPLUMBER_DEBUG` variables. Logs are saved in the directory containing the Anland socket, usually `$TMPDIR/anland/` in Termux or `/tmp/anland/` in containers.
- `ANLAND_SKIP_IMPLICIT_SYNC_WAIT`: defaults to `1` only when unset, allowing patched KWin to skip its extra implicit dma-buf synchronization wait. Existing values are preserved and exported; set `ANLAND_SKIP_IMPLICIT_SYNC_WAIT=0` before starting the script to retain that wait.
- `ANLAND_XCLIPSE_SURFACELESS=1`: forces the Xclipse (patched native Mesa or Zink/RADV) surfaceless fallback described above.

For example, to display debug output from Plasma, KWin, and audio services at the same time:

```sh
ANLAND_PLASMA_DEBUG=1 \
ANLAND_AUDIO_DEBUG=1 \
QT_LOGGING_RULES='kwin*.debug=true' \
scripts/startplasma-anland.sh
```

#### Weston

Script: `scripts/startweston-anland.sh`

- `ANLAND_WESTON_DEBUG=1`: adds `--debug` to Weston, enabling the `weston_debug_v1` debugging protocol and the Weston screenshot interface. It does not automatically subscribe to additional log scopes.
- `ANLAND_AUDIO_DEBUG=1`: enables verbose logging for PipeWire, `pipewire-pulse`, and WirePlumber.
- `ANLAND_LOG_DIR=<directory>`: sets the directory for audio-service logs; the default is `$XDG_RUNTIME_DIR/anland-logs`.
- `ANLAND_XCLIPSE_SURFACELESS=1`: forces the Xclipse (patched native Mesa or Zink/RADV) surfaceless fallback for the session.

For example:

```sh
ANLAND_WESTON_DEBUG=1 \
ANLAND_AUDIO_DEBUG=1 \
ANLAND_LOG_DIR=/tmp/anland-logs \
scripts/startweston-anland.sh
```

> [!WARNING]
> Weston’s `--debug` lets clients read debugging information and capture output, and may also allow malicious clients to block the compositor. Enable it only in trusted local debugging sessions, and disable it when debugging is complete.

#### GNOME

Script: `scripts/startgnome-anland.sh`

- `ANLAND_GNOME_DEBUG=1`: prints GNOME Shell, `gnome-session`, `gnome-session-service`, and Termux XSettings logs to the current terminal instead of redirecting them to files. The default is `0`.
- `ANLAND_AUDIO_DEBUG=1`: enables verbose PipeWire, `pipewire-pulse`, and WirePlumber logs.
- `ANLAND_GNOME_XWAYLAND=0`: disables XWayland. The default is `1`; use this for a Wayland-only GNOME session.
- `GNOME_WAYLAND_DISPLAY=<socket name>`: changes the Wayland socket name. The default is `wayland-anland`.
- `ANLAND_SOCKET=<path>`: overrides the Anland display-daemon socket path.
- `ANLAND_LOG_DIR=<directory>`: changes the directory for GNOME session, XSettings, D-Bus, and audio logs. The default is `$XDG_RUNTIME_DIR/anland-logs`.
- `ANLAND_XCLIPSE_SURFACELESS=1`: forces the Xclipse (patched native Mesa or Zink/RADV) surfaceless fallback for the session.

The helper starts GNOME through `dbus-run-session`, prepares an Anland GNOME session definition, starts a private compatibility system bus when the container system bus is unavailable, and falls back to a standalone GNOME session service when a user systemd manager is not available. In Termux native sessions it starts the XSettings service after Mutter publishes the XWayland environment so X11 applications can receive the correct scaling information.

For example, to start GNOME with session and audio logs in the terminal:

```sh
ANLAND_GNOME_DEBUG=1 \
ANLAND_AUDIO_DEBUG=1 \
ANLAND_LOG_DIR=/tmp/anland-gnome-logs \
scripts/startgnome-anland.sh
```

### KWin

KWin uses Qt logging categories. When using the helper startup script, you must also set `ANLAND_PLASMA_DEBUG=1`; otherwise, the script discards KWin’s standard output and standard error.

- `QT_LOGGING_RULES='kwin*.debug=true'`: enables all debugging categories whose names start with `kwin`, producing a large volume of logs.
- `QT_LOGGING_RULES='kwin_core.debug=true;kwin_backend_anland.debug=true;kwin_scene_opengl.debug=true'`: enables only core, Anland backend, and OpenGL scene logs. This is suitable for most display issues in this project.
- `KWIN_GL_DEBUG=1`: lets KWin receive all OpenGL debugging messages when the driver supports OpenGL debug output. It is usually used with `kwin_scene_opengl.debug=true`.
- `KWIN_XWAYLAND_DEBUG=1`: sets `WAYLAND_DEBUG=1` for the XWayland instance started by KWin, printing Wayland protocol traffic between XWayland and KWin.
- `WAYLAND_DEBUG=1 <Wayland client>`: traces Wayland protocol traffic only for the specified client. This is usually easier to analyze than enabling protocol logging for the entire desktop.

A common combination for debugging the Anland backend and OpenGL initialization:

```sh
ANLAND_PLASMA_DEBUG=1 \
KWIN_GL_DEBUG=1 \
QT_LOGGING_RULES='kwin_core.debug=true;kwin_backend_anland.debug=true;kwin_scene_opengl.debug=true' \
scripts/startplasma-anland.sh 2>&1 | tee kwin-anland.log
```

### Mutter

Mutter is the GNOME compositor started by `gnome-shell` in the Anland session. The GNOME helper passes the Anland-specific `--anland`, `--anland-socket`, and `--wayland-display` options to GNOME Shell, which starts Mutter with the Anland backend. Use `ANLAND_GNOME_DEBUG=1` when debugging so GNOME Shell and Mutter output is not redirected to log files.

- `MUTTER_DEBUG=<topics>`: enables Mutter debug topics. Useful topics include `backend`, `render`, `wayland`, `input`, `kms`, `screen-cast`, `remote-desktop`, `x11`, and `startup`; multiple topics are comma-separated.
- `MUTTER_DEBUG_PAINT=<topics>`: enables paint diagnostics such as `opaque-region`, `disable-direct-scanout`, and `sync-cursor-primary`.
- `MUTTER_VERBOSE=1`: enables verbose Mutter logging when the build includes verbose-mode support.
- `COGL_DEBUG=show-source,performance`: enables Cogl graphics diagnostics, including shader-source and performance output. Use only the topics needed for the issue.
- `G_DEBUG=fatal-warnings,fatal-criticals`: makes GLib warnings and critical messages stop the process, which is useful when attaching GDB but can terminate the desktop session.

GNOME Shell also includes Looking Glass. Press `Alt+F2`, enter `lg`, and use it to inspect Mutter state, enable debug topics at runtime, show damage, or run GNOME Shell JavaScript. This is usually more convenient than restarting the entire session for a small compositor or shell investigation.

For example, to inspect Anland backend, rendering, and Wayland initialization:

```sh
ANLAND_GNOME_DEBUG=1 \
MUTTER_DEBUG=backend,render,wayland \
scripts/startgnome-anland.sh 2>&1 | tee mutter-anland.log
```

### Weston

`startweston-anland.sh` passes additional command-line arguments through to Weston unchanged. In addition to `ANLAND_WESTON_DEBUG=1`, you can use Weston’s built-in logging options:

- `--log=<file>`: appends Weston logs to the specified file.
- `--logger-scopes=<scope list>`: writes the specified scopes directly to the log. Common scopes include the general `log`, Wayland protocol traffic `proto`, and latency analysis `timeline`; available scopes depend on the Weston version and loaded backends.
- `--flight-rec-scopes=<scope list>`: writes the specified scopes to a ring buffer, which is useful for retaining recent information before a crash.
- `--wait-for-debugger`: pauses Weston after startup so that GDB can be attached. Send `SIGCONT` after attaching to continue execution.

For example, to write general logs and protocol traffic to a file:

```sh
scripts/startweston-anland.sh \
    --log=/tmp/weston.log \
    --logger-scopes=log,proto
```

The `proto` log can contain window titles, input, and client interactions. Review and remove sensitive information before sharing it.

### Mesa

Mesa debugging variables are inherited by KWin, Weston, XWayland, and the applications they start, and can be used with either helper startup script:

- `MESA_DEBUG=1`: enables Mesa error messages.
- `MESA_LOG_LEVEL=debug`: allows debug-level logs to be emitted.
- `EGL_LOG_LEVEL=debug`: enables detailed logs for EGL loading, configuration, and contexts.
- `LIBGL_DEBUG=verbose`: prints LibGL/GLX driver-loading information, useful for troubleshooting OpenGL applications under XWayland.
- `MESA_LOG_FILE_AUTO=1`: creates a separate `mesa_<process name>_<PID>_*.log` for each process in `/tmp/`, preventing multiple desktop processes from sharing one log file.
- `TU_DEBUG=startup`: prints Turnip Vulkan driver startup and device-initialization information.
- `FD_MESA_DEBUG=msgs,perf`: prints Freedreno Gallium driver messages and performance warnings.
- `RADV_XCLIPSE_LOG=1`: prints the RADV Xclipse `[BUILD]` line and diagnostic markers to stderr; `RADV_XCLIPSE_LOG=2` adds the verbose trace. In containers this is the glibc build’s equivalent of the Android build’s `debug.radv_xclipse_log` property.
- `MESA_VK_WSI_DEBUG=sw`: forces the RADV Xclipse driver to present through a CPU copy, useful when a container’s X server lacks DRI3 or a Wayland compositor lacks linux-dmabuf support.
- `VK_LOADER_DEBUG=error,warn`: prints Vulkan loader ICD discovery and loading diagnostics, useful when `VK_DRIVER_FILES` does not resolve to the expected driver.

For example, to record Mesa and EGL logs while Plasma/KWin starts:

```sh
ANLAND_PLASMA_DEBUG=1 \
MESA_DEBUG=1 \
MESA_LOG_LEVEL=debug \
EGL_LOG_LEVEL=debug \
MESA_LOG_FILE_AUTO=1 \
scripts/startplasma-anland.sh
```

When troubleshooting Qualcomm GPU hangs or rendering errors, you can also try options such as `TU_DEBUG=flushall`, `TU_DEBUG=syncdraw`, or `FD_MESA_DEBUG=flush` individually, according to the symptom. These options force synchronization, flush caches, or alter rendering paths; they can significantly reduce performance and mask timing issues. Do not use them in normal startup configurations or enable many of them at once.

> [!NOTE]
> All three startup scripts select a graphics path automatically. They use Freedreno/Turnip when `/dev/kgsl-3d0` is readable; otherwise they require an Xclipse ICD and a readable `/dev/dri/renderD*` node. In Termux native, a validated `MESA_XCLIPSE_PREFIX` selects the patched Mesa RadeonSI/RADV stack; otherwise the scripts configure Mesa Zink over the stock native RADV package (or, in containers, the glibc RADV Xclipse driver) and select the `sgpu` render node (falling back to `/dev/dri/renderD128` and then the first readable node). The scripts clear inherited driver-selection variables such as `MESA_LOADER_DRIVER_OVERRIDE`, `TURNIP_KMD`, `GALLIUM_DRIVER`, `VK_DRIVER_FILES`, `VK_ICD_FILENAMES`, `LD_LIBRARY_PATH`, `LIBGL_DRIVERS_PATH`, and `MESA_XCLIPSE_PREFIX`. Do not use these variables to bypass the scripts’ device detection when collecting logs. If you need to force a graphics path, first confirm the device nodes and driver capabilities in both the Termux native environment and containers; for Xclipse, `ANLAND_XCLIPSE_SURFACELESS=1` is the supported fallback for KWin.

## Build

### Android Display App

Requirements:

```text
Android Gradle Plugin 9.4.0
Gradle 9.7.1
Android NDK 29.0.14206865
minSdk 30
compileSdk 37
compileSdkMinor 2
targetSdk 37
```

Build script:

```sh
tools/build-app.sh
```

This builds the `standardDebug` flavor. The compatible flavor is built with:

```sh
tools/build-compatible-app.sh
```

Build artifacts:

```text
out/AnlandTermux-<version>.apk
out/AnlandTermux-<version>-compatible.apk
```

Both flavors use `app/testkey_untrusted.jks` and the same `versionCode`. The
compatible flavor gets its `-compatible` versionName suffix from Gradle.

### Anland Daemon

Build script:

```sh
tools/build-termux-anland.sh
```

The script uses a native compiler in Termux and the Android NDK on a Linux host. The bridge also requires a JDK, `aidl`, `d8`, and an Android platform `android.jar`. Set `ANDROID_HOME` for an SDK installation, or select individual tools and files with `JAVAC`, `AIDL`, `D8`, and `ANDROID_JAR`.

```text
out/anland
out/anland-bridge.jar
```

When copying the artifacts manually, keep them together and keep the JAR read-only. `make -C termux/anland install` and the package recipe install them to `$PREFIX/bin/anland` and `$PREFIX/libexec/anland/anland-bridge.jar`, respectively. They no longer install an `anland-compatible` command.

The draft Termux package recipe is located at:

```text
packages/anland/build.sh
```

Related pull request: https://github.com/lfdevs/termux-packages/pull/11

### XWayland

- Repository: https://github.com/lfdevs/xwayland
- Debian branch: `debian-unstable`
- Ubuntu branch: `ubuntu/resolute`

After checking out the appropriate branch in a Linux container for the corresponding distribution, use `gbp` to build the Debian package:

```sh
sudo apt update
sudo apt build-dep -y xwayland
sudo apt install -y git ccache build-essential devscripts fakeroot quilt git-buildpackage pristine-tar
origtargz
gbp buildpackage -uc -us -jauto --git-ignore-branch --git-no-pristine-tar
```

Related Termux package pull request: https://github.com/lfdevs/termux-packages/pull/13

### KWin

- Repository: https://github.com/lfdevs/kwin
- Debian branch: `debian-unstable`
- Ubuntu branch: `ubuntu/resolute`

After checking out the appropriate branch in a Linux container for the corresponding distribution, use `gbp` to build the Debian package:

```sh
sudo apt update
sudo apt build-dep -y kwin
sudo apt install -y git ccache build-essential devscripts fakeroot quilt git-buildpackage pristine-tar
origtargz
gbp buildpackage -uc -us -jauto --git-ignore-branch --git-no-pristine-tar
```

Related Termux package pull request: https://github.com/lfdevs/termux-packages/pull/12

### Weston

- Repository: https://github.com/lfdevs/weston
- Debian branch: `debian-unstable`
- Ubuntu branch: `ubuntu/resolute`

After checking out the appropriate branch in a Linux container for the corresponding distribution, use `gbp` to build the Debian package:

```sh
sudo apt update
sudo apt build-dep -y weston
sudo apt install -y git ccache build-essential devscripts fakeroot quilt git-buildpackage pristine-tar
origtargz
gbp buildpackage -uc -us -jauto --git-ignore-branch --git-no-pristine-tar
```

Related Termux package pull request: https://github.com/lfdevs/termux-packages/pull/14

### Mutter

- Repository: https://github.com/lfdevs/mutter
- Debian branch: `debian/trixie`
- Ubuntu branch: `ubuntu/resolute-updates`

After checking out the appropriate branch in a Linux container for the corresponding distribution, use `gbp buildpackage` to build the Debian package:

```sh
sudo apt update
sudo apt build-dep -y mutter
sudo apt install -y git ccache build-essential devscripts fakeroot quilt git-buildpackage pristine-tar
origtargz
gbp buildpackage -uc -us -jauto --git-ignore-branch --git-no-pristine-tar
```

Related Termux package pull request: https://github.com/lfdevs/termux-packages/pull/21

### Mesa

- Repository: https://github.com/lfdevs/mesa-for-android-container
- Branch: `dev/adreno-main`

For build instructions, refer to that project’s developer documentation. This branch contains Freedreno and Turnip changes for Android containers; the generated archives are inputs when building the Debian 13 and Ubuntu 26.04 container images.

Related Termux package pull request: https://github.com/lfdevs/termux-packages/pull/25

### Mesa and RADV Xclipse

Samsung Xclipse GPUs are accelerated with a patched Mesa build providing native RadeonSI (OpenGL/GLES) and RADV (Vulkan). This repository does not build Mesa. The variants consumed by the helper scripts and container images are:

- **Termux native patched Mesa:** the helper scripts prefer a user-installed Xclipse Mesa prefix selected by `MESA_XCLIPSE_PREFIX` (for example `$HOME/opt/mesa-xclipse-6633133`). On the Galaxy A55, the tested build is revision `6633133` from <https://github.com/exfurr-bash/mesa-xclipse-patches> (Mesa 26.3.0-devel) with RadeonSI, RADV, Zink, Softpipe, GLVND EGL/GLX, and the EGL X11/Wayland platforms. Its `share/vulkan/icd.d/radeon_icd.aarch64.json` points to the prefix’s own `lib/libvulkan_radeon.so`. The device setup exports the prefix and driver paths from `~/.config/mesa-xclipse/env.sh`. The patch series blocks external memory and PRIME/DMA-BUF imports to avoid an unresolved `sgpu` kernel failure; applications requiring external buffer imports may fail, and direct accelerated compositor presentation remains unvalidated.
- **Termux native fallback:** the `mesa` package plus `mesa-vulkan-icd-radeon` built from <https://github.com/NoNameWasDefined/termux-packages> branch `radv-xclipse`. It installs `$PREFIX/lib/libvulkan_radeon.so` and `$PREFIX/share/vulkan/icd.d/radeon_icd.json`. The tested artifact is from <https://github.com/NoNameWasDefined/termux-packages/actions/runs/40779260304>. Used with Mesa Zink when `MESA_XCLIPSE_PREFIX` is unset or invalid.
- **glibc containers:** `radv-xclipse-glibc-27.0.0-devel-1fb017b.zip` from <https://github.com/JimVulkan/radv-xclipse/releases/tag/v1.9.5>. Its `install.sh` installs `/usr/lib/xclipse/libvulkan_radeon.so` and `/usr/share/vulkan/icd.d/radeon_xclipse_icd.aarch64.json`. The URL is recorded under the `xclipse` key in `images/packages.json` and passed to the Dockerfiles as `XCLIPSE_URL`. The driver requires glibc 2.29 or newer and the X11/xcb, Wayland, Vulkan loader, and C++ runtime libraries installed by the image Dockerfiles. Used with Mesa Zink.

## GitHub Actions

The repository provides nine workflows in [`.github/workflows/`](../.github/workflows/). Packages and container images target ARM64. The packages, APKs, checksums, and container images produced by the workflows are for releases and subsequent integration verification; they do not replace runtime tests of display, input, audio, and other behavior on a physical Android device.

> [!NOTE]
> The `tag` used by package-build workflows (referred to below as TAG) is passed directly to `git clone -b`. Workflows do not verify whether a TAG belongs to the selected distribution, nor do they automatically replace the default TAG in the input field when the distribution changes.
>
> **The TAG must correspond to the Linux distribution selected by `distribution`:**
>
> - For `Debian 13` (trixie), XWayland, KWin, and Weston must use TAGs created from the `debian-unstable` branch.
> - For `Ubuntu 26.04` (resolute), they must use TAGs created from the `ubuntu/resolute` branch.
> - For Mutter, Debian 13 must use TAGs created from `debian/trixie`, while Ubuntu 26.04 must use TAGs created from `ubuntu/resolute-updates`.
> - A mismatched TAG can build a package for one distribution with the build dependencies of another, causing the build to fail or producing a package that cannot be used in the target image.
> - The default TAGs displayed by the workflows are examples for convenience only. Before triggering a build, confirm the actual TAG to build in the corresponding source repository.

### Build Anland APK

Workflow file: [`build-anland-apk.yml`](../.github/workflows/build-anland-apk.yml)

Builds the Android APK, computes a SHA-256 checksum, and saves the APK and `sha256sums.txt` as build artifacts retained for 90 days.

Triggers:

- Pull requests: runs automatically when the target branch is `main` and the app, daemon recipe, Termux bridge, build tools or APK workflow changes, building the GitHub-provided PR merge ref.
- Manual: run with `workflow_dispatch`.

Manual input:

- `ref`: required Git reference to build; may be a branch, TAG, or commit. The default is `main`.

The build environment is fixed to JDK 21, Gradle 9.7.1, and Android NDK 29.0.14206865, and invokes both `tools/build-app.sh` and `tools/build-compatible-app.sh`. Pull-request builds add `-debug-<short SHA>` before the compatible suffix, for example `AnlandTermux-5.13.2-debug-70d1b85-compatible.apk`.

### Build Anland Daemon

Workflow file: [`build-anland-daemon.yml`](../.github/workflows/build-anland-daemon.yml)

Builds the package defined by `packages/anland/build.sh` with the Termux package build system for `aarch64` on Ubuntu 26.04. It checks out `termux/termux-packages` at `master`, runs its Docker-based package builder, and uploads the resulting `.deb` and `sha256sums.txt` as workflow artifacts.

Triggers:

- Pull requests: runs for pull requests targeting `main` when the package recipe, `termux/**`, the bridge Java/AIDL sources, `tools/build-termux-bridge.sh`, or this workflow file changes. It builds the pull request head commit from the head repository.
- Manual: run with `workflow_dispatch`.

Manual input:

- `ref`: required Git reference to build; defaults to `main`.

Before building, the workflow resolves the selected source to a commit and overrides `TERMUX_PKG_SRCURL` in the checked-out recipe with that commit's GitHub archive URL. The artifact confirms package build output; install and daemon runtime behavior still require separate validation.

### Build Termux desktop packages

[This manual workflow](../.github/workflows/build-termux-desktops.yml) builds aarch64 packages for XWayland, KWin, LayerShellQt, Weston and Mutter with GNOME Shell. Each job checks out a pinned commit of `lfdevs/termux-packages` and uploads its packages and `sha256sums.txt`. The native RADV package is installed separately.

Run `bash tests/xclipse.sh` to check driver selection and environment setup for all three launchers. The test covers KGSL priority, render-node selection, native patched Mesa detection and wiring (including a trailing slash and fallback to stock native Zink/RADV when the prefix is invalid), container ICD priority and isolation from inherited `TERMUX_VERSION`, `PREFIX`, and `MESA_XCLIPSE_PREFIX`, and surfaceless fallback for both patched Mesa and stock Zink/RADV. A container ICD or library under `/usr` makes the launchers ignore inherited Termux variables for both session setup and driver selection.

### Build Docker Images

Workflow file: [`build-images.yml`](../.github/workflows/build-images.yml)

Combines Dockerfiles in this repository with the KWin, Mutter, or Weston, XWayland, Mesa, and glibc RADV Xclipse ARM64 artifacts recorded in `images/packages.json`, then builds and pushes PRoot container images to GHCR. It also generates build provenance for image digests. The workflow resolves the `xclipse` URL and passes it to each Dockerfile as the `XCLIPSE_URL` build argument; every Dockerfile validates the argument, installs the runtime libraries required by the driver, downloads and extracts the archive, and runs its `install.sh`.

This workflow is manual only. Its inputs are:

- `distribution`: required Linux distribution; either `Debian 13` or `Ubuntu 26.04`. The default is `Ubuntu 26.04`.
- `desktop`: required desktop environment; `KDE Plasma`, `GNOME`, or `Weston`. The default is `KDE Plasma`.

Distribution, Dockerfile, and image-TAG mappings:

| Distribution | Codename | KDE Plasma Dockerfile / TAG | GNOME Dockerfile / TAG | Weston Dockerfile / TAG |
| --- | --- | --- | --- | --- |
| Debian 13 | `trixie` | `images/debian-plasma.Dockerfile` / `trixie-anland-plasma` | `images/debian-gnome.Dockerfile` / `trixie-anland-gnome` | `images/debian-weston.Dockerfile` / `trixie-anland-weston` |
| Ubuntu 26.04 | `resolute` | `images/ubuntu-plasma.Dockerfile` / `resolute-anland-plasma` | `images/ubuntu-gnome.Dockerfile` / `resolute-anland-gnome` | `images/ubuntu-weston.Dockerfile` / `resolute-anland-weston` |

The final image name is `ghcr.io/<repository owner>/debian:<TAG>` or `ghcr.io/<repository owner>/ubuntu:<TAG>`. This workflow has no manual TAG input; the image TAG is generated automatically from the selected distribution and desktop environment.

### Build XWayland Packages

Workflow file: [`build-xwayland.yml`](../.github/workflows/build-xwayland.yml)

Builds XWayland ARM64 Debian packages from a specified TAG in <https://github.com/lfdevs/xwayland>. It removes development and debug-symbol packages, then uploads the `.deb` files and `sha256sums.txt`, which are retained for 90 days.

This workflow is manual only. Its inputs are:

- `distribution`: required; either `Debian 13` or `Ubuntu 26.04`. The default is `Ubuntu 26.04`.
- `tag`: required. The default, `anland-1.11-ubuntu-2_24.1.10-90`, is for Ubuntu 26.04. When selecting Debian 13, you must replace it with an XWayland Debian TAG.

The workflow installs XWayland build dependencies in the selected distribution environment, builds with `gbp buildpackage`, and uses ccache to speed up subsequent runs.

### Build KWin Packages

Workflow file: [`build-kwin.yml`](../.github/workflows/build-kwin.yml)

Builds KWin ARM64 Debian packages from a specified TAG in <https://github.com/lfdevs/kwin>. It removes development and debug-symbol packages, then uploads the `.deb` files and `sha256sums.txt`, which are retained for 90 days.

This workflow is manual only. Its inputs are:

- `distribution`: required; either `Debian 13` or `Ubuntu 26.04`. The default is `Ubuntu 26.04`.
- `tag`: required. The default, `anland-5.8-4_6.6.4-0ubuntu92`, is for Ubuntu 26.04. When selecting Debian 13, you must replace it with a KWin Debian TAG.

The workflow installs KWin build dependencies in the selected distribution environment, builds with `gbp buildpackage`, and uses ccache to speed up subsequent runs.

### Build Mutter Packages

Workflow file: [`build-mutter.yml`](../.github/workflows/build-mutter.yml)

Builds Mutter ARM64 Debian packages from a specified TAG in <https://github.com/lfdevs/mutter>. It removes development, debug-symbol, and test packages, then uploads the `.deb` files and `sha256sums.txt`, which are retained for 90 days.

This workflow is manual only. Its inputs are:

- `distribution`: required; either `Debian 13` or `Ubuntu 26.04`. The default is `Debian 13`.
- `tag`: required. The default, `anland-5.13-debian-48.7-90`, is for Debian 13. When selecting Ubuntu 26.04, you must replace it with a Mutter TAG from `ubuntu/resolute-updates`.

The workflow builds inside a Debian trixie or Ubuntu resolute container, uses ccache, and invokes `gbp buildpackage` with a ccache-aware `debuild` builder.

### Build Weston Packages

Workflow file: [`build-weston.yml`](../.github/workflows/build-weston.yml)

Builds Weston ARM64 Debian packages from a specified TAG in <https://github.com/lfdevs/weston>. It removes development and debug-symbol packages, then uploads the `.deb` files and `sha256sums.txt`, which are retained for 90 days.

This workflow is manual only. Its inputs are:

- `distribution`: required; either `Debian 13` or `Ubuntu 26.04`. The default is `Debian 13`.
- `tag`: required. The default, `anland-5.13-debian-14.0.2-91`, is for Debian 13. When selecting Ubuntu 26.04, you must replace it with a Weston Ubuntu TAG.

The workflow installs Weston build dependencies in the selected distribution container, builds with `gbp buildpackage` using the `--git-no-pristine-tar` option, and uses ccache to speed up subsequent runs.

### Build Wayland Protocols Packages

> [!NOTE]
> This workflow is outdated and applies only to Anland: Termux 1.11.

Workflow file: [`build-wayland-protocols.yml`](../.github/workflows/build-wayland-protocols.yml)

Builds Wayland Protocols ARM64 Debian packages from a specified TAG in <https://github.com/lfdevs/wayland-protocols>, then uploads the `.deb` files and `sha256sums.txt`, which are retained for 90 days.

This workflow is manual only. Its inputs are:

- `distribution`: required; currently only `Debian 13` is available and is also the default.
- `tag`: required. The default, `anland-1.11-debian-1.44-90`, must be a TAG for Debian 13.

The workflow installs build dependencies in a Debian trixie container and builds with `gbp buildpackage`.
