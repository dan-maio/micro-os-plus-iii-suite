# HOWTO: from a clone to the QEMU and hardware tests

Every step and command needed to go from nothing to the tests of the µOS++ IIIe
SMP suite: the clone, the one-time setup, the automatic tests (native and QEMU),
and the hardware tests, board by board. The steps are meant to be followed in
order, and to give the same result on any GNU/Linux machine. Written on
2026-12-04, for the `smp` branch of `dan-maio/micro-os-plus-iii-suite`.

> **Start here: one clone, from `dan-maio`.** The SMP suite is used by cloning
> **`dan-maio/micro-os-plus-iii-suite`**, branch **`smp`**, with its
> submodules (section 3). That one command fetches all 31 submodules from the
> right places (the SMP kernel and ports from `dan-maio`, the rest from
> upstream and third parties) at the recorded commits: nothing has to be
> adapted by hand. Then section 4 (one-time setup) and section 5 (tests).
>
> Do **not** start from upstream's suite (`micro-os-plus/micro-os-plus-iii-suite`)
> and adapt it, unless you want to see or rebuild what the SMP work changes
> (section 3.1). Upstream's later changes reach the SMP suite by merging
> (section 3.2), not by cloning upstream again.
>
> Every command used to make and use `~/Work_SMP`, one by one, from an empty
> folder: [`superproject_commands.md`](superproject_commands.md).
>
> The same procedures are written for Claude Code, as an agent and six skills in
> the suite's `.claude/` folder (section 12).

## Contents

1. [What you get](#1-what-you-get)
2. [Prerequisites](#2-prerequisites)
3. [Clone](#3-clone) (and
   [3.1, from upstream's suite](#31-the-same-suite-built-from-upstreams-suite);
   [3.2, the working procedure](#32-the-working-procedure-update-from-upstream-then-test))
4. [One-time setup](#4-one-time-setup)
5. [Native and QEMU tests](#5-native-and-qemu-tests)
6. [One configuration, step by step](#6-one-configuration-step-by-step)
7. [Hardware tests: what is common](#7-hardware-tests-what-is-common)
8. [Hardware tests, board by board](#8-hardware-tests-board-by-board)
9. [Working on the sources](#9-working-on-the-sources)
10. [Troubleshooting](#10-troubleshooting)
11. [Quick reference](#11-quick-reference)
12. [Claude Code agent and skills](#12-claude-code-agent-and-skills)
13. [development-8.x: the SMP suite on upstream's 8.1 kernel](#13-development-8x-the-smp-suite-on-upstreams-81-kernel)

## 1. What you get

The suite is a superproject without code of its own: one git repository whose
submodules are 31 other git repositories, each fixed at one commit. Cloned with
its submodules (section 3), it gives 32 git repositories in one folder, and
nothing else is needed to build and test. This section says where each one
comes from, which ones are the SMP work, and how far they follow upstream
µOS++ (the `micro-os-plus` organisation on GitHub).

There are four kinds:

- **The SMP forks** (1.1): the suite, the kernel and the five architecture
  ports. They are GitHub forks of upstream's repositories, under `dan-maio`,
  with the SMP work on their own branches.
- **The SMP device packages** (1.2): six repositories of the SMP suite's own,
  under `dan-maio`, not forks; upstream has no counterpart.
- **Upstream µOS++ repositories** (1.3) and **third-party repositories** (1.4):
  used unchanged, at the commit upstream's suite records (lwIP is the only
  addition).

The states below are those of 2026-12-13 (suite `smp` after the Pi 3 B
Ethernet work); the merge of 2026-12-19 (upstream `39a29c9`) moved the
third-party xPacks to `external/` and renamed their CMake targets (section 3.2).

### 1.1 The SMP forks (7)

| Folder                                  | Repository (`dan-maio`)        | Branch           | Upstream parent (`micro-os-plus`)                      |
| --------------------------------------- | ------------------------------ | ---------------- | ------------------------------------------------------ |
| `.` (the suite)                         | `micro-os-plus-iii-suite`      | `smp`            | `micro-os-plus-iii-suite`                              |
| `rtos`                                  | `micro-os-plus-iii`            | `smp-2026-11-27` | `micro-os-plus-iii-rtos-xpack`                         |
| `targets/architectures/aarch32`         | `micro-os-plus-iii-aarch32`    | `smp`            | `micro-os-plus-iii-architecture-aarch32-xpack`         |
| `targets/architectures/aarch64`         | `micro-os-plus-iii-aarch64`    | `smp`            | `micro-os-plus-iii-architecture-aarch64-xpack`         |
| `targets/architectures/cortexm`         | `micro-os-plus-iii-cortexm`    | `smp`            | `micro-os-plus-iii-architecture-cortexm-xpack`         |
| `targets/architectures/riscv`           | `micro-os-plus-iii-riscv`      | `smp`            | `micro-os-plus-iii-architecture-riscv-xpack`           |
| `targets/architectures/synthetic-posix` | `micro-os-plus-iii-posix-arch` | `smp`            | `micro-os-plus-iii-architecture-synthetic-posix-xpack` |

- `rtos` is the **SMP kernel** and all the tests the SMP suite runs
  (`rtos/tests`). The repository is `dan-maio/micro-os-plus-iii`; the SMP work
  is on its branch `smp-2026-11-27`, not in a repository named `-smp`. The
  older `dan-maio` repositories `micro-os-plus-iii-smp2`, `-smp-riscv`,
  `-smp-rust` and `-smp-zig` are not used by the suite (`micro-os-plus-iii-smp2`
  is the one the suite's history was extracted from).
- Upstream renamed its repositories (the kernel is now
  `micro-os-plus-iii-rtos-xpack`, the ports
  `micro-os-plus-iii-architecture-<name>-xpack`); GitHub still redirects the
  former names.
- **How they follow upstream.** The suite itself follows upstream's
  `development` by merging (section 3.2); on 2026-12-13 it contained all of
  upstream's `development` (`cae61f0`) and `master`, and after the merge of
  2026-12-19 it contains upstream's `development` at `39a29c9`. The fork
  counts below are those of 2026-12-13. But the merge keeps the six
  code forks at the SMP commits: upstream's changes to the kernel and the ports
  reach the SMP suite only when each fork merges upstream's `xpack-development`
  on its own. That has not been done for the kernel since 2026-10-01:

  | Fork                          | Upstream commits not in it   | Shared history since | Of those, patch missing / code diverged |
  | ----------------------------- | ---------------------------- | -------------------- | --------------------------------------- |
  | kernel (`rtos`)               | 165 (37 more already ported) | 2026-10-01           | 24 / 103 (1 present)                    |
  | `cortexm`                     | 30                           | 2025-09-24           | 9 / 21                                  |
  | `synthetic-posix`             | 26                           | 2025-08-24           | 6 / 20                                  |
  | `aarch32`, `aarch64`, `riscv` | 1 each (`package.json`)      | 2026-09-23           | trivial                                 |

  Among the missing ones are kernel fixes (#144 to #162: `flags_wait()`,
  `condvar`, `kill()`, mutex failure paths, consumed wake-ups, deferred
  reschedule, element alignment, FPU barriers, `argc`/`argv`), the Cortex-M
  port's review fixes (#1 to #12, Armv8-M stack limits) and the POSIX port's
  (#3 to #6). See `TODO.md` item 16.

  This is the state of the `smp` branches. On the `smp-development-8.1`
  branches the kernel, `aarch32`, `aarch64` and `riscv` contain upstream's work
  up to 2026-12-31 (section 13.7); the fixes of `cortexm` and `synthetic-posix`
  are on separate branches, `upstream-fixes-8.1`.

### 1.2 The SMP device packages (6)

| Folder                    | Repository (`dan-maio`)             | Branch | For                                     |
| ------------------------- | ----------------------------------- | ------ | --------------------------------------- |
| `targets/devices/bcm283x` | `micro-os-plus-iii-devices-bcm283x` | `smp`  | Raspberry Pi Zero 2 W, 3 B, 4 B         |
| `targets/devices/esp32`   | `micro-os-plus-iii-devices-esp32`   | `smp`  | ESP32-C6                                |
| `targets/devices/rk3506`  | `micro-os-plus-iii-devices-rk3506`  | `smp`  | Luckfox Lyra                            |
| `targets/devices/rp2xxx`  | `micro-os-plus-iii-devices-rp2xxx`  | `smp`  | RP2040 and RP2350 (Pico, Pico 2)        |
| `targets/devices/stm32f4` | `micro-os-plus-iii-devices-stm32f4` | `smp`  | STM32F411xE and STM32F412Rx             |
| `targets/devices/storage` | `micro-os-plus-iii-devices-storage` | `smp`  | the SD card as a POSIX I/O block device |

They are not GitHub forks and exist only in the SMP suite: there is nothing
upstream to follow.

### 1.3 Upstream µOS++ repositories, unchanged (9)

| Folder                                                                     | Repository                                                   | Branch              |
| -------------------------------------------------------------------------- | ------------------------------------------------------------ | ------------------- |
| `tests/sources`                                                            | `micro-os-plus/micro-os-plus-iii-tests-xpack`                | `xpack-development` |
| `libraries/micro-test-plus`                                                | `micro-os-plus/micro-test-plus-xpack`                        | `xpack-development` |
| `helpers/tests`                                                            | `micro-os-plus/build-helper-xpack`                           | `master`            |
| `targets/devices/qemu-cortexm`                                             | `micro-os-plus/micro-os-plus-iii-devices-qemu-cortexm-xpack` | `xpack-development` |
| `targets/devices/raspberrypi`                                              | `micro-os-plus/micro-os-plus-iii-devices-raspberrypi-xpack`  | `xpack-development` |
| `targets/devices/stm32{f411ret6,f767zit6,h533ret6,h745zit6}-cubemx` (four) | `micro-os-plus/device-<name>-cubemx-xpack`                   | `xpack-development` |

Each is at exactly the commit upstream's suite records. `tests/sources`
(upstream's test sources, at the newest commit of its branch) and µTest++ are
not used by the SMP tests, which are in `rtos/tests`; the device packages here
are not yet used by the SMP tests either.

### 1.4 Third-party repositories, unchanged (10)

| Folder                                                    | Repository                                              | Branch                     |
| --------------------------------------------------------- | ------------------------------------------------------- | -------------------------- |
| `external/arm/arm-cmsis-core`, `arm-cmsis-rtos-validator` | `xpack-3rd-party/arm-cmsis-{core,rtos-validator}-xpack` | `xpack-development`        |
| `external/chan/chan-fatfs`                                | `xpack-3rd-party/chan-fatfs-xpack`                      | `xpack-development`        |
| `external/libucontext/libucontext`                        | `xpack-3rd-party/libucontext-xpack`                     | `xpack-development`        |
| `external/raspberrypi/pico-sdk`                           | `xpack-3rd-party/raspberrypi-pico-sdk-xpack`            | `xpack-development`        |
| `external/segger/segger-rtt`, `segger-system-view`        | `xpack-3rd-party/segger-{rtt,system-view}-xpack`        | `xpack-development`        |
| `3rd-party/lwip/lwip`                                     | `lwip-tcpip/lwip` (the lwIP project)                    | a pinned commit, no branch |
| `helpers/top`                                             | `xpack/npm-packages-helper`                             | `master`                   |
| `helpers/website`                                         | `xpack/docusaurus-template-liquid`                      | `master`                   |

All at the commit upstream's suite records, except lwIP, which upstream's
suite does not have: the SMP suite adds it for the Wi-Fi and Ethernet tests.

### 1.5 In short

| Kind                        | How many | Changed by the SMP work | Follows upstream                                                     |
| --------------------------- | -------- | ----------------------- | -------------------------------------------------------------------- |
| SMP forks                   | 7        | yes                     | the suite by merging; the six code forks only when merged one by one |
| SMP device packages         | 6        | yes (their own)         | nothing to follow                                                    |
| upstream µOS++, third-party | 19       | no                      | the commits upstream's suite records                                 |

To see it for yourself: `git config -f .gitmodules --get-regexp url` lists
every submodule's repository, and `git submodule status` the recorded commits.

All the tests live in `rtos/tests`. A test configuration is named
`<platform>-cmake-<toolchain>-<debug|release>` (for example
`aarch64-rpi4b-cmake-gcc-debug`) and builds in
`rtos/tests/build/<configuration>/`.

## 2. Prerequisites

### 2.1 For every test (native and QEMU)

| Tool                   | Version                                            | Check            |
| ---------------------- | -------------------------------------------------- | ---------------- |
| Git                    | any recent                                         | `git --version`  |
| Node.js and npm        | Node.js ≥ 20                                       | `node --version` |
| xpm                    | **0.23.3** or later (0.23.2 fails in `xpm link`)   | `xpm --version`  |
| a native GCC and clang | for the `synthetic-posix-cmake-sys` configurations | `gcc --version`  |

The native (synthetic POSIX) tests run on GNU/Linux. On macOS they build and
start, but the SMP tests fail (the secondary CPUs never run a thread); the CI
runs them on macOS as non-blocking jobs; see `MACOS-NATIVE-TESTS.md`. Install
xpm with `npm install -g xpm@latest`. Everything else (CMake, Ninja, the cross
toolchains, QEMU, the xPack OpenOCD) is installed per configuration by
`xpm install` (section 4), into `~/.local/xPacks` (`~/Library/xPacks` on macOS).

### 2.2 For the hardware tests only

| Need                                              | For                                                                                        |
| ------------------------------------------------- | ------------------------------------------------------------------------------------------ |
| Python 3                                          | the host scripts of the USB and network tests                                              |
| `g++`, `make`, `libusb-1.0` (development package) | building the host tools of the Pi 4 B and Lyra USB tests, and the HID `kbd_forward`        |
| a serial terminal (`tio`, `picocom`)              | watching the boards' consoles; **you** open it, the tests never do                         |
| USB access to the probes without root             | udev rules for the probes in use (CMSIS-DAP, J-Link, ST-LINK, WCH-Link)                    |
| the probe of each board                           | section 8                                                                                  |
| `xfel`                                            | the MangoPi MQ-Pro only                                                                    |
| the Raspberry Pi OpenOCD fork                     | the RISC-V Pico 2 boards only (8.7)                                                        |
| the WCH OpenOCD fork                              | the CH32V307 only (8.10)                                                                   |
| Espressif's OpenOCD (`openocd-esp32`)             | the ESP32-C6 only (8.12)                                                                   |
| the Wi-Fi firmware files                          | the VisionFive 2 Lite and MangoPi Wi-Fi tests only (8.8, 8.9)                              |
| an access point's SSID and passphrase             | the Wi-Fi tests only; given at configure time (the ESP32-C6: in a header), never committed |

## 3. Clone

There are two ways to get the suite. **Use the first one**; the second exists
only to understand or rebuild the SMP changes.

|                       | 3: clone `dan-maio`'s suite (the normal way)        | 3.1: clone upstream's suite, then adapt it                                      |
| --------------------- | --------------------------------------------------- | ------------------------------------------------------------------------------- |
| Clone from            | `dan-maio/micro-os-plus-iii-suite`, branch `smp`    | `micro-os-plus/micro-os-plus-iii-suite`, branch `development`                   |
| Commands              | one `git clone`                                     | the clone, then about 15 commands                                               |
| What has to be done   | nothing: `.gitmodules` already points to `dan-maio` | replace 6 submodules, add 7, set each SMP submodule to the commit `smp` records |
| Result                | the published `smp`, exactly                        | the same suite, once the commits are set by hand                                |
| Use it for            | everyday work and all the tests                     | seeing exactly what the SMP work changes; rebuilding `smp` if it were lost      |
| Upstream's later work | merged into `smp` (section 3.2)                     | the same                                                                        |

The normal way:

```sh
cd ~/Work_SMP                     # any parent folder
git clone -b smp --recurse-submodules \
  https://github.com/dan-maio/micro-os-plus-iii-suite.git
cd micro-os-plus-iii-suite
```

The fork follows upstream's **`development`** branch: the fork's `development`
mirrors upstream's, and `smp` takes upstream's changes by merging upstream's
`development`. Optionally, keep upstream's suite as a second remote, and a local
`development` that follows it:

```sh
git remote add upstream https://github.com/micro-os-plus/micro-os-plus-iii-suite.git
git fetch upstream
git branch --track development origin/development
```

To take upstream's newer work into `smp`, follow the working procedure of
section 3.2.

Check that every submodule is at the recorded commit (no `+` or `-` in front):

```sh
git submodule status
```

### 3.1 The same suite, built from upstream's suite

**Not needed to use the suite** (that is section 3). This is the other way: start
from upstream's suite and turn it into the SMP suite by hand. It shows exactly
what the SMP work changes, and rebuilds `smp` if the fork were ever lost. The
changes are: the kernel (`rtos`) and the five architecture ports replaced by the
`dan-maio` forks, the six SMP device packages and lwIP added (section 1 has the
full list). In an empty folder:

```sh
git clone -b development --recurse-submodules \
  https://github.com/micro-os-plus/micro-os-plus-iii-suite.git
cd micro-os-plus-iii-suite
git switch -c smp

# replace the kernel and the five ports with the SMP ones
replace_sm() {  # path url branch
  git rm -q -f "$1" && rm -rf ".git/modules/$1" &&
    git submodule add -q -b "$3" "$2" "$1"
}
replace_sm rtos https://github.com/dan-maio/micro-os-plus-iii.git smp-2026-11-27
for p in cortexm:cortexm synthetic-posix:posix-arch aarch32:aarch32 \
         aarch64:aarch64 riscv:riscv; do
  replace_sm "targets/architectures/${p%%:*}" \
    "https://github.com/dan-maio/micro-os-plus-iii-${p##*:}.git" smp
done

# add the six SMP device packages, and lwIP at its release tag
for d in bcm283x esp32 rk3506 rp2xxx stm32f4 storage; do
  git submodule add -q -b smp \
    "https://github.com/dan-maio/micro-os-plus-iii-devices-$d.git" \
    "targets/devices/$d"
done
git submodule add -q https://github.com/lwip-tcpip/lwip.git 3rd-party/lwip/lwip
git -C 3rd-party/lwip/lwip checkout -q STABLE-2_2_1_RELEASE
git add 3rd-party/lwip/lwip       # record the tag's commit, not lwIP's master
```

With upstream's `package.json` of 2026-12-09 or later, nothing else is needed:
its `xpm-link-submodules` action is one line
(`foreach-submodule.mjs --has-property=xpack -- xpm link`) that links every
submodule with an `xpack` section, the six SMP device packages included. Only
with an older upstream, whose action is a list of `xpm link -C` lines, add the
six lines `"xpm link -C targets/devices/<name>"` (`bcm283x`, `esp32`,
`rk3506`, `rp2xxx`, `stm32f4`, `storage`). Then continue with section 4. To get exactly
the published `smp`, set each SMP submodule to the commit `smp` records
(`git submodule status` in a clone of it, then `git -C <path> checkout <commit>`
and `git add <path>`).

Without the `git add`, a later `git submodule update` puts lwIP back on the
commit recorded when it was added (lwIP's `master`). Run on 2026-12-05 in `/tmp`
(then from upstream's `master`, `a887105`, when the suite had 18 submodules;
it has 30 since): all 18 submodules at the commits of the published `smp`, the setup of section 4 and `check-links` passed; the
configurations tested (native, every QEMU Cortex-M platform, AArch32, and the
Zero 2 W under AArch64) all passed, except the two known intermittent QEMU
failures (`TODO.md` items 5 and 6). The run was stopped before the other AArch64
boards and RISC-V, to integrate upstream's `development` instead.

### 3.2 The working procedure: update from upstream, then test

Every working session starts the same way, in this order:

1. **Update the fork from upstream's `development`.** The fork's `development`
   mirrors upstream's (a fast-forward; GitHub's "Sync fork" does the same):

   ```sh
   git fetch upstream
   git push origin upstream/development:refs/heads/development
   ```

2. **Merge it into `smp`, in the local clone:**

   ```sh
   git switch smp
   git pull --ff-only origin smp
   git merge upstream/development
   ```

   The conflicts, when there are any, are in `.gitmodules`, `package.json`,
   `README.md`, `.claude/project.md`, and the `rtos` and port pointers: take
   upstream's version of its four files, put the SMP entries back into
   `.gitmodules`, and keep the SMP kernel and ports. The commands are block B of
   `SMP-SUITE-FROM-UPSTREAM.md` section 7.1, used for the merge of 2026-12-09.
   The script `./smp-merge-upstream.sh` runs them, never commits, and ends
   with three checks (no conflict left, every SMP entry of `.gitmodules` kept,
   every submodule at its recorded commit); use it in place of
   `git merge upstream/development`. It was used for the merge of 2026-12-13,
   after `esp32` was added to its list of device packages (without it, the
   merge drops the `targets/devices/esp32` entry from `.gitmodules`), and for
   the merge of 2026-12-19 (upstream's `39a29c9`). That merge moved the
   third-party submodules from `3rd-party/` to `external/` (lwIP stays in
   `3rd-party/lwip/lwip`) and renamed their CMake targets; the script stops
   with an unresolved `package-lock.json` when upstream changed its npm
   dependencies: take upstream's lock (`git checkout upstream/development --
package-lock.json` and `git add package-lock.json`), then `npm install`
   updates it. Upstream also changed `xpm-link-submodules` to select
   submodules with an `xpm-link` action; the SMP submodules do not define it,
   so the SMP root `package.json` keeps `foreach-submodule.mjs
--has-property=xpack -- xpm link`, which links every submodule with an
   `xpack` section. The SMP `rtos/tests` CMake files and dependency versions
   were adapted to the renamed targets (section 5).

   With git 2.56.1, `git merge` may stop at once with
   `fatal: invalid commit position. commit-graph is likely corrupt`, even in a
   fresh clone and with `git commit-graph verify` clean in every repository.
   Turn the commit-graph off for the session and run the merge again:

   ```sh
   export GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=core.commitGraph GIT_CONFIG_VALUE_0=false
   ```

3. **Bring every submodule in, recursively, in the local folder** (the kernel,
   the ports, the devices, and whatever upstream added):

   ```sh
   git submodule sync --recursive
   git submodule update --init --recursive
   git submodule status              # no + or - in front
   ```

   `rtos`, the ports and the SMP devices stay on their SMP branches
   (`smp-2026-11-27` for `rtos`, `smp` for the others).

4. **Verify the configuration, build and test system, and update it if needed:**

   ```sh
   npm install
   npm --prefix rtos/tests install
   xpm run xpm-link-submodules       # registers new submodules too
   cd rtos/tests
   xpm install
   xpm run install-latest
   xpm run link-dependencies-latest
   xpm run check-groups
   xpm run check-links
   ```

   If upstream changed something the SMP build depends on (a new submodule to
   link, a changed action in `package.json`, a moved package), fix it here,
   before testing.

   Every change to the JSON files, to xCDL and to xpm follows upstream's
   philosophy and implementation: extend upstream's existing actions and lists
   rather than adding new mechanisms; edit only the sources (`package.json`,
   `xcdl-package.jsonc`) and regenerate the generated files with upstream's
   actions (`xpm run xcdl-export` for `CMakeLists.txt` and `meson.build`), never
   by hand; and format with upstream's scripts.

5. **Run the tests** (section 5): at least the native and every QEMU platform
   (`xpm run test-latest`; a known intermittent QEMU failure is rerun, `TODO.md`
   item 5). `test-latest` stops at the first failing configuration:
   continue as section 5 says, with the pair actions or with `setup`, `build`
   and `test` for each configuration left, never `build` alone on a folder
   that was not set up.

6. **Only then commit** the merge (and any fixes, in their own commits), then
   `update submodules` if a submodule moved, and push `smp`.

## 4. One-time setup

All from the suite's root.

```sh
npm install                       # the suite's own tools
npm --prefix rtos/tests install   # the tests' tools
xpm run xpm-link-submodules       # register every submodule with xpm link
```

`xpm-link-submodules` makes **this** checkout the active suite on the machine:
xpm's link registrations are machine-wide, and one suite is active at a time.
Run it again whenever you come back from another checkout.

Then install and link the configurations you need, in `rtos/tests`:

```sh
cd rtos/tests
xpm install                       # the tests project itself
xpm run install-ci                # the tools of the CI group (section 5)
xpm run link-dependencies-ci      # link the ports and device packages into it
xpm run check-groups              # every group names existing configurations
xpm run check-links               # every link points into this suite or the store
```

For other groups, replace `-ci` with `-selected`, `-latest`, `-all` or
`-boards`; for one configuration, see section 6. `check-links` must end with
`check-links: all links point into <this suite> or into the store`.

**Do not delete a build folder to clean it**: it also holds the configuration's
tools and its CMake cache with your `-D` settings. Use
`xpm run clean --config <C>`. If one was deleted, run `install` and
`link-dependencies` for it again.

## 5. Native and QEMU tests

From `rtos/tests`. Each group runs `setup`, `build` and `test` for the debug and
then the release configuration of each member, and stops at the first failure.
No group runs a hardware case.

| Command                 | Configurations                                                                  | Duration (indicative) |
| ----------------------- | ------------------------------------------------------------------------------- | --------------------- |
| `xpm run test`          | `synthetic-posix-cmake-sys` (the system compiler)                               | minutes               |
| `xpm run test-ci`       | native GCC and clang, QEMU Cortex-M0, M3, M7F, 2×Cortex-M33 (as GitHub Actions) | about 20 minutes      |
| `xpm run test-selected` | native GCC and clang, QEMU Cortex-M0, M7F, 2×Cortex-M33                         | less                  |
| `xpm run test-latest`   | native, and every emulated platform                                             | about an hour         |
| `xpm run test-all`      | native with GCC 11–14 and clang 16–19, and every emulated platform              | hours                 |

Install and link a group first (section 4, with its name). For example, the full
emulated set:

```sh
xpm run install-latest
xpm run link-dependencies-latest
xpm run test-latest
```

The emulated platforms are `qemu-cortex-m0`, `m3`, `m4f`, `m7f`, `2xcortex-m33`,
`pico2-1cpu`, `cortexm-pico`, `cortexm-pico2`, `cortexm-pico2-rp2350b-psram`,
`aarch32-rpi-zero-2w`, `aarch32-rpi3b`, `aarch64-rpi-zero-2w`, `aarch64-rpi3b`,
`aarch64-rpi4b`, `qemu-riscv32` and `qemu-riscv64`.

A passing configuration ends with
`100% tests passed, 0 tests failed out of <n>`. For reference, on 2026-12-04
`test-ci` gave 20 tests for each native configuration, 3 for each Cortex-M QEMU
and 4 for each 2×Cortex-M33 one, all passing; `aarch64-rpi4b-cmake-gcc-debug`
under QEMU gave 29 passed and 3 skipped (the Ethernet and USB tests report SKIP
under QEMU).

On 2026-12-05 the commands of sections 3 to 5, run in a fresh clone of `smp`
(`0343086`) in `/tmp`, worked as written, and all 36 configurations of
`test-latest` passed (5 of them on a rerun): native 20 tests each; Cortex-M0,
M3, M4F and M7F 3; 2×Cortex-M33 and `pico2-1cpu` 4; `cortexm-pico` and
`cortexm-pico2` 6; `cortexm-pico2-rp2350b-psram` 3; the Zero 2 W 26 (AArch32 and
AArch64); the Pi 3 B 24 (AArch32 and AArch64); the Pi 4 B 32; RISC-V 32 and 64
bits 17. Since 2026-12-13 `aarch64-rpi3b` has 26 (its two Ethernet tests,
section 8.3), and since 2027-01-01 RISC-V 32 and 64 bits 18 (`smp-clock-test`,
section 13.10). `test-latest` stops at the first failing configuration. The two known
intermittent QEMU failures (`TODO.md` items 5 and 6) failed 4 tests in 3
configurations, on the Pi 3 B and the Zero 2 W, and stopped `test-latest` at
`aarch32-rpi3b`; in that case rerun the configuration with its pair action (for
example `xpm run test-aarch32-rpi3b-cmake-gcc`, which runs debug, then release),
then run the pair actions of the platforms that `test-latest` did not reach, in
the order of the list above.

On 2026-12-09, after the merge of upstream's `development` (`b672fc4`), a fresh
clone in `/tmp` passed all 36 configurations of `test-latest` at the first try:
482 tests, 0 failed (the network and USB tests are skipped under QEMU), in 77
minutes, with the same counts as above. The GitHub CI passed on GNU/Linux x64
and Arm (12 configurations each); the macOS jobs, non-blocking, failed 9 of the
14 native tests, as before (`MACOS-NATIVE-TESTS.md`).

Later the same day, after the former action names were removed from `rtos/tests`
(kernel `0f3054af`, documents `f80a5e11`; suite `b6cad90`), the whole procedure
of sections 3 to 5 ran again in `~/Work_SMP` (`xpm-link-submodules`,
`install-latest`, `link-dependencies-latest`, `check-groups`, `check-links`,
`test-latest`): all 36 configurations passed at the first try, 482 tests, 0
failed, in 57 minutes (the build folders existed), with the same counts. The new
family action `test-qemu-cortex-cmake-all` passed alone too (8 configurations, 3
tests each). The CI run of `b6cad90` passed on GNU/Linux x64 and Arm; both macOS
jobs, non-blocking, stopped at native clang Debug with 5 of 14 passed,
unchanged.

A second full run in `~/Work_SMP` the same afternoon (suite `3818c54`, nothing
changed in the code) hit the three known intermittent failures of `TODO.md`:
`test-latest` stopped at native clang Release (item 7, passed on a rerun); the
pair actions of the remaining platforms, run in order as described above, then
failed one test on `aarch64-rpi4b` debug (the validator, item 6, passed in 2
reruns) and one on `aarch64-rpi3b` release (`smp-pipeline-test-qemu` timed out,
item 5). All the other configurations passed. The Pi 3 B pipeline test, run 10
times alone, hung in 3: expect to rerun it.

On 2026-12-13, after the merge of upstream's `development` (`cae61f0`) in a
fresh clone of `smp` in `~/Work_SMP` (with `./smp-merge-upstream.sh`, section
3.2), the setup of section 3.2 step 4 and `check-links` passed, and all 36
configurations passed, 482 tests, with the same counts as above. The first pass
had three known intermittent QEMU failures, each passed when rerun alone:
`aarch32-rpi3b` debug, the validator (59 of 60 checks, item 6) and
`smp-pipeline-test-qemu` (the timer stall, item 5); `aarch64-rpi4b` debug, the
validator (58 of 60, item 6). `test-latest` stopped at `aarch32-rpi3b`; the
remaining 11 configurations were then run one at a time, each with
`xpm run setup`, `build` and `test --config <C>`. The native system-compiler
configuration (`synthetic-posix-cmake-sys`, GCC 16.2.1), which is not in
`test-latest`, passed 20 of 20 in debug and release.

On 2026-12-19, after merging upstream's `development` (`39a29c9`) into a fresh
clone of `smp` in `/tmp`, the setup of section 3.2 step 4 passed
(`check-groups`, `check-links`), and all 36 configurations of `test-latest`
passed at the first try: 486 tests, 0 failed, 0 retries. The third-party
xPacks now come from `external/`, with renamed CMake targets and split
`libucontext` components; the SMP `rtos/tests` CMake files and dependency
versions were adapted accordingly.

Running `xpm run build --config <C>` on a build folder that `setup` never
configured lets CMake pick the system compiler and write it into the cache; the
configuration then fails with `This platform must be built with the pinned xPack
… but found /usr/bin/cc`, and keeps failing, because the compiler is cached.
Remove only the cache, keep the folder (it holds the pinned tools), and run
`setup` again:

```sh
rm -rf build/<C>/CMakeCache.txt build/<C>/CMakeFiles
xpm run setup --config <C>
```

## 6. One configuration, step by step

From `rtos/tests`, with `C` the configuration:

```sh
C=aarch64-rpi4b-cmake-gcc-debug
xpm run install           --config $C   # its pinned tools (once)
xpm run link-dependencies --config $C   # its ports and device packages (once)
xpm run setup             --config $C   # CMake configure
xpm run build             --config $C   # build (reconfigures first)
xpm run test              --config $C   # the QEMU and host cases, no board
xpm run test-hwd          --config $C   # the board cases (section 7)
```

Inside the build folder, CTest selects single cases. Every case is named
`<platform>-<test>-<variant>`, the variant being `-host`, `-qemu` or `-hwd`,
which are also the labels:

```sh
ctest --test-dir build/$C -N                         # list the cases
ctest --test-dir build/$C -L qemu                    # all QEMU cases
ctest --test-dir build/$C -L hwd -V                  # all board cases
ctest --test-dir build/$C -R '^aarch64-rpi4b-smp_test0-qemu$' -V   # one case
ctest --test-dir build/$C --rerun-failed -V          # only what failed
```

Anchor a name with `^…$`: `-R` is a regular expression. When a build failed,
delete the stale image before rerunning the test, or CTest runs the old one.

## 7. Hardware tests: what is common

### 7.1 Before each board

1. Connect the board's probe and power the board; prepare the board as its
   section in 8 says (SD card, boot mode, cables).
2. Open the board's console in **your** terminal, by its stable name:
   `tio /dev/serial/by-id/<the adapter>`. No test opens it; a host script that
   reads the console itself needs the terminal closed.
3. Only **one** board on a given kind of probe at a time, unless the probe is
   selected by serial number (`UOS_HW_ADAPTER_SERIAL=<serial>`). Boards with
   their own probes, each selected so, can run at the same time.
4. Before the USB tests of a board, unplug the USB data cable of any other board
   that ran a USB test: its device (`cafe:4013`) can stay on the bus after the
   test, and the PC program may open that one.
5. Configure, build and list:

   ```sh
   cd rtos/tests
   C=<platform>-cmake-gcc-debug
   xpm run install           --config $C
   xpm run link-dependencies --config $C   # boards are not in -latest
   xpm run setup             --config $C   # add the -D settings of section 8 here
   xpm run build             --config $C
   ctest --test-dir build/$C -N -L hwd
   ```

6. Run: `ctest --test-dir build/$C -L hwd -V` (or
   `xpm run test-hwd --config $C`).

A `-D` setting is given by configuring the build folder once, after which it
stays in its CMake cache:

```sh
cmake -S . -B build/$C -D <NAME>=<value> [-D …]
xpm run build --config $C
```

### 7.2 How a board case runs

CTest starts OpenOCD (or `xfel` on the MangoPi) with the board's configuration
in `platforms/<platform>/`; it loads the image, the test runs, and its
`RESULT: PASS` or `RESULT: FAIL` line is the verdict. The AArch boards first run
a `-hwd-reset` fixture (the Pi's watchdog, the RK3506's global reset), retried
three times: if it cannot reach and drive the board, the test is not run.

### 7.3 Tests that need the PC

Some tests need a program on the PC during the run.

- **Started by CTest** (nothing to do): the RISC-V USB tests and the RAM-disk
  tests of the VisionFive 2 Lite and MangoPi (`cmake/uos-hwd-host.py` starts the
  host script once the board's USB device appears, or finds the board on the LAN
  by its beacon). The USB CDC test's host script opens the new `/dev/ttyACM<n>`
  at once; if another program has just opened it (most likely ModemManager,
  which probes every new `ttyACM` device), it fails with `[Errno 11] Resource
temporarily unavailable` and the test fails on the PC side (`RESULT: FAIL
(host side, exit 2)`) while the board waits. Rerun the test alone
  (`TODO.md` item 9).
  The board goes on waiting until the test's time limit; to end it sooner, run
  the same script by hand (`python3 platforms/riscv-pico2/usb-host.py cdc`): the
  case still counts as failed. Close any serial terminal that waits for a new
  `/dev/ttyACM<n>` (such as `tio`) before these tests, for the same reason.
- **Started by you**, from a second terminal while the test waits; each case is
  listed in its board's section. Run the Python scripts as `python3 <script>`
  (not `python3 -I`: they import a module from their own folder).

### 7.4 Probes and settings

| Setting                            | Kind        | Meaning                                                                    |
| ---------------------------------- | ----------- | -------------------------------------------------------------------------- |
| `PROBE`                            | environment | the Pi Zero 2 W and Pi 3 B probe: `jlink` (default), `olimex`, `cmsis-dap` |
| `UOS_HW_ADAPTER_SERIAL`            | environment | which probe, by serial number, when several are connected                  |
| `UOS_HW_ADAPTER_KHZ`               | environment | the JTAG/SWD clock; lower it for long wires                                |
| `UOS_VF2_PROBE`                    | `-D`        | the VisionFive 2 Lite probe: `daplink` (default) or `picoprobe`            |
| `UOS_RISCV_PICO_OPENOCD`           | `-D`        | the Raspberry Pi OpenOCD, for the RISC-V Pico 2 boards                     |
| `UOS_RISCV_WCH_OPENOCD`            | `-D`        | the WCH OpenOCD, for the CH32V307                                          |
| `UOS_ESP_OPENOCD`                  | `-D`        | Espressif's OpenOCD, for the ESP32-C6 (default: under `~/.espressif`)      |
| `WIFI_TEST_SSID`, `WIFI_TEST_PASS` | `-D`        | the access point, for the Wi-Fi tests                                      |
| `UOS_MQPRO_RESET`                  | environment | `1`: `xfel reset` after a MangoPi test (normally not)                      |

## 8. Hardware tests, board by board

The counts are the hardware tests that passed on 2026-12-03, debug builds. `<C>`
is the board's `-cmake-gcc-debug` configuration; every command is run from
`rtos/tests`.

### 8.1 Raspberry Pi 4 B (`aarch64-rpi4b`, 24 tests)

- **Board:** its SD card boots the µOS++ JTAG-enabled firmware; Ethernet cable
  to the LAN; the USB-C port to the PC for `usb_big_test`.
- **Probe:** CMSIS-DAP (a Pico running the debug probe firmware);
  `UOS_HW_ADAPTER_KHZ=10000` to `15000` if the load is unreliable.
- **Run:** `ctest --test-dir build/<C> -L hwd -V`.
- **By you, during the run:**
  - `eth-tcp-server`: when the console shows `TCP server ready`, run
    `python3 platforms/aarch64-rpi4b/tests/eth-tcp-server/eth-tcp-host.py <the board's address>`;
  - `usb_big_test`: build once with
    `make -C platforms/aarch64-rpi4b/tests/usb_big_test/host`, then run
    `platforms/aarch64-rpi4b/tests/usb_big_test/host/usb_test_host --big` when
    the test waits for the PC.
- **The board's address without its console:** `eth-tcp-server` prints it only
  on the UART console. When your terminal holds the console, find it on the
  LAN while the test starts: ping every address of the subnet once, then look
  for a Raspberry Pi MAC (`dc:a6:32`, `e4:5f:01`, `d8:3a:dd`, `2c:cf:67`,
  `88:a2:9e`, `b8:27:eb`, `28:cd:c1`; or
  `02:52:50:49:34:42`, the test's own address when the firmware gives none):

  ```sh
  for i in $(seq 1 254); do ping -c1 -W1 192.168.1.$i >/dev/null & done; wait
  ip neigh | grep -iE 'dc:a6:32|e4:5f:01|d8:3a:dd|2c:cf:67|88:a2:9e|b8:27:eb|28:cd:c1|02:52:50:49:34:42'
  ```

  The test waits 60 s for the client after it is ready.

- 2026-12-13, in the suite after the merge of upstream's `cae61f0`, debug
  build: 22 of 22. `usb_big_test` with `usb_test_host --big 8388608` started
  when `1d6b:0104` appeared (8 MiB, echo identical, CRC checked on the SD
  card); `eth-tcp-server` on a rerun, the client started once the board's
  address was found on the LAN as above; every reset fixture passed.
- 2026-12-23, in the suite at `ad45f8a` (upstream `39a29c9`), debug build: 22
  of 22 at the first try, every reset fixture included. The 20 cases that need
  nothing from the PC in one run (`ctest -L hwd -E 'eth-tcp-server|usb_big_test'`,
  11 min); then `usb_big_test` with `output/usb_test_host --big 8388608` once
  `1d6b:0104` appeared (8 MiB, echo identical), and `eth-tcp-server` with the
  client given the board's address (CRC-32 `15aff1b5`, about 65 Mbit/s each
  way). The board's address is the one the LAN gives it, found as above; with a
  wrong address the test ends `RESULT: FAIL (no TCP client connected)`.
- 2026-12-25, on the `smp-development-8.1` branches (section 13; suite
  `23df638`, kernel `1f9ef2d7`), debug build: 22 of 22 at the first try, every
  reset fixture included. The 20 cases that need nothing from the PC in one run
  (11 min); then `usb_big_test` with `usb_test_host --big 8388608` once
  `1d6b:0104` appeared (8 MiB, echo identical, stored on the SD card), and
  `eth-tcp-server` with the client given the address found on the LAN as above
  (CRC-32 `15aff1b5`, 65.4 Mbit/s each way).
- **The tutor** (`rtos/tests/platforms/aarch64-rpi4b/tests/tutor`, 21 lessons,
  each for one and for four CPUs) adds 42 cases, `tutor-NN-name-Ncpu`, that
  `-L hwd` selects too; `-E 'tutor-'` leaves them out. All but lessons 19 and 21
  need nothing from the PC:

  ```sh
  ctest --test-dir build/<C> -V -R 'tutor-.*-hwd$' -E 'tutor-(19|21)-'
  ```

  Lesson 19 (USB) and lesson 21 (Ethernet) have a script that starts the case
  and its program on the PC, once per version (`1cpu`, `4cpu`):
  `platforms/aarch64-rpi4b/tests/tutor/19-capstone/run.sh 4cpu` and
  `.../21-network/run.sh 4cpu`. Lesson 21 reports the board's address through
  the probe, so there is no need to look for it on the LAN.

- 2026-12-31, the tutor, on the `smp-development-8.1` branches (suite `909f35c`,
  kernel `cd6e8f94`, AArch64 port `fa172e7`; run before they were committed),
  debug build: 42 of 42. Lesson 19 with its 512 KiB file over USB (echo
  identical, stored on the SD card), lesson 21 with four clients and a silent
  one (100 of 100 answers right, round trip 1.8 ms at the median). Lessons 05 to
  07 and 09 to 13 were run again after their last edits: 16 of 16. The 22 tests
  above were not repeated on the board.
- 2026-12-31, on the `smp-development-8.1` branches with the upstream updates of
  section 13.7 merged, debug build (run before the merges were committed): the
  tutor 42 of 42, lessons 19 (512 KiB over USB, read back identical) and 21 (100
  of 100 answers right, round trip 1.8 to 1.9 ms at the median) included; the
  first load of lesson 19 for four CPUs broke the debug link (`Invalid ACK`),
  and the case passed after a reset of the board. Of the 22 tests above, 20 of
  20; `usb_big_test` and `eth-tcp-server` were not run.
- 2026-12-31, on the `smp-development-8.1` branches (kernel `c54ae076`, ports `56ca57b` and `ab34bbe`, section 13.8), debug
  build: 21 of 21 at the first try, `smp-wake-test` and `smp-cpu-online-test`
  included; the validator passed a second time as well. The USB and Ethernet
  tests and the tutor were not run.
- 2026-12-31, the same sources, a second and complete run, debug build: 66 of 66
  at the first try, every reset fixture included. The 60 cases that need nothing
  from the PC in one run (21 min; 38 of them the tutor's); then `usb_big_test`
  (8 MiB, echo identical), `eth-tcp-server` (CRC-32 `15aff1b5`, 71.9 Mbit/s each
  way), lesson 19 (512 KiB over USB, read back identical) and lesson 21 (100 of
  100 answers right, round trip 1.8 ms at the median), the lessons for one and
  for four CPUs.
- 2027-01-01, with the six patches of section 13.9 (kernel `48298a25`), debug build: 66 of 66, the tutor included. The probe was unplugged by
  mistake in the middle of the run; `smp-wake-test`, which it interrupted, and the
  cases after it passed once it was back.
- More: `rtos/maintenance/docs/tests/RPI4B-TESTS-HOWTO.md`, `RPI4B-HARDWARE-STEPS.md`.

### 8.2 Raspberry Pi Zero 2 W, AArch32 and AArch64 (20 tests each)

- **Board:** the SD card's `config.txt` must boot the port's width
  (`arm_64bit=0` for `aarch32-rpi-zero-2w`, `arm_64bit=1` for
  `aarch64-rpi-zero-2w`); the data USB port to the PC for `usb_test`.
- **Probe:** `export PROBE=cmsis-dap` (or `olimex`, `jlink`). Keep the probe on
  a reliable USB port: a flaky link makes the reset fixture fail.
- **Configure** with the access point, for the Wi-Fi tests:

  ```sh
  cmake -S . -B build/<C> -D WIFI_TEST_SSID='<ssid>' -D WIFI_TEST_PASS='<passphrase>'
  xpm run build --config <C>
  ```

- **Run:** `PROBE=cmsis-dap ctest --test-dir build/<C> -L hwd -V`.
- **By you:** `usb_test`:
  `python3 platforms/<platform>/tests/usb_test/send_file.py`; `wifi-tcp-server`:
  `python3 platforms/<platform>/tests/wifi-tcp-server/wifi-tcp-host.py`.
- The Wi-Fi settings can come from the ESP32-C6's git-ignored credentials file
  (section 8.12), so that they never appear in a command; then configure with
  `setup` (a bare `cmake` with the build folder's tools first on the `PATH`
  failed in CMake's `FindPython`):

  ```sh
  F=platforms/riscv-esp32c6-weact/tests/wifi-scan/wifi-credentials.h
  S=$(sed -n 's/^#define WIFI_SSID *"\(.*\)"/\1/p' $F)
  P=$(sed -n 's/^#define WIFI_PASSWORD *"\(.*\)"/\1/p' $F)
  cmake -S . -B build/<C> -D WIFI_TEST_SSID="$S" -D WIFI_TEST_PASS="$P"
  unset S P
  xpm run setup --config <C> && xpm run build --config <C>
  ```

- **Finding the board for `wifi-tcp-server`** without its console: as in
  section 8.1; the Zero 2 W's Wi-Fi uses the Raspberry Pi prefix `88:a2:9e`.
- 2026-12-13, `aarch32-rpi-zero-2w`, in the suite after the merge of
  upstream's `cae61f0`, debug build, `PROBE=cmsis-dap`: 18 of 18 at the first
  try (36 CTest cases with the reset fixtures). `usb_test` with
  `send_file.py <file> --get --terminate` started when `1d6b:0104` appeared
  (64 KiB, read back identical); `wifi-tcp-server` with `wifi-tcp-host.py`
  (256 KiB echoed, stream on the SD card).
- 2026-12-25, `aarch32-rpi-zero-2w`, on the `smp-development-8.1` branches
  (section 13; suite `35044d5`, kernel `1f9ef2d7`), debug build,
  `PROBE=cmsis-dap`: 18 of 18, every reset fixture included. The 16 cases that
  need nothing from the PC in one run, then `usb_test` with
  `send_file.py <file> --get --terminate` once `1d6b:0104` appeared (64 KiB,
  read back identical) and `wifi-tcp-server` with `wifi-tcp-host.py` given the
  address found on the LAN (256 KiB echoed, 11.4 Mbit/s each way, stream on
  the SD card). The first attempts did not reach the board: the JTAG chain
  read `all ones`, then `all zeroes`, at every adapter speed, until the probe's
  wiring was corrected; after that the chain answered (`0x4ba00477`) within
  about a minute, and every case passed at the first try.
- 2026-12-25, `aarch64-rpi-zero-2w` (the card's `config.txt` with
  `arm_64bit=1`), on the `smp-development-8.1` branches (suite `a49f0be`,
  kernel `1f9ef2d7`), debug build, `PROBE=cmsis-dap`: 18 of 18 at the first
  try, every reset fixture included; `usb_test` (64 KiB, read back identical)
  and `wifi-tcp-server` (256 KiB echoed, 10.9 Mbit/s each way) with their host
  apps, as for AArch32. The existing build folder (from the QEMU runs) took the
  Wi-Fi settings from the bare `cmake` directly.
- 2026-12-31, `aarch64-rpi-zero-2w`, on the `smp-development-8.1` branches with
  the AArch64 port that builds for one CPU too (`fa172e7`, run before it was
  committed), debug build, `PROBE=cmsis-dap`: 15 of 15, all but `usb_test` and
  the two Wi-Fi tests, which were not run. The JTAG link broke twice, each time
  while an image was being loaded (`Invalid ACK`, later `all ones` or
  `all zeroes`, at every adapter speed tried), and came back after the board was
  reset, the second time only after several minutes; the cases it interrupted
  passed when repeated. The last 12 ran in one go with
  `UOS_HW_ADAPTER_KHZ=4000`.
- 2026-12-31, `aarch64-rpi-zero-2w`, on the `smp-development-8.1` branches with
  the upstream updates of section 13.7 merged, debug build, `PROBE=cmsis-dap`:
  15 of 15, again without `usb_test` and the two Wi-Fi tests.
- 2026-12-31, AArch64 and then AArch32, on the `smp-development-8.1` branches
  (kernel `c54ae076`, ports `56ca57b` and `ab34bbe`, section 13.8), debug builds, `PROBE=cmsis-dap`: 17 of 17 each, at the first
  try, `smp-wake-test` and `smp-cpu-online-test` included; the validator passed 3
  of 3 on each. `usb_test` and the two Wi-Fi tests were not run.
- 2027-01-01, with the six patches of section 13.9 (kernel `48298a25`), debug builds, `PROBE=cmsis-dap`: AArch32 and then AArch64, 20 of
  20 each at the first try, every reset fixture included: the 17 cases that need
  nothing from the PC, `usb_test` (64 KiB, read back identical), `wifi-net` and
  `wifi-tcp-server` (256 KiB echoed identical; 7.8 Mbit/s each way in AArch32,
  6.2 in AArch64).
- More: `rtos/maintenance/docs/tests/RPI-ZERO-2W-HARDWARE-STEPS.md`.

### 8.3 Raspberry Pi 3 B (`aarch32-rpi3b` 17 tests, `aarch64-rpi3b` 19 tests)

As the Zero 2 W (8.2): same probes and SD-card rule (`arm_64bit=1` for
`aarch64-rpi3b`). No USB gadget test: the BCM2837's DWC2 port is wired to
the on-board LAN9514 hub, so `usb_test` is built for QEMU only.

`aarch64-rpi3b` has two Ethernet tests, as the Pi 4 B (8.1), on its own
`net/src/`: a polled DWC2 USB host, the SMSC LAN9514 driver (hub port 1,
`0424:ec00`) and the Pi 4 B's lwIP glue. They need a cable to a network
with DHCP (or `-D ETH_TEST_STATIC_IP=a.b.c.d/len` at configure time).

- `eth-net`: link, DHCP, a ping to the gateway, the log on the SD card.
- `eth-tcp-server`: a TCP echo server on port 7, waiting 60 s
  (`ETH_TCP_WAIT_S`) for the host client. The address is printed on the
  UART only; otherwise find the board by its MAC (`b8:27:eb:...`, from the
  firmware) with a ping sweep and `ip neigh`, then run
  `rtos/tests/platforms/aarch64-rpi3b/tests/eth-tcp-server/eth-tcp-host.py <address>`.
- Under QEMU, `eth-net` brings up the USB host and enumerates what it finds
  (QEMU's `raspi3b` has the DWC2 host but no LAN9514), then reports SKIP.
- The board's MAC address comes from the firmware through the mailbox, and
  needs the mailbox fix in `micro-os-plus-iii-devices-bcm283x` `b23ac6f`.
  Before it, a timed-out USB power-on call left its reply in the mailbox and
  the MAC query read it, so the board used the local address
  `02:52:50:49:33:42`.

- 2026-12-13, `aarch64-rpi3b`, in the suite after the merge of upstream's
  `cae61f0`, debug build, `PROBE=olimex` (Olimex ARM-USB-OCD, `15ba:0003`):
  15 of 15 at the first try (30 CTest cases with the reset fixtures), the
  first hardware run of the Pi 3 B after the migration. `aarch32-rpi3b` was
  not run on hardware.
- 2026-12-13, `aarch64-rpi3b`, debug build, `PROBE=olimex`, after the
  Ethernet tests were added (kernel `c2b17c75`, bcm283x `b23ac6f`): 17 of 17
  (34 CTest cases), `eth-tcp-server` served by `eth-tcp-host.py`
  (256 KiB echoed identical, 3 to 5.5 Mbit/s each way). QEMU:
  `aarch64-rpi3b` 26 of 26, `aarch32-rpi3b` 24 of 24.
- 2026-12-25, `aarch64-rpi3b`, on the `smp-development-8.1` branches
  (section 13; suite `3896ffd`, kernel `1f9ef2d7`), debug build,
  `PROBE=olimex`: 17 of 17 at the first try (34 CTest cases), every reset
  fixture included; `eth-tcp-server` served by `eth-tcp-host.py` given the
  address found by the firmware MAC (`b8:27:eb:…`; 256 KiB echoed identical,
  CRC-32 `15aff1b5`, 5.5 Mbit/s each way).
- 2026-12-25, `aarch32-rpi3b` (`arm_64bit=0`), the first hardware run of it,
  on the `smp-development-8.1` branches (suite `16850ec`, kernel `1f9ef2d7`),
  debug build, `PROBE=olimex`: **15 of 15**, `rtos-apis` after a power cycle.
  Run straight after another test (`mutex-stress`), without a power cycle,
  `rtos-apis` crashed: the board looped in nested Data Aborts and the JTAG
  link lost the cores. Traced with breakpoints on the abort vector: the first
  fault is in newlib's `strlen`, called by the first `trace::printf` of the
  start-up, because the end of the image (the last ~20 KiB, the end of
  `.rodata` and all of `.data`) still held `mutex-stress`'s memory (its
  stacks' `0xEFBEADDE` fill) instead of the loaded bytes. OpenOCD had logged
  `Failed to write memory at 0x80010080` during `load_image` and then
  `downloaded <n> bytes`. MMU and caches were off at the load, so it is not a
  cache effect. The same message also appears in runs that pass, so its cause
  is not yet known (`TODO.md` item 17). The old `smp` image (kernel
  `5ceef2e8`) behaved the same way. Until it is understood, power-cycle the
  board before `rtos-apis`. `smp-pro-cons-test` passed on a rerun alone: its
  first attempt stopped before loading (`Invalid ACK`, core 3 not examined).

### 8.4 Luckfox Lyra (`aarch32-luckfox-lyra`, 23 tests)

- **Board:** its USB1 port to the PC for the USB tests.
- **Probe:** WCH-Link in CMSIS-DAP mode. With other
  CMSIS-DAP probes connected, select it with `UOS_HW_ADAPTER_SERIAL` (section
  7.1); it may then run beside other boards. An earlier version of this document
  asked to run it alone; that does not prevent the lost debug links seen here.
- **Host tools,** built once:

  ```sh
  make -C platforms/aarch32-luckfox-lyra/tests/smp_test6/host      # usb_test_host
  make -C platforms/aarch32-luckfox-lyra/tests/smp_test_int3/host  # kbd_forward
  make -C platforms/aarch32-luckfox-lyra/tests/smp_test_int4/host
  ```

- **Run:** `ctest --test-dir build/<C> -L hwd -V`. If the tests after
  `smp_test5` fail while loading, run them one by one (`-R '^…$'`): each passes
  alone (open problem, `TODO.md`).
- **By you, during the run:**
  - `smp_test6`: `usb_test_host --big` (1 MiB);
  - `smp_test7`: `usb_test_host --big` with a file of at most 512 KiB that is
    **not** a multiple of 512 bytes (for example 8000 bytes of text), then type
    `y` on the console;
  - `smp_test_int3`, `smp_test_int4`: `kbd_forward`.
- 2026-12-13, in the suite after the merge of upstream's `cae61f0`, debug
  build: 21 of 21, `smp_test5` and `smp_test6` on a rerun alone (`smp_test5`
  failed while loading, as above; `smp_test6`'s host tool lost the device in
  the full run and passed alone when started 5 s after `2207:0019` appeared,
  1 MiB echoed identical); `smp_test7` with an 8000-byte text file and `y` on
  the console. `smp_test6`, `smp_test_int3` and `smp_test_int4` report PASS
  even without their PC side (`TODO.md` item 10): check the host tool's own
  result.
- 2026-12-25, on the `smp-development-8.1` branches (section 13; suite
  `092e157`, kernel `1f9ef2d7`), debug build, the same WCH-Link: 21 of 21
  report PASS. The 17 cases without the PC in one run, `smp_test5` included,
  every reset fixture passing; `smp_test6` with `usb_test_host --big 1048576`
  started 5 s after `2207:0019` appeared (1 MiB identical, after a few
  retried `LIBUSB_ERROR_TIMEOUT`); `smp_test7` with an 8000-byte text file
  (echo identical) and `y` on the console; `smp_test_int3` and
  `smp_test_int4` (the latter on a second run: the first failed while
  loading, `Failed to write memory at 0x80110080`) with `kbd_forward` left to
  the user, whose output was not checked, so their keyboard path is not
  confirmed (`TODO.md` item 10).
- 2026-12-31, on the `smp-development-8.1` branches with the upstream updates of
  section 13.7 merged, debug build, the same WCH-Link: 19 of 19, all at the first
  try and each started by its own `ctest`. The 17 cases without the PC, with no
  failed load; `smp_test6` with `usb_test_host --big 1048576` (1 MiB identical,
  after a few retried `LIBUSB_ERROR_TIMEOUT`); `smp_test7` with an 8000-byte
  text file (echo identical) and `y` on the console. `smp_test_int3` and
  `smp_test_int4` were not run: they need `kbd_forward`.
- 2026-12-31, on the `smp-development-8.1` branches (kernel `c54ae076`, ports `56ca57b` and `ab34bbe`, section 13.8), debug
  build, the same WCH-Link: 15 of 15, `smp-wake-test` and `smp-cpu-online-test`
  included; `smp_test5` to `smp_test7` and `smp_test_int` to `smp_test_int5` were
  not run. Ten cases needed a second run: nine had not started, because the board
  did not answer its probe, and `smp-mat-sdcard-test` was cut off when the board
  stopped answering; it then passed 3 of 3. The board was restarted by hand in
  between. The reset fixture now waits 6 s for the board, not 3.
- 2027-01-01, with the six patches of section 13.9 (kernel `48298a25`), debug build, the same WCH-Link: 19 of 19, `smp_test_int2` on a rerun.
  The debug link dropped in its first run (`Could not read DSCR register`), and
  core 0 then waited in a semihosting call that OpenOCD no longer served. The link
  also dropped once, and came back, while the Lyra was the only board under test.
  `smp_test6`, `smp_test7`, `smp_test_int3` and `smp_test_int4` were not run.

### 8.5 Pico 2, Cortex-M (`cortexm-pico2`, 23 tests)

- **Probe:** the Raspberry Pi Debug Probe; the board's USB port to the PC for
  the two USB tests.
- **Run:** `ctest --test-dir build/<C> -L hwd -V`.
- **By you:** the CDC and HID tests:
  `python3 platforms/riscv-pico2/usb-host.py cdc` (or `hid`) when the test
  waits; CTest does not start it on this platform.
- 2026-12-13, in the suite after the merge of upstream's `cae61f0`, debug
  build: 21 of 21 at the first try, with the CDC and HID host scripts started
  by hand when each device (`cafe:4013`, `cafe:4012`) appeared; the HID one
  needed no `sudo`.
- 2026-12-23, a **WeAct RP2350 board with 16 MB of flash** (W25Q128) in place of
  the Pico 2, same configuration and probe, in the suite at `ad45f8a`: 21 of 21
  at the first try (the 19 cases without USB in one run, then CDC and HID with
  their host scripts). Start the host script once the device is on the bus
  (`lsusb | grep cafe`): started too early, it exits and the test waits.
- 2026-12-25, on the `smp-development-8.1` branches (section 13; suite
  `3f8757b`, kernel `1f9ef2d7`), debug build, same probe: 21 of 21 at the
  first try (the 19 cases without USB in one run, then CDC and HID, each host
  script started once its device was on the bus; HID without `sudo`).
- 2026-12-31, on the `smp-development-8.1` branches with the upstream updates of
  section 13.7 merged, debug build, same probe: the 19 cases without USB passed,
  `rtos-apis` on the second try (it hung in the first run, `TODO.md` item 18).
  With the port fixes of the `upstream-fixes-8.1` branch added: 21 of 21, USB
  CDC and HID included, in a repeated run; the run before it hung in
  `rtos-apis`, then in `mutex-stress`.
- 2026-12-31, the **WeAct RP2350 board**, on the `smp-development-8.1` branches
  with the `scheduler::locked()` fix of the port (`0d0ff0e`, section 13.7), debug
  build, same probe: the 19 cases without USB passed at the first try.
- 2026-12-31, the hang of `rtos-apis` solved (`TODO.md` item 18; kernel
  `d7ae9d23`), debug builds, same probe. OpenOCD's standard input was a full
  socket that nothing reads, which made `mutex-stress` hang before the fix. The
  WeAct RP2350 board passed the 19 cases without USB, and a **Raspberry Pi Pico
  (RP2040, `cortexm-pico`)** its 18 cases without USB, each at the first try.
  The `printf()` text of `rtos-apis` and `mutex-stress` is now in the log; before,
  only the `RESULT:` line was. Under QEMU, `cortexm-pico2`, `cortexm-pico` and
  `cortexm-pico2-rp2350b-psram` pass, debug and release, 30 of 30.
- 2026-12-31, the **Pico 2**, with the kernel patches of section 13.8, from a
  scratch copy, before they were merged, debug build: 19 of 19 without USB, and
  `smp-wake-test` and `smp-cpu-online-test`.
- 2026-12-31, the **Pico 2**, on the `smp-development-8.1` branches (kernel
  `c54ae076`, section 13.8), debug build, same probe: 23 of 23 at the first try
  (21 in one run, then CDC and HID with their host scripts; HID without `sudo`).
- **Arm or RISC-V:** an RP2350 runs the cores its last boot chose. When it was
  left in RISC-V mode, every case fails in a few seconds with `Failed to read
memory at 0xe000ed00` / `Examination failed` (OpenOCD reaches the chip but no
  Arm core): put the board back in Arm mode (BOOTSEL and an Arm `.uf2`), then
  run again.
  The image in the flash decides: a power cycle alone does not change the mode
  while the flash holds an image for the other cores. Without BOOTSEL, program
  an image of the wanted kind over the probe, from the mode the board is in
  (`program <elf> verify; reset run`): to go to RISC-V, a RISC-V `.elf` with
  the Arm configuration of OpenOCD; to come back, an Arm `.elf` with the
  Raspberry Pi OpenOCD of section 8.7. Both ways were used on 2026-12-31.
- The other Cortex-M boards (`cortexm-pico`, `cortexm-pico2-pizero`,
  `cortexm-pico2-rp2350b-psram`, `cortexm-nucleof411`, `cortexm-weactf411`,
  `cortexm-weactf412`) run the same way, with the probe of
  `rtos/maintenance/docs/tests/RUNNING-TESTS.md` §7.2.
- 2026-12-31, `cortexm-pico2-pizero` (RP2350B with PSRAM), on the
  `smp-development-8.1` branches (kernel `d7ae9d23`, port `0d0ff0e`), debug
  build, with the XV-Link probe: 14 of 14 at the first try, `psram-exec` and
  `psram-mat-test-250` included (the 12 cases without USB in one run, then CDC
  and HID, each host script started once its device was on the bus; HID without
  `sudo`).
  The board was in RISC-V mode and was put back in Arm mode over the probe, as
  above.
  The same day, with the kernel patches of section 13.8, from a scratch copy: 12
  of 12 without USB, and `smp-wake-test` and `smp-cpu-online-test`.
- 2026-12-13, `cortexm-weactf411`, in the suite after the merge of upstream's
  `cae61f0`, debug build, with a WCH-Link in its Arm (CMSIS-DAP) mode
  (`1a86:8011`, accepted by the platform's `openocd.cfg`): 5 of 5 at the first
  try, `spi-pipeline` (the board's SPI NOR flash, through its flat file
  system) included; `rtos-apis`, `mutex-stress` and `cmsis-os-validator` run
  the kernel's SMP scheduler on its one Cortex-M4F. The board's console is
  USART1 (PA9/PA10); CTest reads the verdict over semihosting.
- 2026-12-25, `cortexm-weactf411`, on the `smp-development-8.1` branches
  (section 13; suite `762d47a`, kernel `1f9ef2d7`), debug build, the same
  WCH-Link: 5 of 5 at the first try, `spi-pipeline` included (52 s).
- 2026-12-31, `cortexm-weactf411`, on the `smp-development-8.1` branches with
  the upstream updates of section 13.7 merged, debug build, the same WCH-Link: 5
  of 5; and 5 of 5 again with the port fixes of the `upstream-fixes-8.1` branch.
- 2027-01-01, with the six patches of section 13.9 (kernel `48298a25`), debug build: `cortexm-pico2` 23 of 23 and `cortexm-weactf411` 5 of 5,
  all at the first try.
- 2027-01-01, `cortexm-pico2-pizero`, with the same patches, debug build, with
  the XV-Link probe: 16 of 16. The board was in RISC-V mode and was put back in
  Arm mode over the probe, as above. A restart of the board and its probe in the
  middle of the run interrupted four cases, which then passed.
  `psram-exec` waits for two keys on the board's console: **ESC** (the other
  application starts), then **`x`** (the test ends with PASS). It prints its text
  only there, so without the keys it looks stuck.

### 8.6 The same boards under QEMU

The Pi and Pico platforms of section 5 also run under QEMU (`-L qemu`), which
needs no board.

### 8.7 Pico 2, RISC-V (`riscv-pico2`, 22 tests)

- **Needs** the Raspberry Pi OpenOCD fork (the xPack OpenOCD cannot drive the
  RISC-V cores). It is found in `~/.pico-sdk/openocd/` (installed by the Pico
  VS Code extension, not by the Pico SDK itself), also when that home folder is
  on a mounted disk (`/run/media/*/*/home/<user>/.pico-sdk/openocd/`). On this
  PC it is on the external disk: mount it first (`udisksctl mount -b <dev>`),
  before `setup`. Otherwise build it from
  `https://github.com/raspberrypi/openocd` and give its path:

  ```sh
  cmake -S . -B build/<C> -D UOS_RISCV_PICO_OPENOCD=<path>/bin/openocd
  xpm run build --config <C>
  ```

- **Probe:** the Raspberry Pi Debug Probe.
- **Run:** `ctest --test-dir build/<C> -L hwd -V`; the USB host sides are
  started by CTest.
- 2026-12-23, the **WeAct RP2350 board (16 MB of flash)**, in the suite at
  `ad45f8a`, with the Raspberry Pi OpenOCD `0.12.0+dev` (`acff23f`): 21 of 21 at
  the first try, USB included, in 4.5 min. The first attempt failed in all 21
  cases: the images were written and verified, but core 1 was `unavailable` and
  the final `reset init` ended `Target not examined yet`, after an Arm attempt
  on the same board; a **power cycle** of the board cleared it. Power-cycle
  after every switch between Arm and RISC-V.
- 2026-12-25, on the `smp-development-8.1` branches (section 13; suite
  `e33b64b`, kernel `1f9ef2d7`), debug build, the same Raspberry Pi OpenOCD
  (`acff23f`, from the external disk) and probe: 21 of 21 at the first try in
  about 5 minutes, USB CDC and HID included (host sides started by CTest).
- 2026-12-31, on the `smp-development-8.1` branches with the upstream updates of
  section 13.7 merged, debug build, the same OpenOCD and probe: 21 of 21, USB
  CDC and HID included. The first attempt found the board in Arm mode, because
  its flash held an Arm image (section 8.5, "Arm or RISC-V").
- 2026-12-31, the **Pico 2**, with the kernel of section 13.8 (`c54ae076`), debug
  build, the same OpenOCD and probe: 21 of 21, USB CDC and HID included. An
  attempt just before it failed in all 21 cases without reaching the board
  (`Can't find target/rp2350-riscv.cfg`): the build folder had been configured
  while the external disk was not mounted, so the cases used the xPack OpenOCD.
  Mount the disk, configure again (`cmake build/<C>`), and check that
  `ctest --test-dir build/<C> -N -V -L hwd` shows the Raspberry Pi OpenOCD.
- 2027-01-01, with the six patches of section 13.9 (kernel `48298a25`), debug build, the **Pico 2**, the same OpenOCD and probe: 21 of 21 at the
  first try.
- 2027-01-01, `smp-clock-test` (new, section 13.10), debug build, alone, on the
  **WeAct RP2350 board** and the **RP2350-PiZero**: PASS on both with the port
  fix, FAIL on both without it. It was linked and loaded for SRAM by hand, so
  the registered case, from flash, has not been run yet, nor has the whole set
  with this port.

### 8.8 VisionFive 2 Lite (`riscv-visionfive2-lite`, 28 tests)

- **Board:** stopped at the U-Boot prompt; Ethernet cable (it links at 100
  Mb/s); USB to the PC for the USB tests.
- **Firmware,** for the Wi-Fi tests (not in Git): `fmacfw_8800d80_u02.bin` and
  `fmacfw_8800d80_h_u02.bin` (AICSemi AIC8800, from the vendor driver or
  linux-firmware's `aic8800/`) into
  `platforms/riscv-visionfive2-lite/tests/smp-wifi/third_party/aic8800/`.
  Without them the configure says so and skips the Wi-Fi tests.
- **Configure:**

  ```sh
  cmake -S . -B build/<C> -D UOS_VF2_PROBE=picoprobe \
        -D WIFI_TEST_SSID='<ssid>' -D WIFI_TEST_PASS='<passphrase>'
  xpm run build --config <C>
  ```

- **Run:** `ctest --test-dir build/<C> -L hwd -V`; the host sides are started by
  CTest.
- 2026-12-23, in the suite at `7e15120`, debug build, `UOS_VF2_PROBE=picoprobe`,
  without the Wi-Fi firmware (so 24 tests; the two Wi-Fi tests are not built):
  24 of 24. The Ethernet tests (`smp-net-ram-disk`, `smp-test-usb-cdc-net`)
  and the four USB tests passed with the host sides started by CTest.
- **Connect the USB-C to the PC before the run,** and let CTest start the host
  side. The helper (`cmake/uos-hwd-host.py`) waits for a _new_ `cafe:4013`
  device; the tests reuse the Pico 2's USB descriptors, so the board shows on
  the PC as `TinyUSB Pico2 CDC-ACM`. Do not start a second host script by hand:
  both open the same `/dev/ttyACM<n>` and the helper's one fails with
  `[Errno 11] Resource temporarily unavailable` (`RESULT: FAIL (host side,
exit 2)`); rerun the test alone.
- 2026-12-25, on the `smp-development-8.1` branches (section 13; suite
  `aa459ee`, kernel `1f9ef2d7`), debug build, `UOS_VF2_PROBE=picoprobe`, again
  without the Wi-Fi firmware (linux-firmware has `fmacfw_8800d80_u02.bin` in
  `/usr/lib/firmware/aic/aic8800d80/`, but not the `_h_` file the platform
  also needs): 24 of 24 in one run at the first try, eMMC, Ethernet and the
  four USB tests (host sides started by CTest) included. Configured with
  `setup` first, then the bare `cmake` of `UOS_VF2_PROBE` (section 8.9).
- **Beside another board:** with `UOS_VF2_PROBE=picoprobe` the tests' OpenOCD
  uses the GDB ports 3334 to 3337 (one for each hart), Tcl 6667 and telnet
  4445 (`jh7110_picoprobe.cfg`), so that it can run while another OpenOCD, for
  example the Milk-V Duo's, holds the default ones. Before, it stopped with
  `couldn't bind gdb to socket on port 3333`. The configuration for GDB by hand
  (`jh7110_picoprobe_semihost.cfg`) keeps 3333. Do not run the USB serial tests
  of two boards at the same time: both use `cafe:4013`.
- 2026-12-31, on the `smp-development-8.1` branches with the upstream updates of
  section 13.7 merged, debug build, `UOS_VF2_PROBE=picoprobe`, without the Wi-Fi
  firmware: 24 of 24, the first ones while the Milk-V Duo was being tested.
  `smp-test-usb-cdc-acm` failed once on the PC side (`[Errno 11]`, section 7.3)
  and passed on a rerun.
- 2026-12-31, with the kernel patches of section 13.8, from a scratch copy, debug
  build, `UOS_VF2_PROBE=picoprobe`: `smp-wake-test` and `smp-cpu-online-test`, 4
  of 4 each, and `mutex-stress`.
- 2026-12-31, the same patches merged (kernel `c54ae076`), debug build, same
  probe, without the Wi-Fi firmware: 25 of 26 at the first try.
  `smp-test-usb-cdc-file` failed once on the PC side (`bad reply header`: the
  first 140 bytes of the board's reply were missing), then passed 6 of 6 alone;
  the cause is not proven (`TODO.md` item 9).
- 2027-01-01, with the six patches of section 13.9 (kernel `48298a25`), debug build, `UOS_VF2_PROBE=picoprobe`, without the Wi-Fi firmware: 26 of 26.

### 8.9 MangoPi MQ-Pro (`riscv-mangopi-mq-pro`, 18 tests)

- **Board:** in FEL mode: **no microSD card**, OTG cable to the PC. Each test
  returns the board to FEL itself.
- **Loader:** `xfel` (no OpenOCD).
- **Firmware,** for the Wi-Fi tests (not in Git): `rtw8723d_fw.bin` (Realtek
  RTL8723D, linux-firmware's `rtw88/rtw8723d_fw.bin`) into
  `platforms/riscv-mangopi-mq-pro/wifi/src/third_party/rtw88/`. Most
  distributions ship it compressed:
  `zstd -d /usr/lib/firmware/rtw88/rtw8723d_fw.bin.zst -o <that folder>/rtw8723d_fw.bin`
  (28884 bytes).
- **Configure** with `-D WIFI_TEST_SSID=… -D WIFI_TEST_PASS=…`, then build.
- **Run:** `ctest --test-dir build/<C> -L hwd -V`.
- **The SD card tests** (`sd_test`, `smp-mat-sdcard-test`, `smp-num-test`,
  `smp-pipeline-test`) need a card in the slot, and the board put in FEL from
  the card's own image (the platform's `README.md`). With a JTAG adapter in
  the microSD slot (an SD card sniffer wired to JTAG) there is no card: the
  four fail at once with `storage: SD init FAILED (errno 5)`, and the other
  18 run in FEL with `xfel` as usual.
- The Wi-Fi settings can be read from the credentials file as in section 8.2;
  the bare `cmake` then stops with "`riscv-none-elf-g++` is not a full path
  and was not found in the PATH" (the toolchain is on the `PATH` only inside
  `xpm`), but the two settings are already in the cache, and
  `xpm run setup --config <C>` then configures the build.
- 2026-12-13, in the suite after the merge of upstream's `cae61f0`, debug
  build, with a JTAG adapter in the microSD slot: 18 of 18 at the first try,
  `wifi-net` and `wifi-ram-disk` included (CTest started the PC side of
  `wifi-ram-disk`, which found the board by its beacon); the four SD card
  tests failed for want of a card, as above.
- The same day, with a card in the slot (no JTAG adapter), again only `xfel`:
  22 of 22 at the first try. Each SD card test mounted the card's FAT volume
  (a 512 MiB window at LBA 65536 of a 60906 MiB card) and kept its files in
  `/sd/tests/`; `sd_test` skips its `seed.bin` comparison on a boot card.
- 2026-12-23, in the suite at `e01f20f`, debug build, only `xfel`: 22 of 22 at
  the first try once each group had what it needs. The 16 tests without a card
  in FEL with no card; the four SD card tests with a card whose first partition
  is FAT; `wifi-net` and `wifi-ram-disk` with the firmware from linux-firmware
  and the settings read from the credentials file (CTest started the PC side of
  `wifi-ram-disk`; do not start a second one). A card with **no FAT partition**
  (for example a 128 GB card as sold, exFAT) is read (`SD card ready`) but all
  four fail with `mount /sd/ FAILED (errno 61)`: the tests never format. The
  MangoPi has no USB test (the D1 build has no USB device stack).
- **A new build folder: `setup` first.** If the bare `cmake` of the Wi-Fi
  settings is the first to create the build folder, it runs the system CMake
  and records Unix Makefiles and `/usr/bin/make`; `xpm run setup` then fails
  (`generator : Ninja`, then "the detected version of Ninja (GNU Make …)").
  Run `xpm run setup --config <C>` once before the bare `cmake`. A folder
  already spoiled is mended without deleting it: in its `CMakeCache.txt` set
  `CMAKE_GENERATOR:INTERNAL=Ninja`, remove the `CMAKE_MAKE_PROGRAM:FILEPATH`
  line, and run `setup` (twice if the first stops on the cache).
- 2026-12-25, on the `smp-development-8.1` branches (section 13; suite
  `1b69f4f`, kernel `1f9ef2d7`), debug build, only `xfel`, a card in the
  slot: 22 of 22 in one run at the first try, `wifi-net`, `wifi-ram-disk`
  (PC side started by CTest) and the four SD card tests (`SD card ready`,
  60906 MiB) included.
- 2027-01-01, with the six patches of section 13.9 (kernel `48298a25`), debug build, only `xfel`, a card in the slot: 22 of 22, the four SD card
  tests only after repeats. At first all four failed with `storage: SD card ready`
  and then `reading the partition table FAILED`; in a later run two failed with
  `SD init FAILED (errno 5)` and two passed; after that `sd_test` and
  `smp-mat-sdcard-test` passed three times in a row, with the same sources. A poor
  contact of the card would explain it, but that is not proven: push the card in
  again before looking further.

### 8.10 Milk-V Duo (`riscv-milkv-duo`, 21 tests)

- **Board:** booted from its SD card with the minimal `fip.bin`.
- **Probe:** the Sipeed probe, through the xPack OpenOCD (the attach is
  retried).
- **Run:** `ctest --test-dir build/<C> -L hwd -V`.
- `amp-c906l-test` starts the CV1800B's second C906 and exchanges messages
  with it in both directions; it holds the second core in reset again at
  its end.
- The console is UART4, header pins 4 (TX) and 5 (RX), 115200 baud; pins 16
  and 17 are the JTAG's. After a lost JTAG link (OpenOCD reports all ones,
  or `dmcontrol=0x0`) the Duo and the probe need a power cycle by hand.
- The board configuration is linked by itself, not by `link-dependencies-latest`:
  run `xpm run link-dependencies --config <C>` before `setup`. CTest uses the
  xPack OpenOCD of the build folder (`build/<C>/xpacks/.bin/openocd`).
- 2026-12-13, in the suite after the merge of upstream's `cae61f0`, debug
  build: 21 of 21, `smp-test-usb-cdc-acm` on a rerun (its first run failed on
  the PC side, section 7.3); no lost JTAG link in the run.
- 2026-12-25, on the `smp-development-8.1` branches (section 13; suite
  `bc43dda`, kernel `1f9ef2d7`), debug build: 21 of 21 in one run at the first
  try, `amp-c906l-test` and the two USB tests (host sides started by CTest)
  included; one `Examination failed` on an attach, recovered by the retry; no
  power cycle.
- 2026-12-31, on the `smp-development-8.1` branches with the upstream updates of
  section 13.7 merged, debug build: 21 of 21, `amp-c906l-test` and the two USB
  tests included.
- 2027-01-01, with the six patches of section 13.9 (kernel `48298a25`), debug build: 21 of 21. `smp-test-usb-cdc-acm` passed on the third
  attempt: in the first, the PC program opened the device (`cafe:4013`) that the
  VisionFive 2 Lite still presented after its own last USB test; the second ended
  with `[Errno 11]` (section 7.3).

### 8.11 CH32V307V-EVT (`riscv-ch32v307-evt`, 10 tests)

- **Probe:** WCH-LinkE in RISC-V mode.
- **Needs** the WCH OpenOCD fork, built once:

  ```sh
  platforms/riscv-ch32v307-evt/openocd-wch/build-openocd-wch.sh
  # installs ~/.local/openocd-wch/bin/openocd
  cmake -S . -B build/<C> -D UOS_RISCV_WCH_OPENOCD=$HOME/.local/openocd-wch/bin/openocd
  xpm run build --config <C>
  ```

- **Board:** a data cable from the board's **P6** (USB HS) to the PC, for
  `usb-cdc-stream`.
- **Run:** `ctest --test-dir build/<C> -L hwd -V`; the host side is started by
  CTest.
- Once built and installed in `~/.local/openocd-wch/`, the WCH OpenOCD is
  found by the platform at `setup` (`UOS_RISCV_WCH_OPENOCD` and its scripts
  folder); the `-D` is needed only for another location. Each test has a
  `-program` fixture that writes the flash first.
- 2026-12-25, on the `smp-development-8.1` branches (section 13; suite
  `e57716b`, kernel `1f9ef2d7`), debug build, WCH-LinkE (`1a86:8010`), the WCH
  OpenOCD `0.11.0+dev-g266d7c8d3`: 10 of 10 in one run at the first try, every
  `-program` fixture included; `usb-cdc-stream` with the PC side started by
  CTest.

### 8.12 WeAct ESP32-C6-A (`riscv-esp32c6-weact`, 20 tests)

- **Board:** its **USB** connector (the ESP32-C6's own USB Serial/JTAG, not
  the "UART" one) to the PC; it is both the probe and the console
  (`/dev/ttyACM0`). Flash below 0x400000 (the original firmware) is never
  written.
- **Needs** Espressif's OpenOCD (`openocd-esp32`, installed by ESP-IDF under
  `~/.espressif/tools`, found there, or set `UOS_ESP_OPENOCD`); the xPack
  OpenOCD has no ESP32-C6 target. No ESP-IDF installation is needed to build:
  the chip support and the ESP-IDF files it uses are in the device package
  `targets/devices/esp32`.
- **Wi-Fi:** the network's name and password go in
  `platforms/riscv-esp32c6-weact/tests/wifi-scan/wifi-credentials.h`, which
  Git ignores (copy `wifi-credentials.h.example`); without it, `wifi-scan`
  and `wifi-echo` fail with "no network configured". For `wifi-echo` the PC
  must be on the same LAN; CTest starts the host side.
- **Run:** `ctest --test-dir build/<C> -L hwd -V`.
- **By you, during the run:** `fs-test` asks whether to delete its files
  (`y` or `n` on `/dev/ttyACM0`); with no answer within 60 s the files are
  kept.
- The credentials file is per clone: in a new clone of the suite, copy it
  again (it is not in Git). The board configuration is linked by itself:
  `xpm run link-dependencies --config <C>` before `setup`.
- 2026-12-13, in the suite after the merge of upstream's `cae61f0`, debug
  build: 20 of 20 at the first try, with Espressif's OpenOCD
  `v0.12.0-esp32-20260831`; `wifi-scan` and `wifi-echo` passed (CTest started
  the PC side of `wifi-echo`).
- 2026-12-25, on the `smp-development-8.1` branches (section 13; suite
  `5c16d9e`, kernel `1f9ef2d7`), debug build, the same Espressif OpenOCD: 20 of
  20 in one run at the first try, `fs-test`, `wifi-scan` and `wifi-echo`
  (PC side started by CTest) included; the credentials file copied from the
  previous clone, as above.
- 2027-01-01, with the six patches of section 13.9 (kernel `48298a25`), debug build, the same Espressif OpenOCD: 20 of 20 in one run at the first
  try, `fs-test`, `wifi-scan` and `wifi-echo` included.
- More: `platforms/riscv-esp32c6-weact/README.md`, and the package's
  `docs/ESP32-C6.md`.

## 9. Working on the sources

- A submodule is checked out on a detached head: switch it to its branch before
  changing it (`git -C rtos switch smp-2026-11-27`,
  `git -C targets/architectures/riscv switch smp`).
- Commit inside the submodule and push it to its GitHub branch; then commit the
  new pointer in the suite, alone (`update submodules`), and push the suite's
  `smp`. Never record a submodule commit that is not pushed.
- To bring the SMP submodules to the latest commits of their branches:
  `node maintenance/scripts/update-submodules.mjs --dry-run rtos targets`, then
  the same without `--dry-run` (without the paths, the script would also move
  the third-party packages).
- Do not run `npm version` in `rtos`: its `postversion` script pushes every
  branch and tag.
- A push to `smp` runs the CI workflow on GitHub (`test-ci`, on GNU/Linux x64
  and Arm, and on macOS Intel and Arm as non-blocking jobs).

## 10. Troubleshooting

| Symptom                                                                         | Fix                                                                                                                     |
| ------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------- |
| `check-links: … points to …`                                                    | another checkout is the active suite: `xpm run xpm-link-submodules` at this suite's root, then `link-dependencies`      |
| `… is not linked into this build folder`                                        | `xpm run link-dependencies --config <C>` (after a deleted build folder, `install` first)                                |
| `TypeError: jsonPackage.isNpmPackage is not a function` in `xpm link`           | xpm 0.23.2: install 0.23.3 or later                                                                                     |
| `No tests were found!!!`                                                        | a hardware-only board: use `test-hwd` or `ctest -L hwd`                                                                 |
| the reset fixture fails ("did not reach the board" / "could not drive it")      | power-cycle the board, replug the probe, check that no other OpenOCD holds it (`pgrep -a openocd`)                      |
| a host script with `--serial` sees nothing                                      | your terminal holds the port: close it, or give the board's address                                                     |
| `fatal: invalid commit position. commit-graph is likely corrupt` in `git merge` | git 2.56.1: turn the commit-graph off for the session (section 3.2, step 2) and merge again                             |
| `must be built with the pinned xPack … but found /usr/bin/cc`                   | `build` ran before `setup`: remove `build/<C>/CMakeCache.txt` and `build/<C>/CMakeFiles` (not the folder), then `setup` |
| a USB test fails with `[Errno 11] Resource temporarily unavailable`             | another program opened the new `ttyACM` first (section 7.3): rerun the test alone                                       |
| `ctest -R name` matches nothing                                                 | anchor the full name: `-R '^<platform>-<test>-<variant>$'`                                                              |
| a Wi-Fi test fails at once                                                      | the build was configured without `WIFI_TEST_SSID`/`WIFI_TEST_PASS`                                                      |
| a board test waits for ever                                                     | read the console: it may wait for the PC's side or for `y`                                                              |

More in `rtos/maintenance/docs/tests/RUNNING-TESTS.md` §10.

## 11. Quick reference

```sh
# clone and set up (once)
git clone -b smp --recurse-submodules https://github.com/dan-maio/micro-os-plus-iii-suite.git
cd micro-os-plus-iii-suite
npm install && npm --prefix rtos/tests install
xpm run xpm-link-submodules
cd rtos/tests && xpm install

# native and QEMU, as the CI
xpm run install-ci && xpm run link-dependencies-ci && xpm run test-ci

# one configuration
C=aarch64-rpi4b-cmake-gcc-debug
xpm run install --config $C && xpm run link-dependencies --config $C
xpm run setup --config $C && xpm run build --config $C
xpm run test --config $C                        # QEMU / host
ctest --test-dir build/$C -L hwd -V             # the board
ctest --test-dir build/$C -R '^<case>$' -V      # one case
```

## 12. Claude Code agent and skills

Sections 3 to 8 are also written for Claude Code, so that it can do them the
same way, with the same rules. The files are in the suite, on the `smp` branch
(since `462b72a`, 2026-12-23) and on `smp-development-8.1`, next to upstream's
skills; the two marked 8.1 are only on the latter:

| File                                       | What it does                                                                                                                                          |
| ------------------------------------------ | ----------------------------------------------------------------------------------------------------------------------------------------------------- |
| `.claude/agents/uos-suite-generator.md`    | the agent: generates or updates the suite, merges upstream's `development`, sets it up, runs every QEMU and native test and reports, using the skills |
| `.claude/agents/uos-smp-integrator.md`     | 8.1: the agent that takes upstream's 8.1 kernel, ports and suite in, builds, and runs every QEMU and native test (section 13)                         |
| `.claude/skills/smp-suite-integrate-81/`   | 8.1: the commands of that agent: the merge rules, the port fixes on `upstream-fixes-8.1`, the tests, the commit order                                 |
| `.claude/skills/smp-suite-setup/`          | section 3 (the clone) and section 4 (the one-time setup), with the checks that prove it worked                                                        |
| `.claude/skills/smp-suite-merge-upstream/` | section 3.2: `smp-merge-upstream.sh`, the conflicts it leaves, renamed targets, the kernel and port forks (`TODO.md` item 16)                         |
| `.claude/skills/smp-suite-qemu-tests/`     | section 5: every configuration of the `latest` group with `run-latest.sh`, one rerun of failed cases, the report                                      |
| `.claude/skills/smp-suite-status/`         | read-only: the clone against GitHub, `smp` against upstream, the submodule pointers, the `dan-maio` branch heads                                      |
| `.claude/skills/smp-suite-commit/`         | committing and pushing: only on approval, the credentials check (`check-secrets.sh`), a submodule before the suite, the document rules                |
| `.claude/skills/smp-suite-hwd-tests/`      | sections 7 and 8: the boards, only on request, with the safety rules                                                                                  |

**The agent's modes**, named in the request (the default is `all`):

| Mode          | What it does                                                          |
| ------------- | --------------------------------------------------------------------- |
| `all`         | generate or update, merge upstream, set up, all QEMU and native tests |
| `generate`    | clone, merge and set up, no tests                                     |
| `merge`       | only take upstream's `development` in, not committed                  |
| `test-qemu`   | the 32 QEMU configurations of an existing suite                       |
| `test-native` | the 4 native configurations of the `latest` group                     |
| `status`      | only the checks of `smp-suite-status`                                 |

**The rules they keep** are those of this document: no commit and no push
without the user's approval; the Wi-Fi SSID and password never in a command
line, a document or a commit (a check of every diff); no serial port opened and
no process stopped that the agent did not start; no hardware test unless asked;
never `build` before `setup`, never a build folder deleted, never two
`xpm install` at once; JSON and xCDL changed only the upstream way.

**Using them.** Claude Code finds them when it is started in the suite folder.
To start it in the folder above (for example `~/Work_SMP`), link them there:

```sh
cd ~/Work_SMP
mkdir -p .claude/agents .claude/skills
ln -s ../../micro-os-plus-iii-suite/.claude/agents/uos-suite-generator.md .claude/agents/
for d in micro-os-plus-iii-suite/.claude/skills/smp-suite-*; do
  ln -s ../../$d .claude/skills/
done
```

Then ask, for example: "use the uos-suite-generator agent to update the suite
from upstream and run all QEMU tests", or name a skill: `/smp-suite-status`.

**The runner alone.** `run-latest.sh` works without Claude Code. Unlike
`xpm run test-latest`, it does not stop at the first failure:

```sh
bash .claude/skills/smp-suite-qemu-tests/run-latest.sh <log-folder>
# one line per configuration in <log-folder>/summary.txt, then ALLDONE
bash .claude/skills/smp-suite-qemu-tests/run-latest.sh <log-folder> "$PWD" aarch32-rpi3b-cmake-gcc
```

The OpenCode version of the agent (`uos-suite-generator`, for
`opencode run --agent`) does the same steps; it is kept outside the suite.

## 13. development-8.x: the SMP suite on upstream's 8.1 kernel

The branches named **`smp-development-8.1`** carry the SMP suite rebased on
upstream's kernel branch `xpack-development-8.1-posix` (2026-12-24), which
adds the POSIX layer (#207). Everything in sections 3 to 12 applies; this
section lists only what is different.

### 13.1 What changes

**The POSIX layer, with prefixed names.** Upstream implements the POSIX
threads, semaphores, message queues, clocks and timers as functions with
the prefix `__posix_` (`__posix_pthread_create()`, `__posix_sem_post()`, and
so on), as the other POSIX functions of the kernel already were. The standard
names are only macros:

```c
#define pthread_create __posix_pthread_create
```

They are defined by `cmsis-plus/posix-layer/redefinitions.h`, so **only the
files that include it** use the layer. This avoids the name conflicts in the
tests: on the synthetic POSIX platform the port itself calls the host's
`pthread_create()`, and must keep doing so. On a host, include
`redefinitions.h` **after** the system headers. The layer is compiled only with
`OS_INCLUDE_POSIX_LAYER` defined (in `os-app-config.h`).

| What                | Where                                                                     |
| ------------------- | ------------------------------------------------------------------------- |
| sources             | `rtos/src/posix-layer/*.cpp` (11 files)                                   |
| headers             | `rtos/include/cmsis-plus/posix-layer/` (`aliases/`, `standard/`)          |
| the mapping header  | `rtos/include/cmsis-plus/posix-layer/redefinitions.h`                     |
| xCDL components     | `micro-os-plus.iii-posix-layer`, `micro-os-plus.iii-posix-layer-standard` |
| enabling definition | `OS_INCLUDE_POSIX_LAYER`                                                  |

**The port contract, version 2** (#164). The kernel stops with an `#error`
if a port does not define `OS_INTEGER_RTOS_PORT_CONTRACT_VERSION (2)`. Each
port now has:

- `OS_INTEGER_RTOS_PORT_CONTRACT_VERSION (2)` in `port/os-c-decls.h`;
- `port/os-c-inlines.h`: `os_port_debug_break()`, `os_port_debug_is_connected()`
  and `os_port_debug_keep_accessible()` (used by `trace.h`, `exit.c` and the
  SEGGER RTT trace);
- `port/terminate.h`: the default `os_terminate()` when semihosting is not
  used (it was in the kernel's `exit.c`);
- `port::interrupts::enable()` and `disable()`; on Cortex-M also
  `set_stack_limit()`, called first by `_start()` (it sets MSPLIM on
  Armv8-M, and does nothing on the earlier architectures).

**Other upstream changes that the tests see.**

- `message_queue::receive()` requires a buffer of at least the message size,
  as `mq_receive()` does (#200). The queue still rounds its slots up to a
  multiple of the pointer size internally, so a queue of `int` messages is
  declared with `sizeof (int)`.
- `cmsis-plus/semihosting.h` is generic; on this branch it also implements
  the AArch64 (`HLT #0xF000`) and RISC-V (`slli`/`ebreak`/`srai`) traps.
- The removed thread APIs (`thread::cancel()`, `set_cancel_state()`,
  `set_cancel_type()`) are not used by the SMP tests or ports.
- Upstream moved `docs/`, `config/` and `scripts/` of the kernel into
  `maintenance/`: the PDFs are now made with
  `sh rtos/maintenance/docs/scripts/md2pdf.sh <file.md>`.

**What the SMP kernel keeps on top of upstream.**

- the per-CPU `current_thread_[OS_NCPU]`, `ready_threads_list_` (upstream's
  `internal_ready_threads_list_`), the kernel spinlock and
  `kernel_critical_section` in the kernel objects;
- per-CPU reschedule-pending and rotation flags (upstream has one of each),
  and the pending request cleared on every switch;
- the picker skips a thread still current on another CPU (with upstream's
  waits a thread may be resumed before it has switched out);
- with a port kernel lock (AArch64), a switch requested inside a kernel
  critical section is performed when the lock is released, not at the next
  tick;
- on SMP only the idle threads destroy terminated threads: `join()` waits
  for them, as before the merge (upstream's `join()` destroys the thread
  itself, which raced with the idle thread of another CPU);
- round-robin rotation of the running thread on SMP (upstream's POSIX order,
  #196, applies on one CPU);
- the POSIX layer itself is upstream's unchanged: its sections use
  `scheduler::critical_section`, which on SMP is this-core only.

### 13.2 The branches

| Repository (folder)                     | Branch                | Made from                                                 |
| --------------------------------------- | --------------------- | --------------------------------------------------------- |
| suite (`.`)                             | `smp-development-8.1` | `smp`                                                     |
| kernel (`rtos`)                         | `smp-development-8.1` | `smp-2026-11-27` + upstream `xpack-development-8.1-posix` |
| `targets/architectures/cortexm`         | `smp-development-8.1` | the commit `smp` records                                  |
| `targets/architectures/aarch32`         | `smp-development-8.1` | the commit `smp` records                                  |
| `targets/architectures/aarch64`         | `smp-development-8.1` | the commit `smp` records                                  |
| `targets/architectures/riscv`           | `smp-development-8.1` | the commit `smp` records                                  |
| `targets/architectures/synthetic-posix` | `smp-development-8.1` | the commit `smp` records                                  |

The other submodules are the same as on `smp`. The suite's `.gitmodules` names
`smp-development-8.1` as the branch of the six forks above, so
`git submodule update --remote` follows them.

All seven were pushed to `dan-maio` on 2026-12-25.

`cortexm` and `synthetic-posix` have one more branch, `upstream-fixes-8.1`, made
from `smp-development-8.1`: upstream's fixes, one commit each (section 13.7).
The suite does not use it.

### 13.3 Clone

A new clone:

```sh
cd ~/Work_SMP                     # any parent folder
git clone -b smp-development-8.1 --recurse-submodules \
  https://github.com/dan-maio/micro-os-plus-iii-suite.git
cd micro-os-plus-iii-suite
git submodule status              # no + or - in front
```

An existing clone of `smp`:

```sh
git fetch origin
git switch smp-development-8.1
git submodule sync --recursive
git submodule update --init --recursive
```

To go back, `git switch smp`, then the same two `git submodule` commands. Each
switch changes the kernel and the ports, so rebuild everything (section 13.4).

### 13.4 Setup and tests

The same as sections 4 and 5, from the suite's root:

```sh
npm install
npm --prefix rtos/tests install
npm --prefix rtos install         # the kernel's format scripts need glob
xpm run xpm-link-submodules
cd rtos/tests
xpm install
xpm run install-latest
xpm run link-dependencies-latest
xpm run check-groups
xpm run check-links
```

After a switch between `smp` and `smp-development-8.1`, clean each
configuration before building (`xpm run clean --config <C>`); do not delete
the build folders. Then, as in section 5:

```sh
sh ../../.claude/skills/smp-suite-qemu-tests/run-latest.sh <log-folder>
```

or one configuration per port first:

```sh
for C in synthetic-posix-cmake-gcc-debug qemu-cortex-m3-cmake-gcc-debug \
         aarch32-rpi3b-cmake-gcc-debug aarch64-rpi3b-cmake-gcc-debug \
         qemu-riscv64-cmake-gcc-debug; do
  xpm run build --config $C && xpm run test --config $C
done
```

### 13.5 How the branches were made

For the record, and to repeat it for a later upstream version.

1. In `rtos`, add the upstream remote and merge its branch into a new branch
   made from the SMP kernel:

   ```sh
   git remote add upstream https://github.com/micro-os-plus/micro-os-plus-iii.git
   git fetch upstream
   git switch -c smp-development-8.1 smp-2026-11-27
   git merge upstream/xpack-development-8.1-posix
   ```

2. Resolve the conflicts with these rules (the merge commit's message lists
   every file):
   - `tests/`: the SMP version, whole;
   - the build files (`CMakeLists.txt`, `meson.build`, `xcdl-package.jsonc`,
     `package.json`): the SMP version, plus upstream's two POSIX layer
     components in `xcdl-package.jsonc`, then `xpm run xcdl-export`;
   - the scheduler (`os-sched.h`, `os-core.cpp`, `os-thread.cpp`,
     `os-idle.cpp`): upstream's structure, with the SMP per-CPU parts
     added back;
   - every `scheduler::critical_section` of a kernel object becomes
     `kernel_critical_section`;
   - the rest: upstream's version.

3. In each port, implement the contract of section 13.1, on a new branch
   `smp-development-8.1`.
4. In the suite, a new branch `smp-development-8.1`: the submodule pointers,
   the `.gitmodules` branches, and the documents (`rtos/docs/` became
   `rtos/maintenance/docs/`).
5. The tests of section 13.4, then commit each repository, a submodule before
   the suite, with `check-secrets.sh` before every commit (section 12).

**A later update** (as on 2026-12-31) is a merge into the existing
`smp-development-8.1` branches, with the same rules:

- the kernel: upstream's `xpack-development-8.1-posix`; `aarch32`, `aarch64` and
  `riscv`: upstream's `xpack-development`; the suite: upstream's `development`
  (section 3.2);
- `cortexm` and `synthetic-posix` have diverged too much to merge: bring over
  one fix at a time, on a separate branch;
- commit nothing until every configuration of section 13.4 has passed.

### 13.6 Status (2026-12-25)

All 36 configurations of the `latest` group pass, 486 tests, the same count
as on `smp` (`run-latest.sh`, section 5, in about 2 hours 10 minutes):

| Configurations                              | Result                                                                                    |
| ------------------------------------------- | ----------------------------------------------------------------------------------------- |
| native `synthetic-posix`, GCC and clang (4) | 20/20 each                                                                                |
| QEMU Cortex-M and Pico (16)                 | all passed                                                                                |
| QEMU AArch32 (6)                            | all passed                                                                                |
| QEMU AArch64 (6)                            | all passed; `aarch64-rpi-zero-2w` release passed on the rerun of `smp-pipeline-test-qemu` |
| QEMU RISC-V 32 and 64 (4)                   | 17/17 each                                                                                |

The first pass found two problems of this branch, fixed and passed:
`aarch64-rpi4b` did not link (a second `__cxa_guard_*`, now upstream's in the
kernel), and `qemu-riscv32` `smp-mat-test` failed (a user stack of exactly
`stack::min_size()`, now used by upstream, lost 4 bytes to the alignment).

Two intermittent QEMU failures remain, the same as on `smp` (section 5): the
AArch64 `smp-pipeline-test-qemu` timer stall (QEMU leaves CPU 0's armed
generic timer unfired while all the vCPUs wait in `WFI`; it hung in about 1
run of 5, alone, on QEMU 9.2.4 and 8.2.6 alike) and the `aarch64-rpi4b`
validator (`RV_MsgQueue.c` line 188, once). Both pass when rerun. (The
validator's was a fault of the ports, fixed on 2026-12-31: section 13.8.)

Hardware (section 8), each 21 of 21 at the first try, USB CDC and HID
included: the Pico 2, Cortex-M (`cortexm-pico2-cmake-gcc-debug`, section 8.5)
and RISC-V (`riscv-pico2-cmake-gcc-debug`, section 8.7). The Raspberry Pi 4 B
(`aarch64-rpi4b-cmake-gcc-debug`, section 8.1): 22 of 22 at the first try,
USB and Ethernet included, with their host apps. The WeAct F411
(`cortexm-weactf411-cmake-gcc-debug`, section 8.5): 5 of 5, `spi-pipeline`
included. The Raspberry Pi Zero 2 W, AArch32 and
AArch64 (`aarch32-` and `aarch64-rpi-zero-2w-cmake-gcc-debug`, section 8.2):
18 of 18 each, USB and Wi-Fi
included, with their host apps. The Luckfox Lyra
(`aarch32-luckfox-lyra-cmake-gcc-debug`, section 8.4): 21 of 21 report PASS,
USB with the host tool; the `kbd_forward` side of `smp_test_int3` and
`smp_test_int4` not checked. The MangoPi MQ-Pro
(`riscv-mangopi-mq-pro-cmake-gcc-debug`, section 8.9, `xfel`): 22 of 22, Wi-Fi
and SD card included. The VisionFive 2 Lite
(`riscv-visionfive2-lite-cmake-gcc-debug`, section 8.8): 24 of 24, the two
Wi-Fi tests not built (firmware missing). The Milk-V Duo
(`riscv-milkv-duo-cmake-gcc-debug`, section 8.10): 21 of 21, AMP and USB
included. The CH32V307V-EVT (`riscv-ch32v307-evt-cmake-gcc-debug`, section 8.11): 10 of 10, USB included. The Raspberry Pi 3 B, AArch64 (`aarch64-rpi3b-cmake-gcc-debug`, section 8.3): 17 of 17, Ethernet included. AArch32 (`aarch32-rpi3b-cmake-gcc-debug`): 15 of 15, `rtos-apis` after a power cycle; run straight after another test, its image can be loaded incompletely (`TODO.md` item 17). The WeAct ESP32-C6-A (`riscv-esp32c6-weact-cmake-gcc-debug`,
section 8.12): 20 of 20, Wi-Fi and the flash file system included. The other
boards have not been run on this branch yet.

### 13.7 Upstream updates of 2026-12-31

Merged into the `smp-development-8.1` branches:

| Repository | Upstream branch               | Up to      | New commits |
| ---------- | ----------------------------- | ---------- | ----------- |
| suite      | `development`                 | `dfa8177`  | 21          |
| kernel     | `xpack-development-8.1-posix` | `df1162b6` | 5           |
| `aarch32`  | `xpack-development`           | `980408d`  | 3           |
| `aarch64`  | `xpack-development`           | `f0a3537`  | 3           |
| `riscv`    | `xpack-development`           | `65a94d7`  | 3           |

**Native and QEMU:** all 36 configurations pass, 570 tests: the 486 of section
13.6 and the tutor's 42 lessons, in debug and in release. Two passed only on a
rerun, both release builds: `cmsis-os-validator-qemu` of `aarch64-rpi-zero-2w`
and `tutor-10-flags-4cpu-qemu` of `aarch64-rpi4b`.

**Hardware** (debug builds, details in section 8):

| Board                 | Result                                                   |
| --------------------- | -------------------------------------------------------- |
| Raspberry Pi 4 B      | tutor 42 of 42; other tests 20 of 20, two not run        |
| Raspberry Pi Zero 2 W | AArch64, 15 of 15; USB and Wi-Fi not run                 |
| Pico 2, Cortex-M      | 19 of 19 without USB, `rtos-apis` on the second try      |
| Pico 2, RISC-V        | 21 of 21                                                 |
| WeAct F411            | 5 of 5                                                   |
| Milk-V Duo            | 21 of 21                                                 |
| VisionFive 2 Lite     | 24 of 24, one on a rerun; the two Wi-Fi tests not built  |
| Luckfox Lyra          | 19 of 19; the two keyboard tests (`kbd_forward`) not run |

Not run with these updates: the Raspberry Pi 3 B, the Zero 2 W in AArch32, the
MangoPi MQ-Pro, the CH32V307V-EVT and the WeAct ESP32-C6-A.

**Port fixes,** on the branches `upstream-fixes-8.1`, not used by the suite:

| Port              | Fix                                                       | Upstream  |
| ----------------- | --------------------------------------------------------- | --------- |
| `cortexm`         | stack size assertion in bytes                             | #4        |
| `cortexm`         | unmatched diagnostic `pop`                                | #5        |
| `cortexm`         | `is_priority_valid()` false for NMI and HardFault         | #6        |
| `cortexm`         | stop when `SysTick_Config()` fails                        | #7        |
| `cortexm`         | static fake thread at the start (smaller than upstream's) | #8        |
| `cortexm`         | initial main stack pointer from `__stack`                 | #9        |
| `cortexm`         | Cortex-M7 erratum 837070                                  | #12       |
| `cortexm`         | `PSPLIM` set for the running thread, Armv8-M              | `78b6094` |
| `synthetic-posix` | tick period in seconds and nanoseconds                    | #3        |
| `synthetic-posix` | clock ticks do not nest                                   | #8        |

With them, the 22 native and Cortex-M configurations they affect pass, the
WeAct F411 passes 5 of 5 and the Pico 2 21 of 21 (section 8.5). Left out: the
fixes these ports already have, the restructuring (`cortexm` #10 and #11,
`synthetic-posix` #7), the MVE part of the FPU save, and a clang 20 warning.

**Port fix after the merge,** on `smp-development-8.1` of `cortexm` (`0d0ff0e`),
used by the suite: `scheduler::locked()` of the dual-core variants (RP2350,
RP2040, dual Cortex-M33) reads the core number and that core's lock state with
the interrupts masked. Before, a thread that moved to the other core between the
two reads got the wrong core's state, and an assertion of the kernel
(`clock::sleep_for()`) could stop the system; seen once, with another project
under a QEMU model of the RP2350. The RISC-V port did this already, and the
single-core variant does not need it.

With it, `cortexm-pico2`, `2xcortex-m33`, `cortexm-pico`,
`cortexm-pico2-rp2350b-psram` and `pico2-1cpu` pass under QEMU, debug and
release, 46 of 46, and a WeAct RP2350 board passes the 19 Cortex-M cases without
USB at the first try (debug build). These tests never showed the fault, so they
show no regression only. It is not the cause of the `rtos-apis` hang (`TODO.md`
item 18): that test is a single-core build.

### 13.8 Kernel patches and port fix of 2026-12-31

**The kernel** (`c54ae076` on `smp-development-8.1`), six patches that came from
the two RP2350 projects:

- a woken thread goes to an idle CPU of its affinity, not to the CPU that runs
  the clock (`739b5d86`);
- `scheduler::cpu_online()`: a CPU leaves the scheduler and comes back
  (`5c99281e`);
- a mutex constructed before the scheduler starts takes no kernel lock
  (`1fd89038`);
- the Pico 2's PSRAM start-up drains its receive FIFO (`5bce6b58`), and two
  warnings of the board code are gone (`4583f2e3`, `e96cc64d`).

**The ports** `aarch32` (`ab34bbe`) and `aarch64` (`56ca57b`): in an interrupt
handler, `interrupts::uncritical_section` keeps the interrupts masked. This was
the validator's intermittent failure under QEMU (`TODO.md` item 6).

**The tests:**

- `smp-wake-test` (boards only) and `smp-cpu-online-test`, on the Raspberry Pi
  boards, the Lyra, the VisionFive 2 Lite, the Pico 2 and the PiZero;
- the main thread may now wake, and end, on any CPU, and a debugger may not serve
  the semihosting of every CPU: `smp_test2` hung on the Lyra. The common end of
  the portable tests now reports from CPU 0, and on the AArch64 boards
  `uos-hwd.tcl` resumes a core that OpenOCD left halted (the Pi 4 B's
  `smp_mem_test` and `smp_mem_inter_test`).

**QEMU:** with the six patches, all 36 configurations passed, 570 tests, without
a rerun. With the port fix and the new tests, the ten Raspberry Pi
configurations: 336 passed, 26 skipped (they need a board), 0 failed. The
`qemu-riscv*`, `cortexm-pico2` and `synthetic-posix` (GCC and clang)
configurations passed with the new tests too; the other Cortex-M ones were not
repeated.

**Hardware** (2026-12-31, debug builds, details in section 8):

| Board                 | Result                                                     | Not run                   |
| --------------------- | ---------------------------------------------------------- | ------------------------- |
| Raspberry Pi 4 B      | 24 of 24, and the tutor 42 of 42                           |                           |
| Raspberry Pi Zero 2 W | AArch64 17 of 17, AArch32 17 of 17                         | USB, 2 Wi-Fi              |
| Luckfox Lyra          | 15 of 15                                                   | 8 USB and interrupt tests |
| Pico 2, Cortex-M      | 23 of 23                                                   |                           |
| Pico 2, RISC-V        | 21 of 21                                                   |                           |
| VisionFive 2 Lite     | 26 of 26, `smp-test-usb-cdc-file` on a rerun (section 8.8) | 2 Wi-Fi                   |
| PiZero                | 14 of 14 (from a scratch copy, before the merge)           | 2 USB                     |

Not run with these changes: the Raspberry Pi 3 B on the board.

### 13.9 Six patches of the RP2350 projects, 2027-01-01

Merged into the `smp-development-8.1` branches. With them, the two RP2350
projects should need no patches of their own for µOS++.

| Repository | Commit     | Change                                                                                                                                                                                     |
| ---------- | ---------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| kernel     | `e5006d7f` | two weak hooks at a context switch, `os_rtos_thread_switch_out_hook()` and `os_rtos_thread_switch_in_hook()`, so that an application can end a faulty thread; `thread::acquired_mutexes()` |
| kernel     | `0524c792` | RISC-V Pico 2: core 1 starts with `mscratch` 0                                                                                                                                             |
| kernel     | `48298a25` | `__cxa_get_globals()` and `__cxa_get_globals_fast()` are weak                                                                                                                              |
| `cortexm`  | `734dcbe`  | RP2350: the save of a thread without privilege stays in its own memory (only with the MPU on)                                                                                              |
| `riscv`    | `d8ee086`  | with `RISCV_USER_MODE`, applications in U-mode: the trap frame on the thread's M-mode stack                                                                                                |
| `riscv`    | `a94c133`  | the switch-in hook may move a frame off the stack of an M-mode thread                                                                                                                      |

An application that defines none of the hooks, and does not use
`RISCV_USER_MODE`, should see no change in behaviour.

**Native and QEMU:** all 36 configurations passed, 580 tests, without a rerun.

**Hardware** (debug builds, details in section 8):

| Board                 | Result                                     | Not run                                                    |
| --------------------- | ------------------------------------------ | ---------------------------------------------------------- |
| Raspberry Pi 4 B      | 66 of 66 with the tutor, one on a rerun    |                                                            |
| Raspberry Pi Zero 2 W | AArch32 20 of 20, AArch64 20 of 20         |                                                            |
| Luckfox Lyra          | 19 of 19, one on a rerun                   | `smp_test6`, `smp_test7`, `smp_test_int3`, `smp_test_int4` |
| Pico 2, Cortex-M      | 23 of 23                                   |                                                            |
| Pico 2, RISC-V        | 21 of 21                                   |                                                            |
| WeAct F411            | 5 of 5                                     |                                                            |
| PiZero (RP2350B)      | 16 of 16                                   |                                                            |
| VisionFive 2 Lite     | 26 of 26                                   | 2 Wi-Fi (no firmware file)                                 |
| MangoPi MQ-Pro        | 22 of 22, the four SD card ones on a rerun |                                                            |
| Milk-V Duo            | 21 of 21, one on the third attempt         |                                                            |
| WeAct ESP32-C6-A      | 20 of 20                                   |                                                            |

Not run with these patches: the Raspberry Pi 3 B, the RP2040 Pico and the
CH32V307V-EVT. None of the suite's tests defines the hooks or runs an
application in U-mode: the RP2350 projects test that.

### 13.10 RISC-V: `hrclock` went back on the other harts, 2027-01-01

| Repository | Commit                 | Change                                                            |
| ---------- | ---------------------- | ----------------------------------------------------------------- |
| `riscv`    | `b3df38b`              | `hrclock` reads the platform timer, from the start of hart 0's tick |
| kernel     | `5ec6685e`, `e215ef4c` | the test `smp-clock-test` (`tests/sources/smp-clock-test/`)       |

**The fault:** on RISC-V, `hrclock.now()` was the tick count plus the time since
the last tick. Hart 0 changes the two one after the other; another hart that read
the clock between them saw it go back by almost one tick (1 ms). Hart 0 was not
affected, nor were boards that run the kernel on one hart.

**The fix:** the platform timer, which all harts share and which never goes back,
as the AArch64, AArch32 and RP2350 Cortex-M ports already do.

**The test** has one reader on each hart, first together, then each alone. It is
registered for `qemu-riscv32` and `qemu-riscv64` (with two harts, the only test
there that has them), `riscv-pico2` and `riscv-pico2-rp2350b-psram`.

| Where                                   | Without the fix      | With the fix |
| --------------------------------------- | -------------------- | ------------ |
| QEMU, 32 and 64 bits                    | about 2,000 to 2,400 steps back | 0 |
| WeAct RP2350 board and RP2350-PiZero    | 1,023 steps back     | 0            |

**QEMU:** `qemu-riscv32` and `qemu-riscv64`, release and debug: 18 of 18 each.

The port builds for the other RISC-V boards. Not run with this change: the
VisionFive 2 Lite, which runs on four harts, the
single-hart RISC-V boards, and the rest of the Pico 2's RISC-V set.
