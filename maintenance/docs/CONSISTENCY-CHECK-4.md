# Consistency check

Date: 2026-12-17 20:04, on branch `development`, commit `6ca84f7`.

Scope: the names of all the submodules of the suite, and their agreement: the
GitHub repository, the `package.json` metadata (`name`, `description`,
`keywords`, and the addresses), the xCDL component ids and display names, the
CMake targets, `maintenance/config/top-templates.json`, the README titles and
introductions, and the versions of the packages that the two test projects
install. The third-party packages (`external/`) and the STM32CubeMX packages
were included for their metadata only, at the request of the user. Nothing else
was checked. All the submodules were on their branch, with clean working trees.

Earlier report: `CONSISTENCY-CHECK-3.md`; all its nine items are fixed or
closed, and none is carried over.

Summary: 18 problems: 2 functional, 12 documentation, and 4 names; the
documentation items from #14 to #18 were added when the scope was extended. The
item #1 breaks every build of the tests that does not link the submodules. The
items #4, #11, #12, and #13 may be deliberate, and need a decision.

## Overview

| Folder              | Repository (`-xpack`)       | npm package (`@micro-os-plus/`) | xCDL id (`micro-os-plus.`)                     | CMake target (`micro-os-plus::`)               |
| ------------------- | --------------------------- | ------------------------------- | ---------------------------------------------- | ---------------------------------------------- |
| `rtos`              | `micro-os-plus-iii-rtos`    | `micro-os-plus-iii-rtos`        | `iii.rtos`                                     | `iii-rtos`                                     |
| `.../cortexm`       | `...-architecture-cortexm`  | `...-architecture-cortexm`      | `iii.architecture.cortexm`                     | `iii-architecture-cortexm`                     |
| `.../synthetic-...` | `...-architecture-synth...` | `...-architecture-synth...`     | `iii.architecture.synthetic.posix`             | `iii-architecture-synthetic-posix`             |
| `.../qemu-cortexm`  | `...-devices-qemu-cortexm`  | `...-devices-qemu-cortexm`      | `iii.device.qemu-cortexm`                      | `iii-device-qemu-cortexm`                      |
| `.../raspberrypi`   | `...-devices-raspberrypi`   | `...-devices-raspberrypi`       | `iii.device.raspberrypi-rp2040`, `-rp2350-arm` | `iii-device-raspberrypi-rp2040`, `-rp2350-arm` |
| `.../stm32*-cubemx` | `device-stm32*-cubemx`      | `device-stm32*-cubemx`          | none                                           | `device-stm32*-cubemx-*`                       |
| `tests/sources`     | `...-tests-sources`         | `...-tests-sources`             | none                                           | `test::*` (per application)                    |
| `libraries/...`     | `micro-test-plus`           | `micro-test-plus`               | `micro-test-plus`                              | `micro-test-plus`                              |

Within each submodule, the repository, the npm package, the xCDL ids, and the
CMake targets agree (see section 4).

## Note on generated files

- Items #1, #2, and #10 are in the generated `tests/package.json` of the suite
  (and, except #10, of `rtos/tests`); fix them in
  `helpers/tests/templates/common/tests/package-merge-liquid.json` (lines 148 to
  163), and regenerate both.
- The `CLAUDE.md` overview and the titles of the skills come from
  `descriptiveName` in `top-templates.json`; the descriptions, the keywords, the
  README titles, and the xCDL display names are written by hand.

## 1. Functional consistency

- **#1 — The pinned versions predate the current target names.** (fixed) The
  test projects install tagged versions whose package names or CMake targets are
  those used before the renames, while their platforms link the new targets:
  - `architecture-cortexm#v1.2.0` is the package `micro-os-plus-iii-cortexm`,
    with `micro-os-plus::iii-cortexm`; xpm installs it under the old name
    (`tests/xpacks/@micro-os-plus/ micro-os-plus-iii-cortexm`), beside the
    linked folder;
  - `architecture-synthetic-posix#v1.1.0` is `micro-os-plus-iii-posix-arch`,
    with `micro-os-plus::iii-posix-arch`;
  - `devices-qemu-cortexm#v1.1.0` links `micro-os-plus::architecture` and
    `xpack-3rd-party::arm-cmsis-core`, neither of which exists now;
  - the STM32 packages (`#v1.0.3`, `#v1.0.1`, `#v1.0.1`, `#v2.0.0`) define
    `micro-os-plus::stm32cubemx-*`, but the platforms link
    `micro-os-plus::device-stm32*-cubemx-*`;
  - `arm-cmsis-core` `5.4.0-7` defines `...-cortex-m` and `...-cortex-a`, but
    the QEMU devices link `xpack-3rd-party::arm-cmsis-core-cortexm`;
  - `libucontext#v1.2.0-7` defines one `xpack-3rd-party::libucontext`, but the
    POSIX platform links `-x86` and `-arm64`.

  The tests therefore build only when all these packages are linked to the
  submodules; a fresh clone of the suite, and the CI of `rtos`, fail at CMake
  configuration. This was found by reading the tagged files, not by a build. The
  fix needs new tags of these packages (or, meanwhile, references to their
  `xpack-development` branches), and the template must then be updated.

  Fixed: The references point to tags that define the current names, or to
  `xpack-development` where there is no such tag; this also covers `chan-fatfs`,
  `arm-cmsis-rtos-validator`, `segger-rtt`, and `segger-system-view`, which were
  missed above. Not verified by a build.

- **#2 — The Raspberry Pi devices are installed without sources.** (fixed) The
  dependency `github:micro-os-plus/micro-os-plus-iii-devices-raspberrypi-xpack`
  has no reference, so it takes the default branch, `xpack` (`e139fca`,
  2026-12-09), which holds only the metadata (no `CMakeLists.txt`, `include/`,
  or `src/`). The `raspberry-pi-pico` and `raspberry-pi-pico-2-arm` platforms
  link `micro-os-plus::iii-device-raspberrypi-rp2040` and `-rp2350-arm`, which
  are then undefined. The package has no tag yet; refer to `#xpack-development`
  until the first release.

  Fixed: The dependency refers to `v1.0.0`.

## 2. Documentation

### `.claude/project.md`

- **#3 — The QEMU devices are described as unused.** (fixed) The table of the
  submodules (line 41) says that `targets/devices/qemu-cortexm` is "not yet used
  by the tests, which have their own copy in `rtos/tests/device-qemu-cortexm`".
  That folder does not exist, and both test projects depend on the package and
  link `micro-os-plus::iii-device-qemu-cortexm` (15 times in `rtos/tests`, 5
  times in `tests`).

  Fixed: The row of the table is corrected.

- **#4 — The table of the submodules omits the helpers.** (fixed) `.gitmodules`
  has 24 submodules and the table 21; `helpers/top`, `helpers/tests`, and
  `helpers/website` are missing, although the file asks to keep the table in
  step with `.gitmodules`, and `README.md` lists them. If the omission is
  deliberate (they are not part of µOS++), say so in the sentence that follows
  the table (line 57).

  Fixed: The three helpers are added to the table.

- **#5 — The minimum versions of the tools are outdated.** (fixed) "Build and
  test" (line 256) gives Node.js >= 20 and xpm >= 0.20.8; the `package.json`
  files of the suite and of `tests` require Node.js 22.12 and xpm 0.23.2, as
  `README.md` says.

  Fixed: The versions are updated.

### `package.json` and `README.md` of the µOS++ packages

- **#6 — The descriptions do not follow one pattern.** (fixed) The `description`
  of each package, and the README title derived from it, name the content in
  different ways:
  - `cortexm`: "A source code library with µOS++ Cortex-M port" (no article, no
    edition);
  - `synthetic-posix`: "the µOS++ POSIX synthetic port", while every other name
    is "synthetic POSIX";
  - `raspberrypi`: "A source code library with IIIe Raspberry Pi Devices" (no
    "µOS++", title case);
  - `qemu-cortexm`: the description says "QEMU Cortex-M devices", the README
    title "QEMU Cortex-M support";
  - `tests/sources`: "This repository provides the tests used by the µOS++ IIIe
    framework.", a sentence, unlike the others;
  - `helpers/tests`: the README title is "The µOS++ build helper", the
    `descriptiveName` "µOS++ Build Helper".

  A common form, such as "A source code library with the µOS++ IIIe …", followed
  by the component, would match the `descriptiveName` values.

  Fixed: The descriptions and README titles of the ports, of the QEMU and
  Raspberry Pi devices, and of the tests follow "A source code library with the
  µOS++ IIIe …", and the build helper title matches its `descriptiveName`. The
  RTOS and the STM32 packages (not specific to IIIe) keep theirs.

- **#7 — The Cortex-M port has the keywords of the POSIX port.** (fixed)
  `targets/architectures/cortexm/package.json` (lines 5 to 11) lists `posix` and
  `portable`, copied from the synthetic POSIX port; it has neither `cortex-m`
  nor `arm`.

  Fixed: The keywords are `xpack`, `cortex-m`, `arm`, `µOS++`, and
  `micro-os-plus`.

- **#8 — The RTOS component is called "III".** (fixed) `rtos/xcdl-package.jsonc`
  (lines 9 and 10) has the display name "µOS++ III RTOS" and the description
  "µOS++ III, a modern C++ framework...", while everything else, including its
  `descriptiveName`, says "µOS++ IIIe". The display names of the ports and
  devices ("Cortex-M architecture", "RP2040") also omit µOS++.

  Fixed: The RTOS is named "µOS++ IIIe", and the xCDL display names of the ports
  and devices include it; the header comments of `CMakeLists.txt` and
  `meson.build` follow.

### `external/chan/chan-fatfs`

- **#9 — The name of FatFs is spelt three ways.** (fixed) "Chan Fat-FS"
  (`top-templates.json`, and so `CLAUDE.md`), "Chan FAT-FS" (the xCDL display
  name), and "Chan FAT FS" (`description` and README). The upstream project
  calls it "FatFs".

  Fixed: The name is "Chan FatFs" throughout, with the generated files
  regenerated, in `23bc5ed`.

### The `package.json` description and the README introduction

Items #14 to #18 were added after the first version of this report, when the
scope was extended to the `description` of each `package.json` and the
introduction of each README (the paragraphs before the first section). Item #6
covers the differences between the descriptions and the README titles.

- **#14 — The RTOS README refers to the former repository and package.** (fixed)
  `rtos/README.md` uses `micro-os-plus/micro-os-plus-iii` in the badges (lines 1
  to 4), in the address of the project (line 15, with a `.git` suffix), and in
  the submodule example (line 111). The install example (line 78) installs
  `#v7.1.0`, whose package is `@micro-os-plus/micro-os-plus-iii`, and then lists
  `xpacks/@micro-os-plus/micro-os-plus-iii-rtos` (line 80), a folder that this
  version does not create. The introduction also describes µOS++ as a whole,
  while the `description` says "the portable part of µOS++ IIIe"; it does not
  say that a port is needed.

  Fixed: The README refers to the renamed repository, describes the portable
  part, and states that a port is needed; the install example uses
  `xpack-development` until there is a release with the new name. The website
  link points to the site root, as the project page returned 404.

- **#15 — The description of the build helper is outdated.** (fixed)
  `helpers/tests/package.json` says "A source package to assist the µOS++
  builds", while the README introduction says that it generates the `tests`
  folders of the µOS++ projects from Liquid templates, for the maintainers only.

  Fixed: The description says that the package generates the `tests` folders.

- **#16 — The placeholder READMEs have no title or description.** The README of
  `aarch32`, `aarch64`, and `riscv` is only the notice "This project does not
  use the `master` branch, please switch to the `xpack` branch", on every
  branch, `xpack` included, which has the same file. Nothing repeats the
  `description` ("A source code library with µOS++ AArch32 port") or says that
  the port is not implemented.
- **#17 — The descriptions of the third-party packages differ in form.** (fixed)
  `segger-rtt` says "A source library", the others "A source code library";
  `libucontext` says "which provides", the others "with". The README titles use
  "An xpm/npm package with", except `arm-cmsis-core`, which repeats its
  description.

  Fixed: The descriptions and the README title follow the common form; not
  committed.

- **#18 — The link to SystemView has a double slash.** (fixed)
  `external/segger/segger-system-view/README.md` (line 4) links to
  `https://github.com/SEGGERMicro//SystemView`. GitHub answers it, but the
  address is malformed.

  Fixed: The link has a single slash.

## 3. Names

- **#10 — The RTOS is installed through its former repository name.** (fixed)
  `tests/package.json` (line 50) refers to
  `github:micro-os-plus/micro-os-plus-iii#xpack-development` (from line 156 of
  the template; `rtos/tests` does not install the RTOS). GitHub redirects it to
  `micro-os-plus-iii-rtos-xpack` (both give the same commit, `03b076f7`), but
  the redirect stops working if a repository with the old name is ever created.
  Use the current name.

  Fixed: The dependency refers to `micro-os-plus-iii-rtos-xpack`.

- **#11 — The POSIX component id has an extra level.** (fixed) The id is
  `micro-os-plus.iii.architecture.synthetic.posix`
  (`targets/architectures/synthetic-posix/xcdl-package.jsonc`, line 8), whereas
  the folder, the package, and the target treat `synthetic-posix` as one word,
  as `architecture.cortexm` does. Since the export script turns dots into
  dashes, the CMake name is the same either way; the dot only implies a
  `synthetic` parent. It was chosen with `CONSISTENCY-CHECK-3.md #1`; confirm
  whether `synthetic-posix` was meant.

  Fixed: The id is `micro-os-plus.iii.architecture.synthetic-posix`; the
  generated CMake names do not change.

- **#12 — Variants are separated in two ways.** (fixed) The libucontext variants
  are `xpack-3rd-party.libucontext.x86` and `.arm64`
  (`external/libucontext/libucontext/xcdl-package.jsonc`, lines 8 and 30), with
  a dot, while `arm-cmsis-core-cortexm` and `raspberrypi-rp2040` use a dash;
  `CONSISTENCY-CHECK-3.md #1` moved `arm-cmsis-core` from the dot to the dash.
  The CMake targets do not change.

  Fixed in `bf442b9b3` (`arm-cmsis-core`): the variants use a dot, as those of
  libucontext do; the CMake targets do not change. The ids of the Raspberry Pi
  devices keep their dash.

- **#13 — The SEGGER packages use a scope that is not their organisation.**
  `@xpack-segger/rtt` and `@xpack-segger/system-view` (CMake `xpack-segger::*`,
  xCDL `xpack-segger.*`) are in the `xpack-3rd-party` GitHub organisation, while
  every other package has the scope of its organisation. Renaming them would
  break their users; this is probably to be kept, and only recorded.

## 4. Verified as consistent

- Each `.gitmodules` URL matches the remote of the submodule and the name
  reported by GitHub; `permalinkName` matches the repository in every submodule
  except µTest++, which keeps `micro-test-plus` for its website, as decided.
- The `repository`, `homepage`, and `bugs` addresses of every `package.json`
  name its own repository (the placeholders use the plain form, without `git+`
  and `#readme`).
- In every package with an `xcdl-package.jsonc`, each component id maps to a
  generated CMake alias of the same name, the `-interface` libraries carry the
  same prefix, and the CMake version message names the npm package.
- The xCDL dependencies (`qemu-cortexm` on `architecture.cortexm` and
  `arm-cmsis-core-cortexm`; `raspberrypi` on `architecture.cortexm`) name
  existing components, and match the targets that the CMake files link. The RTOS
  links no generic target.
- The STM32 packages: the repository, the package, the CMake `project`, and all
  the targets use `device-stm32*-cubemx`; they omit `iii` because µOS++ IVe
  shares them.
- `tests/sources` after the rename: the repository, the package, the
  configuration names, the CMake messages, and the paths used by the two test
  projects agree.
- The table of `.claude/project.md` and the list of `README.md` give the same
  repositories, npm names, and CMake targets as the submodules, apart from items
  #3 and #4.

## 5. Proposed next steps

1. Tag the renamed packages (`cortexm`, `synthetic-posix`, `qemu-cortexm`, the
   four STM32 devices, `arm-cmsis-core`, `libucontext`, and a first
   `raspberrypi` release), or refer to their `xpack-development` branches
   meanwhile; then update the template of `helpers/tests` and regenerate both
   test projects (#1, #2, #10).
2. Correct `.claude/project.md` (#3, #4, #5).
3. Agree on a form for the descriptions and titles, and apply it with the
   keywords and the xCDL display names (#6, #7, #8, #9).
4. Decide on the naming questions (#11, #12, #13).
5. Update the READMEs and the descriptions: the RTOS README together with the
   first release of the renamed packages (#14), then #15 to #18.
