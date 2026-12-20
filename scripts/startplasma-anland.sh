#!/usr/bin/env bash

RED='\033[31m'
GREEN='\033[32m'
NC='\033[0m'

ANLAND_HAVE_DRM=0
ANLAND_PLASMA_DEBUG=${ANLAND_PLASMA_DEBUG:-1}

if [[ ! -v ANLAND_SKIP_IMPLICIT_SYNC_WAIT ]]; then
    ANLAND_SKIP_IMPLICIT_SYNC_WAIT=1
fi
export ANLAND_SKIP_IMPLICIT_SYNC_WAIT

ANLAND_HAVE_KGSL=0
ANLAND_HAVE_XCLIPSE=0
ANLAND_XCLIPSE_ICD=
ANLAND_XCLIPSE_RENDER_NODE=
ANLAND_XCLIPSE_MESA_PREFIX=

if [[ -r /dev/kgsl-3d0 ]]; then
    ANLAND_HAVE_KGSL=1
fi

# A container can inherit Termux variables. Keep session setup and ICD
# selection in the same runtime, including GNOME's D-Bus child processes.
if [[ -e /usr/share/vulkan/icd.d/radeon_xclipse_icd.aarch64.json || -e /usr/lib/xclipse/libvulkan_radeon.so ]]; then
    unset TERMUX_VERSION PREFIX MESA_XCLIPSE_PREFIX
fi

find_xclipse_mesa_icd() {
    local prefix=${1%/}
    local icd

    for icd in "$prefix"/share/vulkan/icd.d/*radeon*.json; do
        if [[ -r $icd ]]; then
            printf '%s\n' "$icd"
            return 0
        fi
    done
    return 1
}

find_xclipse_mesa_prefix() {
    local prefix=${MESA_XCLIPSE_PREFIX:-}

    # The native Mesa Xclipse installation selected by MESA_XCLIPSE_PREFIX
    # provides RadeonSI plus RADV and is only valid in Termux native.
    [[ -n ${TERMUX_VERSION:-} && -n ${PREFIX:-} && -n $prefix ]] || return 1
    prefix=${prefix%/}
    [[ -r $prefix/lib/libEGL_mesa.so || -r $prefix/lib/libEGL_mesa.so.0 ]] || return 1
    [[ -r $prefix/lib/dri/radeonsi_dri.so ]] || return 1
    [[ -r $prefix/lib/libvulkan_radeon.so ]] || return 1
    [[ -r $prefix/share/glvnd/egl_vendor.d/50_mesa.json ]] || return 1
    find_xclipse_mesa_icd "$prefix" >/dev/null || return 1
    printf '%s\n' "$prefix"
}

find_xclipse_icd() {
    local prefix=${PREFIX:-}
    local icd library

    if [[ -r /usr/share/vulkan/icd.d/radeon_xclipse_icd.aarch64.json ]] &&
        [[ -r /usr/lib/xclipse/libvulkan_radeon.so ]]; then
        printf '%s\n' /usr/share/vulkan/icd.d/radeon_xclipse_icd.aarch64.json
        return 0
    fi

    if [[ -n ${TERMUX_VERSION:-} && -n $prefix ]]; then
        prefix=${prefix%/}
        icd="$prefix/share/vulkan/icd.d/radeon_icd.json"
        library="$prefix/lib/libvulkan_radeon.so"
        if [[ -r $icd && -r $library ]]; then
            printf '%s\n' "$icd"
            return 0
        fi
    fi
    return 1
}

find_xclipse_render_node() {
    local node name driver_path
    local -a readable_nodes=()

    for node in /dev/dri/renderD*; do
        [[ -e $node && -r $node ]] || continue
        readable_nodes+=("$node")
        name=${node##*/}
        if [[ -r /sys/class/drm/$name/device/uevent ]] &&
            grep -q '^DRIVER=sgpu$' "/sys/class/drm/$name/device/uevent" 2>/dev/null; then
            printf '%s\n' "$node"
            return 0
        fi
        if [[ -L /sys/class/drm/$name/device/driver ]]; then
            driver_path=$(readlink -f -- "/sys/class/drm/$name/device/driver" 2>/dev/null || true)
            if [[ ${driver_path##*/} == sgpu ]]; then
                printf '%s\n' "$node"
                return 0
            fi
        fi
    done

    [[ ${#readable_nodes[@]} -gt 0 ]] || return 1
    for node in "${readable_nodes[@]}"; do
        if [[ $node == /dev/dri/renderD128 ]]; then
            printf '%s\n' "$node"
            return 0
        fi
    done
    printf '%s\n' "${readable_nodes[0]}"
}

if [[ $ANLAND_HAVE_KGSL -eq 0 ]]; then
    ANLAND_XCLIPSE_RENDER_NODE=$(find_xclipse_render_node) || ANLAND_XCLIPSE_RENDER_NODE=
    if [[ -n $ANLAND_XCLIPSE_RENDER_NODE ]]; then
        if [[ -n ${MESA_XCLIPSE_PREFIX:-} ]] &&
            ANLAND_XCLIPSE_MESA_PREFIX=$(find_xclipse_mesa_prefix); then
            ANLAND_XCLIPSE_ICD=$(find_xclipse_mesa_icd "$ANLAND_XCLIPSE_MESA_PREFIX") ||
                ANLAND_XCLIPSE_ICD=
        fi
        if [[ -z $ANLAND_XCLIPSE_ICD ]] && ANLAND_XCLIPSE_ICD=$(find_xclipse_icd); then
            ANLAND_XCLIPSE_MESA_PREFIX=
        fi
        if [[ -n $ANLAND_XCLIPSE_ICD ]]; then
            ANLAND_HAVE_XCLIPSE=1
        else
            ANLAND_XCLIPSE_RENDER_NODE=
            ANLAND_XCLIPSE_MESA_PREFIX=
        fi
    else
        ANLAND_XCLIPSE_ICD=
        ANLAND_XCLIPSE_MESA_PREFIX=
    fi
fi

if [[ $ANLAND_HAVE_XCLIPSE -eq 1 || -r /dev/dri/renderD128 ]]; then
    ANLAND_HAVE_DRM=1
fi

stop_plasma() {
    killall plasmashell > /dev/null 2>&1
    killall kwin_wayland > /dev/null 2>&1
    killall startplasma > /dev/null 2>&1
}

set_common_environment() {
    unset DISPLAY SSH_CONNECTION
    export QT_QPA_PLATFORM=wayland
    export XDG_CURRENT_DESKTOP=KDE
    export XDG_SESSION_DESKTOP=KDE
    export ANLAND=1

    # Do not let values inherited from the parent shell override detection.
    unset ANLAND_NO_DRM_DEVICE ANLAND_DRM_DEVICE EGL_PLATFORM
    unset ANLAND_PIPEWIRE_UNRESTRICTED ANLAND_SOFTWARE_SESSION
    unset MESA_LOADER_DRIVER_OVERRIDE TURNIP_KMD GALLIUM_DRIVER
    unset LD_LIBRARY_PATH
    unset LIBGL_DRIVERS_PATH LIBGL_ALWAYS_SOFTWARE LIBGL_ALWAYS_INDIRECT LIBGL_KOPPER_DISABLE
    unset __EGL_VENDOR_LIBRARY_FILENAMES __GLX_VENDOR_LIBRARY_NAME
    unset MESA_XCLIPSE_PREFIX MESA_XCLIPSE_DRM_DEVICE
    unset FD_FORCE_KGSL XWAYLAND_FORCE_KGSL_SURFACELESS
    unset VK_DRIVER_FILES VK_ICD_FILENAMES VK_ADD_DRIVER_FILES
}

enable_kgsl() {
    export MESA_LOADER_DRIVER_OVERRIDE=kgsl
    export TURNIP_KMD=kgsl
    export GALLIUM_DRIVER=freedreno
    export FD_FORCE_KGSL=1
    export XWAYLAND_FORCE_KGSL_SURFACELESS=1
}

enable_xclipse() {
    if [[ -n ${ANLAND_XCLIPSE_MESA_PREFIX:-} ]]; then
        local prefix=${ANLAND_XCLIPSE_MESA_PREFIX%/}
        local termux_prefix=${PREFIX%/}
        export MESA_XCLIPSE_PREFIX="$prefix"
        export MESA_LOADER_DRIVER_OVERRIDE=radeonsi
        export GALLIUM_DRIVER=radeonsi
        export LIBGL_DRIVERS_PATH="$prefix/lib/dri"
        export LD_LIBRARY_PATH="$prefix/lib${termux_prefix:+:$termux_prefix/lib}"
        export __EGL_VENDOR_LIBRARY_FILENAMES="$prefix/share/glvnd/egl_vendor.d/50_mesa.json"
        export __GLX_VENDOR_LIBRARY_NAME=mesa
        export MESA_XCLIPSE_DRM_DEVICE="$ANLAND_XCLIPSE_RENDER_NODE"
        export LIBGL_KOPPER_DISABLE=1
        unset LIBGL_ALWAYS_SOFTWARE LIBGL_ALWAYS_INDIRECT
    else
        export MESA_LOADER_DRIVER_OVERRIDE=zink
        export GALLIUM_DRIVER=zink
    fi
    export VK_DRIVER_FILES="$ANLAND_XCLIPSE_ICD"
    unset VK_ICD_FILENAMES VK_ADD_DRIVER_FILES TURNIP_KMD FD_FORCE_KGSL XWAYLAND_FORCE_KGSL_SURFACELESS

    # The normal path gives KWin the sgpu render device. Surfaceless EGL is
    # available as an explicit fallback for setups where KWin cannot use it.
    if [[ ${ANLAND_XCLIPSE_SURFACELESS:-0} == 1 ]]; then
        unset ANLAND_DRM_DEVICE
        export ANLAND_NO_DRM_DEVICE=1
        export EGL_PLATFORM=surfaceless
    else
        unset ANLAND_NO_DRM_DEVICE EGL_PLATFORM
        export ANLAND_DRM_DEVICE="$ANLAND_XCLIPSE_RENDER_NODE"
    fi
}

show_starting_message() {
    printf '%b\n' "${GREEN}Starting KDE Plasma. Please switch to the \"Anland Termux\" app.${NC}"
}

run_plasma_command() {
    if [[ $ANLAND_PLASMA_DEBUG -eq 1 ]]; then
        "$@"
    else
        "$@" > /dev/null 2>&1
    fi
}

wait_for_socket() {
    local socket_path=$1
    local attempts=50

    while [[ ! -S $socket_path && $attempts -gt 0 ]]; do
        sleep 0.1
        ((attempts--))
    done

    [[ -S $socket_path ]]
}

wait_for_anland_daemon() {
    local socket_path=$1 daemon_pid=$2 log_path=$3
    local attempt

    # An old socket can still exist until the new daemon claims the path.
    for ((attempt = 0; attempt < 50; ++attempt)); do
        kill -0 "$daemon_pid" 2> /dev/null || return 1
        if [[ -S $socket_path ]] && grep -Fq -- "daemon: listening on $socket_path" "$log_path"; then
            return 0
        fi
        sleep 0.1
    done
    return 1
}

process_matches_anland_socket() {
    local proc_dir=$1
    local socket_path=$2
    local process_comm entry process_tmpdir
    local -a process_args=()

    [[ -r $proc_dir/comm && -r $proc_dir/cmdline ]] || return 1
    read -r process_comm < "$proc_dir/comm" || return 1
    [[ $process_comm == anland || $process_comm == linker64 ]] || return 1

    while IFS= read -r -d '' entry; do
        process_args+=("$entry")
    done < "$proc_dir/cmdline"

    # Termux exec can leave linker64 in comm and insert the binary path
    # between argv[0] and the daemon arguments. Match only our own binary.
    if [[ $process_comm == linker64 ]]; then
        [[ -n ${PREFIX:-} && ${process_args[1]:-} == "${PREFIX%/}/bin/anland" ]] || return 1
        process_args=("${process_args[@]:1}")
    fi

    while [[ ${process_args[1]:-} == --daemon-only ]]; do
        process_args=("${process_args[0]}" "${process_args[@]:2}")
    done

    if [[ ${#process_args[@]} -eq 1 ]]; then
        # A daemon without arguments uses its own TMPDIR, which may differ from
        # this shell's environment. Do not guess when its environment is unreadable.
        [[ -r $proc_dir/environ ]] || return 1
        process_tmpdir=/data/data/com.termux/files/usr/tmp
        while IFS= read -r -d '' entry; do
            if [[ $entry == TMPDIR=* && -n ${entry#*=} ]]; then
                process_tmpdir=${entry#*=}
                break
            fi
        done < "$proc_dir/environ"
        [[ $socket_path == "$process_tmpdir/anland/display_daemon.sock" ]]
    elif [[ ${process_args[1]:-} == --socket ]]; then
        [[ ${process_args[2]:-} == "$socket_path" ]]
    else
        [[ ${process_args[1]:-} == "$socket_path" ]]
    fi
}

anland_daemon_uses_socket() {
    local socket_path=$1
    local proc_dir

    for proc_dir in /proc/[0-9]*; do
        process_matches_anland_socket "$proc_dir" "$socket_path" && return 0
    done

    return 1
}

stop_anland_daemon() {
    local socket_path=$1
    local proc_dir
    local attempts=50

    for proc_dir in /proc/[0-9]*; do
        if process_matches_anland_socket "$proc_dir" "$socket_path"; then
            kill "${proc_dir##*/}" > /dev/null 2>&1 || true
        fi
    done

    while anland_daemon_uses_socket "$socket_path" && [[ $attempts -gt 0 ]]; do
        sleep 0.1
        attempts=$((attempts - 1))
    done

    if anland_daemon_uses_socket "$socket_path"; then
        printf '%b\n' "${RED}The existing Anland daemon did not stop: $socket_path${NC}" >&2
        return 1
    fi
}

prepare_anland_daemon() {
    local socket_path=$1
    local anland_pid anland_log="${socket_path%/*}/anland.log"

    if ! command -v anland > /dev/null 2>&1; then
        printf '%b\n' "${RED}The anland command is missing. Install the Anland Termux package first.${NC}" >&2
        return 1
    fi
    mkdir -p "${socket_path%/*}" || return 1

    if [[ -S $socket_path ]] && anland_daemon_uses_socket "$socket_path"; then
        printf '%b\n' "${GREEN}Reusing the existing Anland daemon at $socket_path.${NC}"
        return 0
    fi

    stop_anland_daemon "$socket_path" || return 1
    : > "$anland_log" || return 1
    anland --socket "$socket_path" >> "$anland_log" 2>&1 &
    anland_pid=$!
    if ! wait_for_anland_daemon "$socket_path" "$anland_pid" "$anland_log"; then
        printf '%b\n' "${RED}The Anland daemon failed to listen on $socket_path. See $anland_log.${NC}" >&2
        return 1
    fi
}

process_matches_pipewire_runtime() {
    local proc_dir=$1
    local process_name=$2
    local process_comm entry
    local process_pipewire_runtime process_xdg_runtime

    [[ -r $proc_dir/comm && -r $proc_dir/environ ]] || return 1
    read -r process_comm < "$proc_dir/comm"
    [[ $process_comm == "$process_name" ]] || return 1

    while IFS= read -r -d '' entry; do
        case $entry in
            PIPEWIRE_RUNTIME_DIR=*) process_pipewire_runtime=${entry#*=} ;;
            XDG_RUNTIME_DIR=*) process_xdg_runtime=${entry#*=} ;;
        esac
    done < "$proc_dir/environ"

    [[ ${process_pipewire_runtime:-$process_xdg_runtime} == "$XDG_RUNTIME_DIR" ]]
}

process_uses_pipewire_runtime() {
    local process_name=$1
    local proc_dir

    for proc_dir in /proc/[0-9]*; do
        process_matches_pipewire_runtime "$proc_dir" "$process_name" && return 0
    done

    return 1
}

stop_audio_services() {
    local process_name proc_dir
    local attempts=20

    for process_name in pipewire-pulse wireplumber pipewire; do
        for proc_dir in /proc/[0-9]*; do
            if process_matches_pipewire_runtime "$proc_dir" "$process_name"; then
                kill "${proc_dir##*/}" > /dev/null 2>&1
            fi
        done
    done

    while [[ $attempts -gt 0 ]]; do
        if ! process_uses_pipewire_runtime pipewire-pulse &&
            ! process_uses_pipewire_runtime wireplumber &&
            ! process_uses_pipewire_runtime pipewire; then
            break
        fi
        sleep 0.1
        ((attempts--))
    done

    rm -f \
        "$XDG_RUNTIME_DIR/pipewire-0" \
        "$XDG_RUNTIME_DIR/pipewire-0.lock" \
        "$XDG_RUNTIME_DIR/anland-pulse/native"
}

start_audio_services() {
    local audio_log_dir=${ANLAND_SOCKET%/*}
    local pipewire_config_home="$XDG_RUNTIME_DIR/anland-pipewire-config"
    local command_name
    local -a pipewire_server_env=(env)
    local -a pipewire_client_env=(env)
    local -a wireplumber_env=(env)

    if [[ ${ANLAND_AUDIO_DEBUG:-0} -eq 1 ]]; then
        pipewire_server_env+=("PIPEWIRE_DEBUG=I,mod.protocol-native:T,conn.*:T")
        pipewire_client_env+=("PIPEWIRE_DEBUG=I,mod.protocol-pulse:T,conn.*:T")
        wireplumber_env+=("WIREPLUMBER_DEBUG=4")
    fi

    for command_name in pipewire wireplumber pipewire-pulse; do
        if ! command -v "$command_name" > /dev/null 2>&1; then
            printf '%b\n' "${RED}Audio disabled: missing ${command_name}. Install pipewire (Termux) or pipewire-audio (Debian/Ubuntu).${NC}" >&2
            return 0
        fi
    done

    export PIPEWIRE_RUNTIME_DIR="$XDG_RUNTIME_DIR"
    export PULSE_RUNTIME_PATH="$XDG_RUNTIME_DIR/anland-pulse"
    export PULSE_SERVER="unix:$PULSE_RUNTIME_PATH/native"
    mkdir -p "$audio_log_dir" "$PULSE_RUNTIME_PATH"

    if [[ ! -S $XDG_RUNTIME_DIR/pipewire-0 ]]; then
        if [[ ${ANLAND_PIPEWIRE_UNRESTRICTED:-0} -eq 1 ]]; then
            mkdir -p \
                "$pipewire_config_home/pipewire/pipewire.conf.d" \
                "$pipewire_config_home/wireplumber/wireplumber.conf.d"
            printf '%s\n' \
                'module.access.args = {' \
                '    access.socket = {' \
                '        pipewire-0 = "unrestricted"' \
                '        pipewire-0-manager = "unrestricted"' \
                '    }' \
                '}' \
                > "$pipewire_config_home/pipewire/pipewire.conf.d/99-anland-access.conf"
            printf '%s\n' \
                'access.rules = [' \
                '    {' \
                '        matches = [ { access = "flatpak" } ]' \
                '        actions = {' \
                '            update-props = {' \
                '                access = "unrestricted"' \
                '                default_permissions = "all"' \
                '            }' \
                '        }' \
                '    }' \
                ']' \
                > "$pipewire_config_home/wireplumber/wireplumber.conf.d/99-anland-access.conf"
            pipewire_server_env+=("XDG_CONFIG_HOME=$pipewire_config_home")
            wireplumber_env+=("XDG_CONFIG_HOME=$pipewire_config_home")
            "${pipewire_server_env[@]}" pipewire > "$audio_log_dir/pipewire.log" 2>&1 &
        else
            "${pipewire_server_env[@]}" pipewire > "$audio_log_dir/pipewire.log" 2>&1 &
        fi
        if ! wait_for_socket "$XDG_RUNTIME_DIR/pipewire-0"; then
            printf '%b\n' "${RED}Audio disabled: PipeWire failed to start. See $audio_log_dir/pipewire.log.${NC}" >&2
            return 0
        fi
    fi

    if ! process_uses_pipewire_runtime wireplumber; then
        "${wireplumber_env[@]}" wireplumber > "$audio_log_dir/wireplumber.log" 2>&1 &
    fi

    if [[ ! -S $PULSE_RUNTIME_PATH/native ]]; then
        "${pipewire_client_env[@]}" pipewire-pulse > "$audio_log_dir/pipewire-pulse.log" 2>&1 &
        if ! wait_for_socket "$PULSE_RUNTIME_PATH/native"; then
            printf '%b\n' "${RED}PulseAudio compatibility failed to start. See $audio_log_dir/pipewire-pulse.log.${NC}" >&2
        fi
    fi
}

start_termux_native() {
    if [[ $ANLAND_HAVE_KGSL -eq 0 && $ANLAND_HAVE_XCLIPSE -eq 0 ]]; then
        printf '%b\n' "${RED}No supported GPU driver was detected. Install the Freedreno (KGSL) driver on Snapdragon devices or the RADV Xclipse driver on Samsung Exynos devices (with a readable /dev/dri/renderD* node), or run Anland in a PRoot/Chroot/LXC container.${NC}" >&2
        return 1
    fi

    if [[ -z ${TMPDIR:-} ]]; then
        printf '%b\n' "${RED}TMPDIR is not set in the Termux environment.${NC}" >&2
        return 1
    fi

    mkdir -p "$TMPDIR/run"
    chown -R "$(id -un):$(id -gn)" "$TMPDIR/run"
    chmod -R 700 "$TMPDIR/run"
    mkdir -p "$TMPDIR/.X11-unix"
    chmod 1777 "$TMPDIR/.X11-unix"

    export ANLAND_SOCKET=${ANLAND_SOCKET:-$TMPDIR/anland/display_daemon.sock}
    prepare_anland_daemon "$ANLAND_SOCKET" || return 1
    stop_plasma

    set_common_environment
    export XDG_RUNTIME_DIR="$TMPDIR/run"
    if [[ $ANLAND_HAVE_KGSL -eq 1 ]]; then
        export ANLAND_NO_DRM_DEVICE=1
        export EGL_PLATFORM=surfaceless
        enable_kgsl
    else
        enable_xclipse
    fi
    start_audio_services

    rm -f "$XDG_RUNTIME_DIR"/wayland-* > /dev/null 2>&1
    show_starting_message
    run_plasma_command dbus-run-session startplasma-wayland
}

run_container_session() {
    trap stop_audio_services EXIT
    start_audio_services

    if [[ ${ANLAND_SOFTWARE_SESSION:-0} -eq 1 ]]; then
        kwin_wayland plasmashell > /dev/null 2>&1 &
        local desktop_pid=$!
        sleep 3
        konsole > /dev/null 2>&1
        wait "$desktop_pid"
    else
        startplasma-wayland
    fi
}

start_container() {
    sudo chmod -R 777 /tmp/anland
    stop_plasma
    set_common_environment
    export ANLAND_SOCKET=/tmp/anland/display_daemon.sock
    export ANLAND_PIPEWIRE_UNRESTRICTED=1

    if [[ $ANLAND_HAVE_KGSL -eq 1 ]]; then
        if [[ $ANLAND_HAVE_DRM -eq 1 ]]; then
            export ANLAND_DRM_DEVICE=/dev/dri/renderD128
        else
            export ANLAND_NO_DRM_DEVICE=1
            export EGL_PLATFORM=surfaceless
        fi
        enable_kgsl
    elif [[ $ANLAND_HAVE_XCLIPSE -eq 1 ]]; then
        enable_xclipse
    elif [[ $ANLAND_HAVE_DRM -eq 1 ]]; then
        export ANLAND_DRM_DEVICE=/dev/dri/renderD128
    else
        export ANLAND_NO_DRM_DEVICE=1
        export EGL_PLATFORM=surfaceless
    fi

    export XDG_RUNTIME_DIR="/run/user/$(id -u)"
    sudo mkdir -p "$XDG_RUNTIME_DIR"
    sudo chown "$(id -un):$(id -gn)" "$XDG_RUNTIME_DIR"
    chmod 700 "$XDG_RUNTIME_DIR"
    stop_audio_services
    rm -f "$XDG_RUNTIME_DIR"/wayland-* > /dev/null 2>&1
    sudo mkdir -p /tmp/.X11-unix
    sudo chmod 1777 /tmp/.X11-unix

    show_starting_message
    if [[ $ANLAND_HAVE_DRM -eq 0 && $ANLAND_HAVE_KGSL -eq 0 && $ANLAND_HAVE_XCLIPSE -eq 0 ]]; then
        export ANLAND_SOFTWARE_SESSION=1
    else
        unset ANLAND_SOFTWARE_SESSION
    fi
    run_plasma_command dbus-run-session -- "$BASH" "${BASH_SOURCE[0]}" --container-session
}

if [[ ${1:-} == --container-session ]]; then
    run_container_session
elif [[ -n ${TERMUX_VERSION:-} ]]; then
    start_termux_native
else
    start_container
fi
