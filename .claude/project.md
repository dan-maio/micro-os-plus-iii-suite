# Project Rules — µOS++ IIIe Suite

This file is owned by the project; it was created from the template
`npm-packages-helper/templates/first-time/.claude/project-liquid.md`
and is never regenerated.

`CLAUDE.md` imports this file. Put here only the rules for this
project; the rules common to all projects are generated into
`CLAUDE.md` and are changed in the `npm-packages-helper` templates.
Where a rule here contradicts `CLAUDE.md`, the rule here applies.

## Project overview

The **µOS++ IIIe Suite** (`@micro-os-plus/iii-suite`) is a
**superproject**: it contains no library code of its own. It groups, as
Git submodules, the repositories that together form the third edition of
µOS++, so that they can be inspected, searched, and tested together. Each
submodule is a separate project, with its own repository, its own
`CLAUDE.md` and `.claude/` files, its own issues, and its own releases.

All submodules track the `xpack-development` branch, except those in
`helpers/`, which track `master` (see `.gitmodules`).

The suite is not distributed as a package, and applications do not
depend on it; they install only the packages they need with `xpm`: the
RTOS package and **exactly one** architecture package.

Note: the IVe edition (split into separate libraries) is a different
project; this suite is IIIe only.

## Submodules

| Folder                                  | Repository                                             | npm package                                                     | CMake target                                                                                                                                             | Status                                                                                                                                                                                                                                                                                               |
| --------------------------------------- | ------------------------------------------------------ | --------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `rtos`                                  | `micro-os-plus-iii-rtos-xpack`                         | `@micro-os-plus/micro-os-plus-iii-rtos`                         | `micro-os-plus::iii-rtos`                                                                                                                                | the portable RTOS; functional                                                                                                                                                                                                                                                                        |
| `targets/architectures/cortexm`         | `micro-os-plus-iii-architecture-cortexm-xpack`         | `@micro-os-plus/micro-os-plus-iii-architecture-cortexm`         | `micro-os-plus::iii-architecture-cortexm`                                                                                                                | Arm Cortex-M port; functional                                                                                                                                                                                                                                                                        |
| `targets/architectures/synthetic-posix` | `micro-os-plus-iii-architecture-synthetic-posix-xpack` | `@micro-os-plus/micro-os-plus-iii-architecture-synthetic-posix` | `micro-os-plus::iii-architecture-synthetic-posix`                                                                                                        | synthetic POSIX port (macOS and GNU/Linux); functional                                                                                                                                                                                                                                               |
| `targets/architectures/aarch32`         | `micro-os-plus-iii-architecture-aarch32-xpack`         | `@micro-os-plus/micro-os-plus-iii-architecture-aarch32`         | -                                                                                                                                                        | placeholder, not implemented                                                                                                                                                                                                                                                                         |
| `targets/architectures/aarch64`         | `micro-os-plus-iii-architecture-aarch64-xpack`         | `@micro-os-plus/micro-os-plus-iii-architecture-aarch64`         | -                                                                                                                                                        | placeholder, not implemented                                                                                                                                                                                                                                                                         |
| `targets/architectures/riscv`           | `micro-os-plus-iii-architecture-riscv-xpack`           | `@micro-os-plus/micro-os-plus-iii-architecture-riscv`           | -                                                                                                                                                        | placeholder, not implemented                                                                                                                                                                                                                                                                         |
| `targets/devices/qemu-cortexm`          | `micro-os-plus-iii-devices-qemu-cortexm-xpack`         | `@micro-os-plus/micro-os-plus-iii-devices-qemu-cortexm`         | `micro-os-plus::iii-device-qemu-cortexm`                                                                                                                 | the Cortex-M devices emulated by QEMU (startup code, linker scripts); used by the QEMU platforms of `tests` and of `rtos/tests`                                                                                                                                                                      |
| `targets/devices/stm32f411ret6-cubemx`  | `device-stm32f411ret6-cubemx-xpack`                    | `@micro-os-plus/device-stm32f411ret6-cubemx`                    | `micro-os-plus::device-stm32f411ret6-cubemx-*` (`cmsis`, `application`, `drivers`, `startup`)                                                            | the STM32F411RET6 device (STM32CubeMX code and SVD file); used by the µTest++ tests, by the `nucleo-f411re-cubemx*` platforms of `tests`, and by the CMSIS headers of `nucleo-f411re`                                                                                                           |
| `targets/devices/stm32f767zit6-cubemx`  | `device-stm32f767zit6-cubemx-xpack`                    | `@micro-os-plus/device-stm32f767zit6-cubemx`                    | `micro-os-plus::device-stm32f767zit6-cubemx-*` (`cmsis`, `application`, `drivers`, `startup`)                                                            | the STM32F767ZIT6 device (STM32CubeMX code and SVD file); used by the µTest++ tests, by the `nucleo-f767zi-cubemx*` platforms of `tests`, and by the CMSIS headers of `nucleo-f767zi`                                                                                                           |
| `targets/devices/stm32h533ret6-cubemx`  | `device-stm32h533ret6-cubemx-xpack`                    | `@micro-os-plus/device-stm32h533ret6-cubemx`                    | `micro-os-plus::device-stm32h533ret6-cubemx-*` (`cmsis`, `application`, `drivers`, `startup`)                                                            | the STM32H533RET6 device (STM32CubeMX code and SVD file); used by the µTest++ tests, by the `nucleo-h533re-cubemx*` platforms of `tests`, and by the CMSIS headers of `nucleo-h533re`                                                                                                           |
| `targets/devices/stm32h745zit6-cubemx`  | `device-stm32h745zit6-cubemx-xpack`                    | `@micro-os-plus/device-stm32h745zit6-cubemx`                    | `micro-os-plus::device-stm32h745zit6-cubemx-cm7-*` and `micro-os-plus::device-stm32h745zit6-cubemx-cm4-*` (`cmsis`, `application`, `drivers`, `startup`) | the dual-core STM32H745ZIT6 device (STM32CubeMX code and SVD file); used by the µTest++ tests, by the `nucleo-h745zi-cm7-cubemx*` and `nucleo-h745zi-cm4-cubemx*` platforms of `tests`, and by the CMSIS headers of `nucleo-h745zi-cm7` and `nucleo-h745zi-cm4`                                 |
| `targets/devices/raspberrypi`           | `micro-os-plus-iii-devices-raspberrypi-xpack`          | `@micro-os-plus/micro-os-plus-iii-devices-raspberrypi`          | `micro-os-plus::iii-device-raspberrypi-rp2040` and `micro-os-plus::iii-device-raspberrypi-rp2350-arm`                                                    | the Raspberry Pi devices; the RP2040 and the Arm cores of the RP2350 are ported (used by the `raspberry-pi-pico` and `raspberry-pi-pico-2-arm` platforms of `tests` (the latter also of `rtos/tests`), not by the `-sdk` ones); the RISC-V sources of the RP2350 are updated to µOS++ IIIe, but are not built                     |
| `tests/sources`                         | `micro-os-plus-iii-tests-sources-xpack`                | `@micro-os-plus/micro-os-plus-iii-tests-sources`                | -                                                                                                                                                        | the test sources of the RTOS and of the ports                                                                                                                                                                                                                                                        |
| `libraries/micro-test-plus`             | `micro-test-plus-xpack`                                | `@micro-os-plus/micro-test-plus`                                | `micro-os-plus::micro-test-plus`                                                                                                                         | the µTest++ testing framework, shared with µOS++ IVe; used by the four `unit-*-api` and `unit-posix-*` tests of the suite                                                                                                                                                                            |
| `external/arm/arm-cmsis-core`           | `arm-cmsis-core-xpack`                                 | `@xpack-3rd-party/arm-cmsis-core`                               | `xpack-3rd-party::arm-cmsis-core-cortexm` and `xpack-3rd-party::arm-cmsis-core-cortexa`                                                                  | third party; Arm CMSIS core headers                                                                                                                                                                                                                                                                  |
| `external/arm/arm-cmsis-rtos-validator` | `arm-cmsis-rtos-validator-xpack`                       | `@xpack-3rd-party/arm-cmsis-rtos-validator`                     | `xpack-3rd-party::arm-cmsis-rtos-validator`                                                                                                              | third party; used by the tests                                                                                                                                                                                                                                                                       |
| `external/chan/chan-fatfs`              | `chan-fatfs-xpack`                                     | `@xpack-3rd-party/chan-fatfs`                                   | `xpack-3rd-party::chan-fatfs`                                                                                                                            | third party; used by the tests                                                                                                                                                                                                                                                                       |
| `external/libucontext/libucontext`      | `libucontext-xpack`                                    | `@xpack-3rd-party/libucontext`                                  | `xpack-3rd-party::libucontext-x86` and `xpack-3rd-party::libucontext-arm64`                                                                              | third party; used by the POSIX port                                                                                                                                                                                                                                                                  |
| `external/raspberrypi/pico-sdk`         | `raspberrypi-pico-sdk-xpack`                           | `@xpack-3rd-party/raspberrypi-pico-sdk`                         | -                                                                                                                                                        | third party; the Raspberry Pi Pico SDK; `targets/devices/raspberrypi` uses only its header files (the CMSIS stub and the register definitions); the `raspberry-pi-pico-sdk` and `raspberry-pi-pico-2-arm-sdk` platforms of `tests` also use its libraries (startup, linker script, and drivers) |
| `external/segger/segger-rtt`            | `segger-rtt-xpack`                                     | `@xpack-segger/rtt`                                             | `xpack-segger::rtt`                                                                                                                                      | third party; used by the tests                                                                                                                                                                                                                                                                       |
| `external/segger/segger-system-view`    | `segger-system-view-xpack`                             | `@xpack-segger/system-view`                                     | `xpack-segger::system-view`                                                                                                                              | third party; used by the tests                                                                                                                                                                                                                                                                       |
| `helpers/top`                           | `npm-packages-helper`                                  | `@xpack/npm-packages-helper`                                    | -                                                                                                                                                        | maintenance helper; the common files of the projects                                                                                                                                                                                                                                                 |
| `helpers/tests`                         | `build-helper-xpack`                                   | `@micro-os-plus/build-helper`                                   | -                                                                                                                                                        | maintenance helper; the files of the test projects                                                                                                                                                                                                                                                   |
| `helpers/website`                       | `docusaurus-template-liquid`                           | `@xpack/docusaurus-template-liquid`                             | -                                                                                                                                                        | maintenance helper; the files of the websites                                                                                                                                                                                                                                                        |

The first fourteen rows are the µOS++ components, which are released by
µOS++; the `external` rows are separate xPacks of third-party
projects, which are not part of µOS++ and have their own maintenance.
Their "used by" entries are indicative, check the dependencies of the
RTOS and of the ports for the exact usage.
The last three rows are the maintenance helpers, which are used to
generate common files, and are not part of the µOS++ runtime either.

The `targets/devices` folder holds six submodules, and the
`targets/platforms` folder is not yet populated, and is not a submodule
(see "Layout of `targets/`").

The folder names of the submodules differ from the names of the
repositories, which have the `micro-os-plus-iii-` prefix and the `-xpack`
suffix (for example `micro-os-plus-iii-architecture-cortexm-xpack`);
the STM32 device repositories (`device-stm32*-cubemx-xpack`), the
helper `build-helper-xpack`, and the µTest++ repository
(`micro-test-plus-xpack`) are not renamed. The npm package names in the
table are those declared by the `package.json` files of the submodules,
and differ from the repository names. In this suite the paths are used.

## Repository layout

- `rtos/` - the portable RTOS (a submodule); its own rules are in
  `rtos/.claude/project.md` and `rtos/CLAUDE.md`
- `targets/architectures/*` - the architecture ports (submodules)
- `targets/devices/*` - the device definitions (submodules)
- `tests/` - the tests of the suite, an xpm project (see "Build and
  test"); it is part of the suite, except `tests/sources`
- `tests/sources` - the test sources (a submodule)
- `helpers/` - the maintenance helpers (submodules): `top`
  (`npm-packages-helper`, the common files of the projects), `tests`
  (`build-helper`, the files of the test projects), and `website`
- `libraries/*` - the separate µOS++ libraries used by the tests and by
  the other submodules (submodules), for now only µTest++
- `maintenance/` - the maintenance resources of the suite itself,
  which are not part of the µOS++ runtime: `config/` (formatter
  configuration), `scripts/` (generated common scripts, including
  `update-submodules.mjs` and `update-changelog.mjs`), and
  `build-helper/`
- `README.md`, `package.json`, `LICENSE` - the suite itself
- there is no `src/` or `include/` folder at the top level, and no
  `xcdl-package.jsonc`; the generic statements of `CLAUDE.md` about
  these folders apply to the submodules, not to the suite

## Layout of `targets/`

The `targets/` folder holds the reusable definitions of the hardware and
the environments that µOS++ runs on, in three levels:

| Folder           | Holds                                                                                                                                                                           | Relationship                |
| ---------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------- |
| `architectures/` | the CPU and ISA support (Cortex-M, AArch32, AArch64, RISC-V, synthetic POSIX)                                                                                                   | -                           |
| `devices/`       | the MCU and SoC definitions (the Cortex-M devices emulated by QEMU, the STM32F411RET6, STM32F767ZIT6, STM32H533RET6, and STM32H745ZIT6, and the Raspberry Pi RP2040 and RP2350) | N devices to 1 architecture |
| `platforms/`     | the environments where a device runs: a board, an emulator, or a synthetic host                                                                                                 | N platforms to 1 device     |

A build has exactly one platform, which is the only mandatory generic
library: `micro-os-plus::platform`. Tests and applications link it. A
platform links its device, and a device links its architecture, by their
specific names (for example `micro-os-plus::device-stm32f411re` and
`micro-os-plus::iii-architecture-cortexm`); there is no generic device library. A
generic `micro-os-plus::architecture` is optional, and is defined by an
architecture package only when portable code needs it. The RTOS must not
depend on the generic names.

At present, the STM32 device libraries, such as
`micro-os-plus::device-stm32f411re`, are defined by the test platforms
(in `micro-test-plus-xpack`, `tests/platforms/`), which link the
`micro-os-plus::device-stm32*-cubemx-*` libraries of the device packages; the
STM32 packages of `targets/devices` do not define them.

The synthetic POSIX host has no device: its platform links the
architecture directly.

The `rtos/tests/platforms/<name>` folders are the composition roots of
the tests: each defines the platform and the artefacts that the tests
build for it. The suite has its own copy of them, in
`tests/platforms/<name>`, which also holds the platforms of the Nucleo
boards, of the Raspberry Pi Pico, and of the Pico SDK, not present in
`rtos/tests`. A definition that an application can also
use goes in `targets/`; one that only the tests use stays in the test
projects.

## Working in the submodules

- Each submodule is a full repository, and every change to it is made
  and committed **inside that submodule**, following its own
  `CLAUDE.md`, its own skills, and its own commit conventions. Before
  working in a submodule, read its `CLAUDE.md` (the rules of the suite
  do not replace them). A file under `rtos/` is governed by
  `rtos/CLAUDE.md`, not by this one.
- For each task in a submodule (a commit, an issue, a review, a new
  script, and so on), look for the skill of that task in the submodule
  (`<submodule>/.claude/skills/` or `<submodule>/.github/skills/`, and
  the `project.md` files beside them), read it, and follow it; the
  skills of the suite apply only where the submodule has none, and
  only for the rules that do not depend on the project. Say which
  skill was used. Some submodules have no `CLAUDE.md` (for example
  `helpers/top`, which has only a commit skill), or no skills either
  (for example `helpers/website`).
- The suite records only the **commit** of each submodule. After the
  submodules are committed, the updated pointers are committed in the
  suite, separately (a commit that only moves pointers, with a subject
  such as `update submodules`); never mix the pointer updates with
  changes to the files of the suite.
- Do not commit, push, or tag in a submodule without the approval of
  the user, as for the suite.
- A submodule may be on a detached head or behind its branch. Check
  `git submodule status` and `git -C <path> branch --show-current`
  before reading or editing, and say which commit was read.
- To bring all the submodules to the latest commit of their branch,
  preview with `npm run update-submodules-check`, then
  `npm run update-submodules`; the script leaves submodules with
  uncommitted changes, or with local commits, untouched, and never
  commits the suite.
- The suite has its own issues, for the cross-project work (the
  structure of the suite, the maintenance scripts, the documentation of
  the whole). The issues of a component go to the repository of that
  component.

## The port contract

The RTOS never builds on its own; every application, and every test
configuration, links the RTOS and exactly one architecture port. The
contract between them is declared in the `os::rtos::port` namespace in
`rtos/include/cmsis-plus/rtos/os-decls.h`, and each port provides:

- `include/cmsis-plus/rtos/port/os-decls.h`, `os-c-decls.h` (which also
  defines the version of the contract, checked by the RTOS),
  `os-inlines.h`, and `os-c-inlines.h`;
- `src/rtos/os-core.cpp` (the non-inline port code);
- for the POSIX port, also `src/diag/trace-posix.cpp`;
- for the cross builds, also the headers with the definitions included by
  the startup files of the RTOS: `exception-handlers.h`,
  `initialize-hardware.h`, `terminate.h`, and, optionally, `trace-itm.h`.

The details are in `rtos/.claude/project.md` ("The port contract"). The
core has no Cortex-M code; the semihosting traps, common to several
architectures, are in the core.

In the suite, the ports are the sibling folders of `rtos/` under
`targets/architectures/`, so a change to the contract is made in the
same working tree as its consumers. The rule is:

- when changing anything in `namespace port` in the RTOS, in the
  `rtos/port/*.h` includes, or in the semantics of the scheduler,
  thread, or clock internals, **check and update all the implemented
  ports** (`cortexm` and `synthetic-posix`);
- when changing a port, check that it still satisfies the contract as
  declared in the RTOS;
- the changes are made as separate commits, one in each repository,
  and the suite pointers are updated last, to a set of commits that
  were tested together. Say in each commit message which commits of the
  other repositories it needs.

The `aarch32`, `aarch64`, and `riscv` submodules are placeholders
(only a README, a `package.json`, and a licence). Do not add untested
code to them, and do not count them as ports when checking a contract
change; where the RTOS needs an architecture-specific implementation
for them, it uses an explicit
`#error "... not yet implemented for this architecture"`.

## µTest++ (`libraries/micro-test-plus`)

µTest++ (`@micro-os-plus/micro-test-plus`, CMake target
`micro-os-plus::micro-test-plus`) is a C++20 testing framework of the
µOS++ family, shared with µOS++ IVe and with other projects; it is not
specific to IIIe, and it does not depend on the RTOS. Its rules are in
`libraries/micro-test-plus/CLAUDE.md` and
`libraries/micro-test-plus/.claude/project.md`, and differ from those
of the IIIe components:

- the code is in the `micro_os_plus::micro_test_plus` namespace, in the
  IVe style (headers under `include/micro-os-plus/`, inline definitions
  in `inlines/` folders), not in the `os::` namespaces of the RTOS;
- it includes `<micro-os-plus/project-config.h>`, which the application
  supplies; the IIIe tests, which supply
  `<cmsis-plus/os-app-config.h>`, need an additional
  `project-config.h` when they link µTest++;
- its own tests are in `libraries/micro-test-plus/tests`, a separate
  xpm project generated with the IVe edition of the `build-helper`
  templates (`--micro-os-plus`), with its own platforms (native, QEMU,
  the Nucleo boards, and the Raspberry Pi boards) and reference
  outputs (`tests/expected/`); it installs its dependencies, including
  the STM32 device packages, from the xPacks store or from GitHub, not
  from the submodules of the suite;
- it has a website (`website/`), and more skills than the IIIe
  components (for example `footprint-benchmarks`, `led`, and
  `nucleo-standalone-platform`).

The unit tests of `tests/sources` are migrated to µTest++, to one
program for each API: `unit-cpp-api`, `unit-c-api`, `unit-posix-layer`,
and `unit-posix-io`. They replace the `unit` test, now in
`tests/sources/deprecated/`, and are built for all the platforms of
`tests` and of `rtos/tests`. The plan is to use µTest++ for the unit
tests of the other submodules too. To write new tests, or to migrate
existing ones, follow
`.github/skills/micro-test-plus-tests/SKILL.md`.

`helpers/tests` (`build-helper`) generates the IIIe tests (`rtos/tests`
and the `tests` folder of the suite) and the IVe tests of µTest++. A
change to the common templates of `build-helper`, or to the files
outside the `_micro-os-plus-iii` folders, must be checked in all of
them: regenerate with `npm run generate-tests-commons` in each `tests`
folder, and build at least one configuration of each. In `rtos/tests`
and in `tests`, `node_modules/@micro-os-plus/build-helper` is a link to
`helpers/tests`;
in `libraries/micro-test-plus/tests`, `npm install` puts a copy from
GitHub there, which must be replaced by a link to the submodule
(`../../../../../helpers/tests`) before regenerating, or the check
uses the published templates, not those being changed.

## Build and test

The suite builds nothing but its tests. There are two test projects,
both generated from the `build-helper` templates, driven with `xpm`
(Node.js >= 22.12, xpm >= 0.23.2), and linking a port:

- `tests/`, the tests of the suite, which use the RTOS as a dependency,
  like the other packages;
- `rtos/tests`, the tests of the RTOS in its own repository, which are
  kept, so that the RTOS can be tested without the suite.

Both take the test applications from the tests package
(`tests/sources` in the suite).

```sh
xpm run test -C tests            # synthetic POSIX, system compiler
xpm run test-selected -C tests   # synthetic POSIX and selected QEMU
xpm run test-latest -C tests     # latest toolchains
```

The same commands apply to `rtos/tests`.

In `tests/`, the files with a `DO NOT EDIT!` header are regenerated with
`npm run generate-tests-commons -C tests`, and are changed in
`helpers/tests`; `cmake/artefacts.cmake` and `cmake/definitions.cmake`
of each platform are owned by the project (copied from `rtos/tests`,
and to be kept in step with them by hand).

The ports are not tested by their own repositories: the Cortex-M port
is exercised by the QEMU platforms of the test projects, the POSIX port
by the `synthetic-posix` platform. The ports have only trivial smoke
tests under their own `tests/` folders, which nothing builds.

By default `xpm` installs the ports as read-only packages from the
central xPacks store. To test the RTOS with the ports of the **suite
working tree**, register the submodules as linkable packages (once),
and link them into the test configurations:

```sh
xpm link -C targets/architectures/synthetic-posix
xpm link -C targets/architectures/cortexm

xpm run link-dependencies -C rtos/tests
# or, for one configuration
xpm run link-dependencies --config synthetic-posix-cmake-clang-debug \
  -C rtos/tests
```

For `tests/`, register also the other submodules that it links, the RTOS
among them (`xpm run xpm-link-submodules` registers all), then run
`xpm run link-dependencies -C tests`.

Do not use `git-clone-deps` of `rtos/tests`: it clones fresh copies
under `~/Work/...`, which are not the submodules of the suite. When a
test fails in CMake before compiling, check first that the links point
to the submodules, and the branches of the submodules.

The details (the platforms, the test applications, the configuration
names, the physical boards, which tests to run for which change) are in
`rtos/.claude/project.md` and `rtos/.claude/skills/project.md`; the
runs take minutes, so run them in the background when they may exceed
the tool timeout.

µTest++ is tested by its own tests, as described in
`libraries/micro-test-plus/.claude/project.md` ("Testing"):

```sh
xpm run test -C libraries/micro-test-plus/tests          # native
xpm run test-latest -C libraries/micro-test-plus/tests   # native and QEMU
```

## Reviews of third-party and generated content

**Code reviews, consistency checks, design reviews, and Doxygen reviews
normally make no sense** for the packages whose content is third-party
or generated:

- all the submodules under `external/`;
- the STM32CubeMX packages, `targets/devices/stm32*-cubemx`.

Do not run or propose them there, and do not include these folders in a
review of the whole suite. When the user asks for one explicitly, say
so, and follow the `project.md` files of the submodule, which list the
few files of our own (packaging, adapters, and `USER CODE`
customisations) that can be reviewed after confirmation.

## Formatting and conventions

- Each submodule has its own formatter configuration; format only the
  files you touch, with the configuration of the submodule that owns
  them. The coding conventions of the C++ code (naming, errors,
  portability, Doxygen, licence headers) are those in
  `rtos/.claude/project.md`, and apply to the ports as well; µTest++
  has its own conventions, in `libraries/micro-test-plus/.claude/`.
- The files of the suite itself (the Markdown files, the scripts in
  `maintenance/scripts/`) are formatted with
  `npm run format-md` and the other `format-*` actions of
  `package.json`; the scripts are generated from the
  `npm-packages-helper` templates, do not edit them by hand.
- Use British English in comments and documentation, and "folder"
  rather than "directory".

## Branches and releases

- `master` is the branch of the suite; the submodules follow their
  `xpack-development` branches (the stable releases are on their
  `xpack` branches), except those in `helpers/`, which follow `master`.
- The suite has no releases of its own. Each component is released from
  its own repository, with its own procedure (for the RTOS, see
  `rtos/maintenance/docs/README-MAINTAINER.md`); a release of the RTOS
  that changes the port contract requires matching releases of the
  ports, in the order: RTOS, then ports.
- Keep the table of the submodules in this file and the list in
  `README.md` in step with `.gitmodules`.
