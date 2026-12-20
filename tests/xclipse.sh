#!/usr/bin/env bash
# Exercise the detection and environment functions without launching a desktop.
set -euo pipefail
cd "$(dirname "$0")/.."
root=$(mktemp -d)
trap 'rm -rf -- "$root"' EXIT
native="$root/data/data/com.termux/files/usr"
container="$root/usr"
mesa="$root/opt/mesa-xclipse-test"
icd=share/vulkan/icd.d
drm="$root/sys/class/drm"
mkdir -p "$root/dev/dri" "$drm" "$native/$icd" "$native/lib" \
    "$container/$icd" "$container/lib/xclipse" \
    "$mesa/lib/dri" "$mesa/$icd" "$mesa/share/glvnd/egl_vendor.d"
touch "$native/$icd/radeon_icd.json" "$native/lib/libvulkan_radeon.so"
touch "$mesa/lib/libEGL_mesa.so" "$mesa/lib/libEGL_mesa.so.0" \
    "$mesa/lib/dri/radeonsi_dri.so" "$mesa/lib/dri/zink_dri.so" \
    "$mesa/lib/libvulkan_radeon.so" "$mesa/$icd/radeon_icd.aarch64.json" \
    "$mesa/share/glvnd/egl_vendor.d/50_mesa.json"

probe() (
    export TERMUX_VERSION=0.118.3 PREFIX="$native" XDG_RUNTIME_DIR="$root/run"
    export VK_DRIVER_FILES=old VK_ICD_FILENAMES=old VK_ADD_DRIVER_FILES=old
    export TURNIP_KMD=kgsl FD_FORCE_KGSL=1 XWAYLAND_FORCE_KGSL_SURFACELESS=1
    export EGL_PLATFORM=x11 ANLAND_NO_DRM_DEVICE=1 ANLAND_DRM_DEVICE=old
    export LD_LIBRARY_PATH=old LIBGL_DRIVERS_PATH=old
    export LIBGL_ALWAYS_SOFTWARE=1 LIBGL_ALWAYS_INDIRECT=1 LIBGL_KOPPER_DISABLE=0
    export __EGL_VENDOR_LIBRARY_FILENAMES=old __GLX_VENDOR_LIBRARY_NAME=old
    export MESA_XCLIPSE_DRM_DEVICE=old
    unset ANLAND_XCLIPSE_SURFACELESS MESA_XCLIPSE_PREFIX
    case $1 in
        prefix-only) unset TERMUX_VERSION ;;
        surfaceless|mesa-surfaceless) export ANLAND_XCLIPSE_SURFACELESS=1 ;;
    esac
    case $1 in
        mesa-surfaceless) export MESA_XCLIPSE_PREFIX="$mesa/" ;;
        mesa*|kgsl|incomplete) export MESA_XCLIPSE_PREFIX="$mesa" ;;
    esac
    source "$root/helper"
    set_common_environment
    [[ ! -v VK_ADD_DRIVER_FILES && ! -v VK_ICD_FILENAMES && ! -v VK_DRIVER_FILES ]]
    [[ ! -v LD_LIBRARY_PATH && ! -v LIBGL_DRIVERS_PATH && ! -v LIBGL_ALWAYS_SOFTWARE ]]
    [[ ! -v LIBGL_ALWAYS_INDIRECT && ! -v LIBGL_KOPPER_DISABLE ]]
    [[ ! -v __EGL_VENDOR_LIBRARY_FILENAMES && ! -v __GLX_VENDOR_LIBRARY_NAME ]]
    [[ ! -v MESA_XCLIPSE_PREFIX && ! -v MESA_XCLIPSE_DRM_DEVICE ]]
    case $1 in
        kgsl)
            [[ $ANLAND_HAVE_KGSL == 1 && $ANLAND_HAVE_XCLIPSE == 0 && -z $ANLAND_XCLIPSE_MESA_PREFIX ]]
            enable_kgsl
            [[ $TURNIP_KMD == kgsl && $GALLIUM_DRIVER == freedreno ]]
            [[ $MESA_LOADER_DRIVER_OVERRIDE == kgsl && ! -v LD_LIBRARY_PATH ]]
            exit ;;
        prefix-only|no-node)
            [[ $ANLAND_HAVE_XCLIPSE == 0 && -z $ANLAND_XCLIPSE_MESA_PREFIX ]]
            exit ;;
        incomplete)
            [[ $ANLAND_HAVE_XCLIPSE == 0 && -z $ANLAND_XCLIPSE_MESA_PREFIX ]]
            [[ ! -v MESA_XCLIPSE_PREFIX ]]
            exit ;;
        container|mesa-container)
            [[ ! -v TERMUX_VERSION && ! -v PREFIX && ! -v MESA_XCLIPSE_PREFIX ]]
            expected="$container/$icd/radeon_xclipse_icd.aarch64.json" ;;
        mesa|mesa-surfaceless)
            expected="$mesa/$icd/radeon_icd.aarch64.json" ;;
        *)
            expected="$native/$icd/radeon_icd.json" ;;
    esac
    [[ $ANLAND_HAVE_XCLIPSE == 1 ]]
    enable_xclipse
    [[ ! -v TURNIP_KMD && ! -v FD_FORCE_KGSL && ! -v XWAYLAND_FORCE_KGSL_SURFACELESS ]]
    [[ ! -v VK_ICD_FILENAMES && ! -v VK_ADD_DRIVER_FILES ]]
    if [[ $1 == mesa || $1 == mesa-surfaceless ]]; then
        [[ $ANLAND_XCLIPSE_MESA_PREFIX == "$mesa" && $MESA_XCLIPSE_PREFIX == "$mesa" ]]
        [[ $VK_DRIVER_FILES == "$expected" ]]
        [[ $GALLIUM_DRIVER == radeonsi && $MESA_LOADER_DRIVER_OVERRIDE == radeonsi ]]
        [[ $LIBGL_DRIVERS_PATH == "$mesa/lib/dri" ]]
        [[ $LD_LIBRARY_PATH == "$mesa/lib:$native/lib" ]]
        [[ $__EGL_VENDOR_LIBRARY_FILENAMES == "$mesa/share/glvnd/egl_vendor.d/50_mesa.json" ]]
        [[ $__GLX_VENDOR_LIBRARY_NAME == mesa && $LIBGL_KOPPER_DISABLE == 1 ]]
        [[ $MESA_XCLIPSE_DRM_DEVICE == "$root/dev/dri/renderD$2" ]]
        [[ ! -v LIBGL_ALWAYS_SOFTWARE && ! -v LIBGL_ALWAYS_INDIRECT ]]
    else
        [[ -z $ANLAND_XCLIPSE_MESA_PREFIX && ! -v MESA_XCLIPSE_PREFIX ]]
        [[ $VK_DRIVER_FILES == "$expected" ]]
        [[ $GALLIUM_DRIVER == zink && $MESA_LOADER_DRIVER_OVERRIDE == zink ]]
        [[ ! -v LD_LIBRARY_PATH && ! -v LIBGL_DRIVERS_PATH ]]
        [[ ! -v __EGL_VENDOR_LIBRARY_FILENAMES && ! -v MESA_XCLIPSE_DRM_DEVICE ]]
        [[ ! -v LIBGL_KOPPER_DISABLE ]]
    fi
    if [[ $1 == surfaceless || $1 == mesa-surfaceless ]]; then
        [[ ! -v ANLAND_DRM_DEVICE && $ANLAND_NO_DRM_DEVICE == 1 && $EGL_PLATFORM == surfaceless ]]
    else
        [[ $ANLAND_DRM_DEVICE == "$root/dev/dri/renderD$2" && ! -v ANLAND_NO_DRM_DEVICE && ! -v EGL_PLATFORM ]]
    fi
)

for script in scripts/start*-anland.sh; do
    echo "Testing $script"
    # Stop before the entry point and redirect absolute device and ICD lookups.
    sed -E '/^(case \$\{1:-\} in|if \[\[ \$\{1:-\} == --container-session)/,$d' "$script" |
        sed -E "s|/(dev/dri\|dev/kgsl-3d0\|sys/class/drm\|usr/share/vulkan\|usr/lib/xclipse)|$root/\\1|g" > "$root/helper"
    (
        export PREFIX=$native TMPDIR=$root
        source "$root/helper"
        echo linker64 > "$root/comm"
        printf '%s\0' anland "$PREFIX/bin/anland" --daemon-only --socket "$root/socket" > "$root/cmdline"
        process_matches_anland_socket "$root" "$root/socket"
        if process_matches_anland_socket "$root" "$root/other"; then exit 1; fi
        printf '%s\0' other "$PREFIX/bin/other" --socket "$root/socket" > "$root/cmdline"
        if process_matches_anland_socket "$root" "$root/socket"; then exit 1; fi
    )
    probe no-node
    touch "$root/dev/dri/renderD"{128,129}
    probe prefix-only
    probe native 128
    probe surfaceless
    mkdir -p "$drm/renderD129/device" "$root/sgpu"
    ln -s "$root/sgpu" "$drm/renderD129/device/driver"
    probe native 129
    rm "$drm/renderD129/device/driver"
    echo DRIVER=sgpu > "$drm/renderD129/device/uevent"
    probe native 129
    probe mesa 129
    probe mesa-surfaceless 129
    rm "$mesa/share/glvnd/egl_vendor.d/50_mesa.json"
    probe mesa-incomplete 129
    touch "$mesa/share/glvnd/egl_vendor.d/50_mesa.json"
    touch "$root/dev/kgsl-3d0"
    probe kgsl
    rm "$root/dev/kgsl-3d0"
    touch "$container/$icd/radeon_xclipse_icd.aarch64.json"
    probe incomplete
    touch "$container/lib/xclipse/libvulkan_radeon.so"
    probe container 129
    probe mesa-container 129
    rm -rf "$root/dev/dri/renderD"* "$drm/renderD129" "$root/sgpu"
    rm -f "$container/$icd/radeon_xclipse_icd.aarch64.json" \
       "$container/lib/xclipse/libvulkan_radeon.so"
done
