# Consistency check

Date: 2026-12-16 22:30, on branch `development`, commit `1dcf8b2`.

Scope: the npm package names, the xCDL component ids, the CMake target
names derived from them, and the repository names, in all the submodules
of the suite. Nothing else was checked.

Earlier report: `CONSISTENCY-CHECK-2.md`; its one open problem (#1, the
release versions) is outside this scope, and is not carried over.

Summary: 9 problems: 2 functional, 2 documentation, 5 names. None of
them is known to break a build at present.

## Overview

| Folder                         | npm package                                  | xCDL component id                                    |
| ------------------------------ | -------------------------------------------- | ---------------------------------------------------- |
| `rtos`                         | `@micro-os-plus/micro-os-plus-iii`           | `micro-os-plus.iii`                                  |
| `.../cortexm`                  | `.../micro-os-plus-iii-cortexm`              | `...iii.architecture-cortexm`                        |
| `.../synthetic-posix`          | `.../micro-os-plus-iii-posix-arch`           | `...iii.architecture-synthetic-posix`                |
| `.../qemu-cortexm`             | `.../micro-os-plus-iii-devices-qemu-cortexm` | `...iii.device.qemu-cortexm`                         |
| `.../raspberrypi`              | `.../micro-os-plus-iii-devices-raspberrypi`  | `...iii.device.raspberrypi-rp2040`, `...-rp2350-arm` |
| `.../stm32*-cubemx`            | `.../device-stm32*-cubemx`                   | none (hand-written CMake)                            |
| `libraries/micro-test-plus`    | `.../micro-test-plus`                        | `micro-os-plus.micro-test-plus`                      |
| `.../arm-cmsis-core`           | `@xpack-3rd-party/arm-cmsis-core`            | `...arm-cmsis-core.cortex-m`, `.cortex-a`            |
| `.../arm-cmsis-rtos-validator` | `@xpack-3rd-party/arm-cmsis-rtos-validator`  | `xpack-3rd-party.arm-cmsis-rtos-validator`           |
| `.../chan-fatfs`               | `@xpack-3rd-party/chan-fatfs`                | `xpack-3rd-party.chan-fatfs`                         |
| `.../libucontext`              | `@xpack-3rd-party/libucontext`               | `...libucontext.x86`, `.arm64`                       |
| `.../pico-sdk`                 | `@xpack-3rd-party/raspberrypi-pico-sdk`      | none                                                 |
| `.../segger-rtt`               | `@xpack-segger/rtt`                          | `xpack-segger.rtt`                                   |
| `.../segger-system-view`       | `@xpack-segger/system-view`                  | `xpack-segger.system-view`                           |

## Note on generated files

Item #2 is in the generated `CMakeLists.txt` files; fix it in
`CMakeLists-rawliquid.txt` of `helpers/top`.

## 1. Functional consistency

- **#1 — Dependencies name components that do not exist.** (fixed) The devices
  `qemu-cortexm` and `raspberrypi` depend on
  `micro-os-plus.iii.architecture.cortexm`, but the component is
  `micro-os-plus.iii.architecture-cortexm`. `qemu-cortexm` also depends
  on `xpack-3rd-party.arm-cmsis-core-cortex-m`, whose component is
  `xpack-3rd-party.arm-cmsis-core.cortex-m`. CMake works only because
  the generator turns both dots and dashes into dashes; any tool that
  resolves the ids would fail to find them. Use the component ids;
  nothing validates them, so the export script could warn about a
  dependency that no known component provides.
  Fixed on 2026-12-16, committed on 2026-12-17: the components are now
  `micro-os-plus.iii.architecture.cortexm`,
  `xpack-3rd-party.arm-cmsis-core-cortexm`, and `-cortexa`; the POSIX
  port is renamed likewise, to
  `micro-os-plus.iii.architecture.synthetic.posix`. The export script
  still does not validate the dependencies.
- **#2 — The CMake version message doubles the scope.** (fixed) The template
  joins the npm scope and the package name, which gives, for example,
  `micro-os-plus-micro-os-plus-iii-posix-arch requires CMake 3.20`
  (`targets/architectures/synthetic-posix/CMakeLists.txt`, line 47).
  All the `micro-os-plus` packages are affected. Use the package name,
  or `@scope/name`.
  Fixed on 2026-12-16 in the template; the projects were regenerated and
  committed the same day.

## 2. Documentation

### `.claude/project.md`

- **#3 — The table of the submodules names targets that do not exist.** (fixed)
  It gives `micro-os-plus::iii-posix-arch` for the synthetic POSIX port,
  which now defines `micro-os-plus::iii-architecture-synthetic-posix`;
  `xpack-3rd-party::arm-cmsis-core`, where only the `-cortex-m` and
  `-cortex-a` targets exist; and only `libucontext-x86`, omitting
  `libucontext-arm64`.
  Fixed on 2026-12-16, committed on 2026-12-17.

### `targets/architectures/{aarch32,aarch64,riscv}/package.json`

- **#4 — The placeholders point to the wrong repositories.** (fixed) The
  `repository`, `homepage`, and `bugs` addresses use
  `micro-os-plus-iii-<arch>`, but the remotes are
  `micro-os-plus-iii-architecture-<arch>-xpack`.
  Fixed on 2026-12-16, committed on 2026-12-17: the addresses are corrected,
  and the packages are renamed to `micro-os-plus-iii-architecture-<arch>`.

## 3. Names

- **#5 — The architecture packages do not say "architecture".** (fixed) The
  packages `micro-os-plus-iii-cortexm` and `-posix-arch` correspond to
  the repositories `...-architecture-cortexm-xpack` and
  `...-architecture-synthetic-posix-xpack`, and to the components
  `architecture-cortexm` and `architecture-synthetic-posix`. The two
  packages also differ from each other: one has no qualifier, the other
  has the suffix `-arch`, and `posix` replaces `synthetic-posix`.
  Renaming a published package is a breaking change; decide whether it
  belongs in version 2.0.0.
  Fixed on 2026-12-16, committed on 2026-12-17: both packages are renamed to
  `micro-os-plus-iii-architecture-*`.
- **#6 — Devices and architectures are structured differently.** (closed) The
  ids are `iii.device.<name>` (a dot) but `iii.architecture-<name>` (a
  dash), while the interface implemented by the ports is
  `iii.architecture`. The packages of the devices use the plural,
  `devices-<name>`, and the ids the singular. Item #1 follows from this.
  Partly fixed on 2026-12-16 with item #1: devices and architectures
  both use a dot in their ids. The plural package names are deliberate,
  since each of these packages defines several devices.
- **#7 — The STM32 packages follow another scheme.** (fixed) They are
  `device-stm32*-cubemx` (singular, without `micro-os-plus-iii-`), and
  their targets, `micro-os-plus::stm32cubemx-*`, do not include the
  device, so two of them cannot be used in one build. This may be
  deliberate, since a build has one platform.
  Fixed on 2026-12-16, committed on 2026-12-17: the targets are now
  `micro-os-plus::device-stm32*-cubemx-*`, with the device name.
- **#8 — The old POSIX name remains in the project configuration.** (fixed)
  `targets/architectures/synthetic-posix/maintenance/config/
top-templates.json` has `permalinkName`
  `micro-os-plus-iii-posix-arch`. It matches the npm package, so it may
  be deliberate; it is to be decided together with item #5.
  Fixed on 2026-12-16, committed on 2026-12-17, with item #5.
- **#9 — The libucontext Meson names differ from its component ids.** (closed)
  The hand-written `external/libucontext/libucontext/meson.build`
  declares `libucontext_dep` and `libucontext_posix_dep`, while the
  components are `...libucontext.x86` and `.arm64`, so a Meson build
  cannot use the names that the other packages lead it to expect. It
  appears to be the upstream file; confirm whether it is to remain so.
  Closed on 2026-12-16 as deliberate: this `meson.build` is not
  generated by us.

## 4. Verified as consistent

- Every generated CMake alias matches its xCDL component id.
- The npm names in the table of `.claude/project.md` match the
  `package.json` files.
- Except for the placeholders (item #4), the `repository` address of
  each package matches its remote.
- The RTOS, µTest++, and the third-party packages have npm names that
  agree with their component ids.

## 5. Proposed next steps

- Correct the dependency ids and validate them (#1).
- Fix the template message (#2), the table (#3), and the placeholders
  (#4).
- Decide the naming scheme before releasing 2.0.0 (#5 to #8).
