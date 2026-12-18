#!/usr/bin/env bash
# Exercise the detection and environment functions without launching a desktop.
set -euo pipefail
cd "$(dirname "$0")/.."
root=$(mktemp -d)
trap 'rm -rf -- "$root"' EXIT
native="$root/data/data/com.termux/files/usr"
container="$root/usr"
icd=share/vulkan/icd.d
drm="$root/sys/class/drm"
mkdir -p "$root/dev/dri" "$drm" "$native/$icd" "$native/lib" "$container/$icd" "$container/lib/xclipse"
touch "$native/$icd/radeon_icd.json" "$native/lib/libvulkan_radeon.so"

probe() (
    export TERMUX_VERSION=0.118.3 PREFIX="$native" XDG_RUNTIME_DIR="$root/run"
    export VK_DRIVER_FILES=old VK_ICD_FILENAMES=old VK_ADD_DRIVER_FILES=old
    export TURNIP_KMD=kgsl FD_FORCE_KGSL=1 XWAYLAND_FORCE_KGSL_SURFACELESS=1
    export EGL_PLATFORM=x11 ANLAND_NO_DRM_DEVICE=1 ANLAND_DRM_DEVICE=old
    unset ANLAND_XCLIPSE_SURFACELESS
    case $1 in
        prefix-only) unset TERMUX_VERSION ;;
        surfaceless) export ANLAND_XCLIPSE_SURFACELESS=1 ;;
    esac
    source "$root/helper"
    set_common_environment
    [[ ! -v VK_ADD_DRIVER_FILES && ! -v VK_ICD_FILENAMES && ! -v VK_DRIVER_FILES ]]
    case $1 in
        kgsl)
            [[ $ANLAND_HAVE_KGSL == 1 && $ANLAND_HAVE_XCLIPSE == 0 ]]
            enable_kgsl
            [[ $TURNIP_KMD == kgsl && $GALLIUM_DRIVER == freedreno ]]
            exit ;;
        prefix-only|incomplete|no-node)
            [[ $ANLAND_HAVE_XCLIPSE == 0 ]]
            exit ;;
        container)
            [[ ! -v TERMUX_VERSION && ! -v PREFIX ]]
            expected="$container/$icd/radeon_xclipse_icd.aarch64.json" ;;
        *) expected="$native/$icd/radeon_icd.json" ;;
    esac
    [[ $ANLAND_HAVE_XCLIPSE == 1 ]]
    enable_xclipse
    [[ $VK_DRIVER_FILES == "$expected" && $GALLIUM_DRIVER == zink && $MESA_LOADER_DRIVER_OVERRIDE == zink ]]
    [[ ! -v TURNIP_KMD && ! -v FD_FORCE_KGSL && ! -v XWAYLAND_FORCE_KGSL_SURFACELESS ]]
    if [[ $1 == surfaceless ]]; then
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
    touch "$container/$icd/radeon_xclipse_icd.aarch64.json"
    probe incomplete
    touch "$container/lib/xclipse/libvulkan_radeon.so"
    probe container 129
    touch "$root/dev/kgsl-3d0"
    probe kgsl
    rm "$root/dev/kgsl-3d0" "$root/dev/dri/renderD"{128,129} "$drm/renderD129/device/uevent" \
       "$container/$icd/radeon_xclipse_icd.aarch64.json" "$container/lib/xclipse/libvulkan_radeon.so"
done
