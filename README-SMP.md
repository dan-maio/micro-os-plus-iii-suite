# The µOS++ IIIe SMP Suite

This repository gathers the **SMP fork of µOS++ IIIe** as submodules, so that it
is configured, built and tested the way the upstream
[µOS++ IIIe Suite](https://github.com/micro-os-plus/micro-os-plus-iii-suite)
does: Git submodules, npm, `xpm` and xPacks, xCDL, CMake, Ninja and CTest.

The suite contains no library code of its own. Each project keeps its own
repository and history; this repository records **which commit of each project
goes with which**, and that record is the reason it exists.

The whole chain is explained in [`BUILD-AND-TEST.md`](BUILD-AND-TEST.md), whose
Chapter 24 is the plan this repository implements.

## The submodules

| Path                                                                                                  | Project                                                                                                          | Branch                                              |
| ----------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------- | --------------------------------------------------- |
| `rtos/`                                                                                               | `micro-os-plus-iii`, the SMP kernel; the tests are in `rtos/tests/`                                              | `smp-2026-11-27`                                    |
| `targets/architectures/cortexm/`                                                                      | `micro-os-plus-iii-cortexm`                                                                                      | `smp`                                               |
| `targets/architectures/synthetic-posix/`                                                              | `micro-os-plus-iii-posix-arch`                                                                                   | `smp`                                               |
| `targets/architectures/aarch32/`                                                                      | `micro-os-plus-iii-aarch32`                                                                                      | `smp`                                               |
| `targets/architectures/aarch64/`                                                                      | `micro-os-plus-iii-aarch64`                                                                                      | `smp`                                               |
| `targets/architectures/riscv/`                                                                        | `micro-os-plus-iii-riscv`                                                                                        | `smp`                                               |
| `targets/devices/bcm283x/`                                                                            | `micro-os-plus-iii-devices-bcm283x`                                                                              | `smp`                                               |
| `targets/devices/esp32/`                                                                              | `micro-os-plus-iii-devices-esp32`                                                                                | `smp`                                               |
| `targets/devices/rk3506/`                                                                             | `micro-os-plus-iii-devices-rk3506`                                                                               | `smp`                                               |
| `targets/devices/rp2xxx/`                                                                             | `micro-os-plus-iii-devices-rp2xxx`                                                                               | `smp`                                               |
| `targets/devices/stm32f4/`                                                                            | `micro-os-plus-iii-devices-stm32f4`                                                                              | `smp`                                               |
| `targets/devices/storage/`                                                                            | `micro-os-plus-iii-devices-storage`                                                                              | `smp`                                               |
| `external/arm/arm-cmsis-core/`                                                                        | `arm-cmsis-core-xpack`                                                                                           | `xpack-development`, at the upstream suite's commit |
| `external/arm/arm-cmsis-rtos-validator/`                                                              | `arm-cmsis-rtos-validator-xpack`                                                                                 | the same                                            |
| `external/chan/chan-fatfs/`                                                                           | `chan-fatfs-xpack`                                                                                               | the same                                            |
| `external/libucontext/libucontext/`                                                                   | `libucontext-xpack`                                                                                              | the same                                            |
| `external/segger/segger-rtt/`                                                                         | `segger-rtt-xpack`                                                                                               | the same                                            |
| `external/segger/segger-system-view/`                                                                 | `segger-system-view-xpack`                                                                                       | the same                                            |
| `3rd-party/lwip/lwip/`                                                                                | lwIP, at `STABLE-2_2_1_RELEASE`; the kernel's `tests/third_party/lwip/` is an identical subset of it (154 files) | `master`                                            |
| `targets/devices/qemu-cortexm/`, `targets/devices/stm32{f411ret6,f767zit6,h533ret6,h745zit6}-cubemx/` | upstream's device packages; not yet used by the SMP tests                                                        | `xpack-development`                                 |
| `tests/sources/`                                                                                      | upstream's test sources (`micro-os-plus-iii-tests-xpack`); the SMP tests are in `rtos/tests/`                    | `xpack-development`                                 |
| `helpers/top/`, `helpers/tests/`                                                                      | upstream's maintenance helpers                                                                                   | `master`                                            |

### The submodule rule

- The ports and the device packages follow their `smp` branch; the kernel
  follows its integration branch, today `smp-2026-11-27`.
- The recorded commits are the ones that were tested together. A change is
  committed **inside** the submodule first, then the new pointer is committed
  **here**, as a separate commit.
- The third-party packages stay at their recorded commits (lwIP at its release
  tag, which no branch follows). Update only the SMP projects:
  `node maintenance/scripts/update-submodules.mjs --dry-run rtos targets`, then
  the same without `--dry-run`. Without the paths the script would also move
  lwIP to its `master`.
- A submodule is checked out on a detached head; switch it to its branch
  (`git -C rtos switch smp-2026-11-27`) before committing in it.

### Where the submodules come from

The SMP submodules point at their GitHub repositories, under `dan-maio`,
published on 2026-12-04: the kernel (`micro-os-plus-iii`, branch
`smp-2026-11-27`), the five ports and the device packages (branch `smp`).
The device packages were made into repositories on 2026-12-02, with their
history extracted from the `micro-os-plus-iii-smp2` superproject
(`git subtree split`, which gave back their original commits); `esp32` was
added on 2026-12-13, from the WeAct ESP32-C6-A board work. The third-party
packages come from their public repositories.

This suite is the `smp` branch of `dan-maio/micro-os-plus-iii-suite`, a fork of
`micro-os-plus/micro-os-plus-iii-suite`. The fork follows upstream's
`development` branch: its `development` mirrors upstream's, and `smp` is
upstream's `development` plus the SMP commits. Every working session starts with
the working procedure of `HOWTO.md` section 3.2: update the fork's `development`
from upstream's, merge it into `smp`, bring every submodule in recursively,
verify (and if needed update) the configuration, build and test system, and only
then run the tests. Every change to the JSON files, to xCDL and to xpm follows
upstream's philosophy and implementation (section 3.2, step 4). The merge of
2026-12-05 brought upstream's `tests/sources`, `helpers/top`, `helpers/tests`,
`targets/devices/qemu-cortexm` and `targets/devices/stm32f411ret6-cubemx`
submodules, which the SMP tests do not use yet, and upstream's maintenance
scripts (`ADD-SUBMODULES.md`, sections 10 and 13). The merge of 2026-12-09
(upstream's `b672fc4`, `SMP-SUITE-FROM-UPSTREAM.md` chapter 5) brought
upstream's renamed repositories (`micro-os-plus-iii-rtos-xpack`,
`micro-os-plus-iii-architecture-<name>-xpack`, `micro-os-plus-iii-tests-xpack`;
the SMP entries keep their `dan-maio` repositories), three more STM32 device
submodules, the `foreach-submodule` script, and the one-line
`xpm-link-submodules` action, which links every submodule with an `xpack`
section, the SMP device packages included, so the SMP no longer adds lines
to it. The merge of 2026-12-13 (upstream's `cae61f0`) brought upstream's
µTest++ (`libraries/micro-test-plus`), its Raspberry Pi device package and
the Pico SDK xPack (`targets/devices/raspberrypi`,
`3rd-party/raspberrypi/pico-sdk`), the website helper (`helpers/website`),
none of them used by the SMP tests yet, newer third-party and helper
commits, and three renamed npm scripts (`install-submodules`,
`link-helper-submodules`, `generate-top-commons-submodules`). The merge of
2026-12-19 (upstream's `39a29c9`) moved the third-party submodules from
`3rd-party/` to `external/` (lwIP stays in `3rd-party/lwip/lwip`), updated
them to versions with renamed CMake targets and split `libucontext`
components (`xpack-3rd-party::arm-cmsis-core-cortexm`,
`xpack-3rd-party::chan-fatfs`, `xpack-3rd-party::arm-cmsis-rtos-validator`,
`xpack-segger::rtt`, `xpack-segger::system-view`,
`xpack-3rd-party::libucontext-{x86,arm64}`), and added upstream's top-level
`tests` project. Upstream's new `xpm-link-submodules` selects submodules with
an `xpm-link` action, which the SMP submodules lack; the SMP `package.json`
keeps the `foreach-submodule.mjs --has-property=xpack -- xpm link` action,
which links every submodule with an `xpack` section. The SMP `rtos/tests`
CMake files and dependency versions were adapted to the new packages; all 36
configurations (486 tests, native and QEMU) passed on 2026-12-19. The merge
of 2026-12-30 (upstream's `dfa8177`) updated upstream's submodules and test
project; the `rtos` fork also merged upstream's `xpack-development`
(`116dd953`) and the five ports took contract version 2, with the kernel
package renamed to `@micro-os-plus/micro-os-plus-iii-rtos` and target
`micro-os-plus::iii-rtos` (old port aliases kept; the SMP tests and documents
were adapted, and the upstream documents moved to
`rtos/maintenance/docs/`). `README.md` and `.claude/project.md` are
upstream's, unchanged; this file
is the SMP's. Work on a submodule is done in it (or in its own clone next to
this folder), pushed to its GitHub branch, and only then recorded here: never
record a commit that is not pushed.

The 2026-12-30 test session passed all 36 emulated configurations (486
tests, 0 failed; two known intermittent QEMU cases passed on rerun), the
system-compiler pair (20 tests each, debug and release), and the hardware
sets: Pico 2 RISC-V 21/21, Pico 2 Arm 21/21, Raspberry Pi 4 B 22/22 (after
pinning the Pi test `main` threads to core 0 and routing AArch64 `printf`
through the port's UART writer), VisionFive 2 Lite 26/26 and AArch64
Raspberry Pi Zero 2 W 18/18.

## Getting started

The two everyday procedures, a fresh clone and an update from upstream, are in
`SMP-SUITE-SIMPLE.md`, step by step.

```sh
git clone -b smp https://github.com/dan-maio/micro-os-plus-iii-suite.git
cd micro-os-plus-iii-suite
git submodule update --init --recursive
npm install
npm --prefix rtos/tests install
xpm run xpm-link-submodules      # make this checkout the active suite
```

Then build and test as described in
[`rtos/maintenance/docs/tests/RUNNING-TESTS.md`](rtos/maintenance/docs/tests/RUNNING-TESTS.md).

### One active suite per machine

The packages reach the build folders the suite's way:
`xpm run xpm-link-submodules` registers every submodule with `xpm link` (a
machine-wide `.link` entry in `~/.local/xPacks/`), and
`xpm run link-dependencies --config <configuration>` (in `rtos/tests`) links a
configuration's packages through those entries. The entries are global, so **one
suite is active on a machine at a time**: the one where `xpm-link-submodules`
ran last. To switch to another checkout (for example the upstream suite in
`~/TMP/micro-os-plus-iii-suite`), run `xpm run xpm-link-submodules` at its root,
then `link-dependencies` again for its configurations.

`rtos/tests/scripts/check-links.sh` guards the rule: it runs first in every
`setup` and `build`, and fails when a build folder or a machine-wide link of a
package of this suite points into another checkout. `list-links.sh` (in
`rtos/tests`) shows where each dependency of each build folder resolves, and
`list-global-links.sh` the machine-wide entries.

## Continuous integration

The tests need the ports, the device packages and the third-party packages,
which exist only as submodules of this repository, so the SMP workflows are
here, in `.github/workflows/`:

| Workflow       | Trigger               | Runs (in `rtos/tests`)                                                         |
| -------------- | --------------------- | ------------------------------------------------------------------------------ |
| `test-ci.yml`  | push to `smp`         | `install-ci`, `link-dependencies-ci`, `check-groups`, `check-links`, `test-ci` |
| `test-pr.yml`  | pull request to `smp` | the same with `-selected`                                                      |
| `test-all.yml` | manual                | the same with `-all`                                                           |

Each one checks out the submodules, runs `npm ci`,
`xpm run xpm-link-submodules`, `npm --prefix rtos/tests ci` and
`xpm install -C rtos/tests`, and deletes the xPacks download cache first, as the
upstream suite's workflows do. They run on GNU/Linux (x64, Arm) and, since
2026-12-09, again on macOS (Intel, Arm), where the jobs are non-blocking
(`continue-on-error`): on macOS the SMP tests of the synthetic POSIX port still
fail (the secondary CPUs never run a thread), so the macOS results are shown but
do not decide the result of the run, and GitHub may cancel the Apple Silicon
jobs for lack of runners; see `MACOS-NATIVE-TESTS.md`. Windows is left out: the
port is not verified there. The boards need the hardware and are never run by a
workflow.

The workflows run on GitHub once this suite has a GitHub home; the SMP
submodules already point there. The same steps run locally on a fresh clone:

```sh
git clone --recurse-submodules <suite> fresh
cd fresh
npm ci
xpm run xpm-link-submodules
npm --prefix rtos/tests ci
xpm install -C rtos/tests
xpm run install-ci -C rtos/tests
xpm run link-dependencies-ci -C rtos/tests
xpm run check-groups -C rtos/tests
xpm run check-links -C rtos/tests
xpm run test-ci -C rtos/tests
```

Afterwards, run `xpm run xpm-link-submodules` in the checkout you work in, to
make it the active suite again.

The kernel's own workflows (`rtos/.github/workflows/`) are the upstream suite's,
unchanged; they run only on its `xpack` and `xpack-development` branches.

## Claude Code agent and skills

The SMP workflow is also written for Claude Code, in `.claude/`, next to the
upstream skills (which `npm run generate-top-commons` regenerates; the SMP files
below are not templates and are kept as they are):

| File                                                     | Purpose                                                                                                         |
| -------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------- |
| `.claude/agents/uos-suite-generator.md`                  | the agent: generate or update the suite, merge upstream's `development`, set up, run every QEMU and native test |
| `.claude/skills/smp-suite-setup/`                        | the clone with submodules and the one-time `npm`/`xpm` setup, with its checks                                   |
| `.claude/skills/smp-suite-merge-upstream/`               | `smp-merge-upstream.sh`, the usual conflicts, renamed targets, the kernel and port forks                        |
| `.claude/skills/smp-suite-qemu-tests/` (`run-latest.sh`) | every configuration of the `latest` group, one rerun of failed cases, the report                                |
| `.claude/skills/smp-suite-status/`                       | read-only checks: upstream, GitHub, submodule pointers, the `dan-maio` branch heads                             |
| `.claude/skills/smp-suite-commit/` (`check-secrets.sh`)  | commit and push only on approval, the credentials check, submodule before suite, the document rules             |
| `.claude/skills/smp-suite-hwd-tests/`                    | the boards, only on request, with the safety rules                                                              |

They follow `HOWTO.md`. To use them from the folder that holds the suite (for
example `~/Work_SMP`), link them into its `.claude/`:

```sh
mkdir -p .claude/agents .claude/skills
ln -s ../../micro-os-plus-iii-suite/.claude/agents/uos-suite-generator.md .claude/agents/
for d in micro-os-plus-iii-suite/.claude/skills/smp-suite-*; do
  ln -s ../../$d .claude/skills/
done
```

## Notes

- `npm run generate-top-commons` regenerates the common files (`CLAUDE.md`, the
  skills, the workflows) from `@xpack/npm-packages-helper`. Its current version
  also drops `"isSuite": true` from `maintenance/config/top-templates.json`, in
  the upstream suite as well; keep that line.
- The generator needs a `master` branch, which is why this repository uses
  `master`, as the upstream suite does.
- `BUILD-AND-TEST.md` describes the upstream suite; the SMP-specific parts are
  its Chapters 23 and 24.
