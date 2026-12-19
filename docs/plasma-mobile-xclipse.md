# Plasma Mobile on Termux — Samsung Xclipse experiment

**Date:** 2026-12-18  
**Status:** Experimental; testing suspended after a kernel panic.  
**Scope:** Native ARM64/Bionic build, KDE Plasma Mobile, KWin and Anland on Android.

> **Warning:** This is an engineering record, not an installation or reproduction guide. The tested configuration caused a kernel panic on the Galaxy A55. Do not run the experimental graphics session on a production device. No safe runtime configuration has been validated.

## 1. Objective

Evaluate whether Plasma Mobile can be built and run directly in Termux on Samsung Xclipse hardware, without a PRoot, chroot or CPU emulation. Preserve hardware-accelerated graphics where possible and record compatibility issues for subsequent engineering work.

## 2. Observed environment

| Component | Observed version or value |
| --- | --- |
| Device | Samsung Galaxy A55; Exynos 1480 / Xclipse 530 |
| Android | Android 17, API 37 |
| Kernel | 6.1.162-android14-11 |
| Architecture | aarch64 |
| C library | Bionic (native Termux) |
| Qt Base | 6.12.1-1 |
| Qt Declarative / Wayland | 6.12.1 |
| KDE Frameworks | 6.33.0 |
| Plasma Workspace | 6.7.5-3 |
| Plasma Desktop / LibPlasma | 6.7.5 |
| KWin | 6.7.5+anland1 |
| Anland daemon | 5.13.4.1+xclipse2 |
| Plasma Nano | v6.7.5, built locally |
| Plasma Mobile | Termux-adapted fork, exact commit not recorded |
| Mesa package | 26.3.2 |
| RADV device reported by Qt | AMD Radeon Graphics (RADV TITAN), driver 26.2.99, Vulkan 1.4.358 |
| libdrm | 2.4.134-1 |
| QCoro | 0.13.0 |
| Layer Shell Qt | 6.8.0+really6.7.5-1 |
| DRM version reported by driver | 3.42.0 |

The Mesa package version and the Vulkan driver's self-reported version differ; the exact loaded library provenance was not established. The SELinux policy state during the entire graphics session was not logged. The user reported previously using permissive mode; this is a confounding factor, not an established cause.

## 3. Source projects

- [KDE Plasma Mobile](https://github.com/KDE/plasma-mobile) — official source, used as the upstream baseline.
- [Plasma Mobile Termux fork](https://github.com/enderbk0/plasma-mobile-termux) — adapted source used for the successful build.
- [KDE Plasma Nano](https://github.com/KDE/plasma-nano) — v6.7.5 built successfully.
- [Anland](https://github.com/lfdevs/anland-termux) — upstream Android display bridge.
- [Xclipse-oriented Anland fork](https://github.com/exfurr-bash/anland-termux) — relevant downstream integration project.
- [Termux packages](https://github.com/termux/termux-packages) — base Qt/KDE dependencies.

The exact commits of the Plasma Mobile fork and installed custom Anland/KWin builds were not captured. Record their immutable revisions before further development. The fork contains existing compatibility changes; the successful compilation should not be interpreted as an unmodified upstream port.

## 4. Architecture

```text
Plasma Mobile shell and Qt Quick applications
                 |
          Qt 6 / KF6 / Bionic
                 |
           KWin Wayland
                 |
            Anland backend
                 |
       Android display consumer
```

Mesa, libdrm and the Samsung SGPU kernel driver provide graphics services across these layers. The Anland backend and compositor may also directly use graphics-buffer sharing interfaces. The precise ownership of the import that failed was not determined.

## 5. Build observations

This section records compilation only, not runtime activation. No ready-to-run package is being released.

### Plasma Nano

The v6.7.5 source configured, compiled and installed successfully. Its shell package and private QML plugin were observed in the Termux prefix:

- `share/plasma/shells/org.kde.plasma.nano`
- `lib/qt6/qml/org/kde/plasma/private/nanoshell/`

The CMake configuration used Ninja, a Release build, the Termux prefix for install and dependency lookup, `CMAKE_SYSTEM_NAME=Linux`, `BUILD_TESTING=OFF`, and `KF_IGNORE_PLATFORM_CHECK=ON`. The Linux system-name setting is a build-system compatibility workaround; the runtime environment remained Bionic.

### Plasma Mobile

The upstream v6.7.5 configuration stopped because KF6 ModemManagerQt and NetworkManagerQt were absent. The adapted Termux fork treated these integrations as optional and continued.

The fork was successfully configured, built and installed using the same basic CMake setup, additionally passing `INSTALL_SYSTEMD_SERVICE=OFF`. Whether every supplied option was consumed by that revision was not independently verified.

### Build blockers resolved

| Failure | Resolution |
| --- | --- |
| Missing `libqgtk3.so` referenced by Qt6 CMake metadata | Install `qt6-qtbase-gtk-platformtheme` |
| Missing `libQCoro6Core.a` referenced by QCoro CMake metadata | Install `qcoro-static` |
| Missing `ModemManagerQt` and `NetworkManagerQt` | Use existing optional-dependency adaptations in the Termux fork |

Other build tools used included Git, Clang, CMake, Ninja, pkg-config, extra-cmake-modules, gettext, Vulkan headers and Plasma Wayland protocols. This is not an exhaustive dependency manifest.

## 6. Runtime observations

| Area | Result |
| --- | --- |
| KWin initialization | Successful after selecting OpenGL ES rather than desktop OpenGL |
| Anland display connection | Successful during initial tests |
| Graphics-buffer transfer | Four buffers imported and initial frame submission logged |
| Touch | Events received; later discarded when no target window was present |
| Plasma Mobile home screen | Appeared and applications ran during early testing |
| Recent applications | Initially failed; QML compatibility fix restored it |
| Session stability | Repeated shell crashes; subsequently a kernel panic |
| Hardware renderer | RADV TITAN detected; exact OpenGL renderer and sustained performance not verified |
| Bluetooth, battery, vibration | Incomplete; missing services or modules |
| PipeWire, desktop portals | Warnings and missing services during some tests |

The observations above describe past results, not a supported feature list. The configuration is not safe for continued testing on the device.

### Graphics backend separation

KWin and Qt Quick have distinct rendering paths. Selecting OpenGL ES for KWin resolved an initial EGL API binding failure. Qt Quick continued to select Vulkan because KDE's `QtQuickRendererSettings/SceneGraphBackend` was set to `vulkan`. Changing that preference to `opengl` made Qt Quick report OpenGL in a later isolated session, but its Wayland EGL surface creation failed (`EGL_BAD_CONFIG` followed by `EGL_BAD_SURFACE`). No stable accelerated client backend was established.

### Session lifecycle

A subsequent full session failed with a missing Wayland socket. A fresh, isolated runtime directory and a minimal KWin-launched shell produced a live socket and both processes. The screen remained largely blank with an oversized cursor. A later startup also failed because the Anland environment was not carried into the new terminal and KWin attempted the normal DRM backend. These failures were separate from the kernel panic.

## 7. Recent applications QML compatibility

The KWin effect `mobiletaskswitcher` was discoverable and reported as supported, but failed to load. The QML engine rejected the `setTaskOffsetValue` function in:

```text
share/kwin/effects/mobiletaskswitcher/contents/ui/TaskList.qml
```

The original function combined type annotations with default parameters. Removing type annotations alone did not immediately resolve the error. The final local edit used an untyped function signature and initialized omitted arguments inside the function body:

```qml
function setTaskOffsetValue(value, immediately, taskEasing) {
    if (immediately === undefined)
        immediately = false;
    if (taskEasing === undefined)
        taskEasing = ((taskSwitcherHelpers.notHomeScreenState || (value != 0)) && (baseTaskOffset != taskSwitcherHelpers.taskOffsetValue)) ? Easing.InOutQuart : Easing.OutQuart;
    if (baseTaskOffset == value && immediately) {
        baseTaskOffset = value + 1;
    }
    setOffsetDurationImmediately = immediately;
    taskOffsetEasing = taskEasing;
    baseTaskOffset = value;
}
```

A subsequent fresh session with the QML disk cache disabled successfully displayed the recent-applications view. The independent necessity of each change was not tested. This local edit was made to the installed QML file and was not committed to the fork. No C++ source patch was developed in this experiment.

## 8. Kernel stability incident

A Samsung reset report confirmed a fatal kernel exception in the graphics driver while KWin was active. The stack indicated a DRM PRIME graphics-buffer import path in the Samsung SGPU module. The device rebooted into a Samsung diagnostic/download screen, as reported by the tester.

The evidence establishes the immediate failing kernel subsystem and process context. It does **not** establish which buffer producer, allocation type, modifier, synchronization state, or userspace library caused the failure. It also does not establish whether SELinux permissive mode was necessary for the incident or whether the issue has security impact beyond system instability.

Detailed diagnostic data should be retained privately and shared with the responsible maintainers through an appropriate private reporting channel. No proof of concept, reproduction sequence, raw panic dump, or device-specific fault address is included in this public-facing record.

Testing was suspended. No kernel, Mesa or Anland fix was implemented or validated.

## 9. Future engineering direction (not implemented)

- Audit graphics-buffer ownership and compatibility checks across the compositor, Anland, Mesa and the kernel driver using static source review.
- Consider conservative graphics-buffer sharing alternatives that preserve local GPU rendering while reducing reliance on unsupported external-buffer import paths.
- Reject unsupported operations before entering the affected driver path; do not rely on handling an error after the driver has already failed.
- Confirm the actual loaded graphics libraries and exact source revisions before attributing the fault to a particular userspace component.
- Prefer a vendor driver correction and maintainer review before any device testing. A userspace compatibility policy is not a substitute for kernel correctness.
- Keep SELinux enforcing and avoid further experiments on the primary phone until the issue is understood and a safe configuration is validated.

## 10. Outstanding work

- [x] Build Plasma Nano natively.
- [x] Build and install adapted Plasma Mobile natively.
- [x] Demonstrate an initial interactive Plasma Mobile session.
- [x] Identify and locally correct the recent-applications QML loading error.
- [x] Recover evidence identifying the immediate kernel failure subsystem.
- [ ] Validate a reliable session lifecycle and rendering backend.
- [ ] Establish graphics driver and buffer provenance.
- [ ] Obtain a reviewed correction for the SGPU stability issue.
- [ ] Integrate Android power, network, Bluetooth and haptic services.
- [ ] Produce reproducible packages only after stability is established.

## Conclusion

Native Plasma Mobile on Termux with Samsung Xclipse hardware was demonstrated at the prototype level, including applications and the task switcher. The experiment was not a production-ready port. A kernel-level graphics failure makes further runtime testing inappropriate until the underlying issue is investigated and addressed.
