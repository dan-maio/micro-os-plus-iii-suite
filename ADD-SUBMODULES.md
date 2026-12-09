# The SMP work on a clone of the µOS++ IIIe Suite

An analysis of one idea: **clone the µOS++ IIIe Suite from GitHub
(`micro-os-plus/micro-os-plus-iii-suite`), point its `rtos` submodule at the SMP
kernel (`dan-maio/micro-os-plus-iii`, branch `smp-2026-11-27`), add the SMP
device packages that came from `dan-maio/micro-os-plus-iii-smp2`, and end with a
suite that configures, builds and tests exactly as
`~/Work_SMP/micro-os-plus-iii-smp-suite` does today.**

It says what changes, file by file, what must be done first in the kernel and
the other repositories, the order of the work, and what to decide. Written on
2026-12-04, from the state of the repositories on that day.

**Update, 2026-12-04:** phases 0 and 1 are done (the repositories are on
GitHub), and phases 2 to 5 were run as a trial in `/tmp`, with success:
section 13. Sections 2 to 9 describe the state before that, as the analysis was
written.

**Update, 2026-12-09:** the suite is now the `smp` branch of the fork
`dan-maio/micro-os-plus-iii-suite`, cloned as
`~/Work_SMP/micro-os-plus-iii-suite`; `~/Work_SMP/micro-os-plus-iii-smp-suite`
is the earlier local suite, and the names in this document refer to it. With
upstream's `package.json` of 2026-12-09, the five
`xpm link -C targets/devices/<name>` lines are no longer added: upstream's
`xpm-link-submodules` links every submodule with an `xpack` section. The current
procedure is `SMP-SUITE-FROM-UPSTREAM.md`.

## Contents

1. [The verdict](#1-the-verdict)
2. [Where things stand](#2-where-things-stand)
3. [What changes in the cloned suite](#3-what-changes-in-the-cloned-suite)
4. [The device packages: why not straight from smp2](#4-the-device-packages-why-not-straight-from-smp2)
5. [The kernel branch `smp-2026-11-27`](#5-the-kernel-branch-smp-2026-11-27)
6. [The procedure](#6-the-procedure)
7. [Acceptance: "works like now"](#7-acceptance-works-like-now)
8. [Decisions and risks](#8-decisions-and-risks)
9. [Compared with the current SMP suite](#9-compared-with-the-current-smp-suite)
10. [The repositories and branches on `dan-maio` afterwards](#10-the-repositories-and-branches-on-dan-maio-afterwards)
11. [Architecture ports and device packages: the difference](#11-architecture-ports-and-device-packages-the-difference)
12. [Will the clone give the result of `~/Work_SMP`?](#12-will-the-clone-give-the-result-of-work_smp)
13. [Done on 2026-12-04](#13-done-on-2026-12-04)

## 1. The verdict

The idea works, and it is the better long-term form of the SMP suite: the clone
shares the upstream suite's history, so upstream's later changes can be merged,
and the SMP changes could one day be offered back as pull requests. The present
SMP suite cannot do either: it is a new repository whose first commit copied the
upstream suite's files (`5915497`, from `5001966`).

Three things must be true before it can work, and two of them change the idea as
stated:

1. **The ports must be switched too, not only `rtos`.** The upstream suite's
   ports follow `micro-os-plus/*`, branch `xpack-development`: the Cortex-M and
   POSIX ports without the SMP support, and AArch32, AArch64 and RISC-V as empty
   placeholders. The SMP kernel does not build against them. All five must point
   at the `dan-maio` forks, branch `smp`.
2. **The device packages cannot come from smp2 as submodules.** In
   `dan-maio/micro-os-plus-iii-smp2` they are plain folders (`common/`,
   `aarch32/`, `cortexm/`), not repositories, and a submodule is always a whole
   repository. They must first become five repositories on GitHub (section 4);
   the five local repositories in `~/Work_SMP`, split out of smp2 on 2026-12-02,
   are ready to be pushed.
3. **Everything the suite records must be on GitHub.** A clone fetches each
   submodule from its URL, at the recorded commit. Today 13 kernel commits, one
   commit of each port and all five device packages exist only on this machine
   (section 2).

No source change is needed in the kernel for this: nothing in `rtos` refers to
the folder or the name of the suite it is in (section 5).

## 2. Where things stand

### 2.1 The two suites

|                      | Upstream suite (`micro-os-plus/micro-os-plus-iii-suite`)          | SMP suite (`~/Work_SMP/micro-os-plus-iii-smp-suite`) |
| -------------------- | ----------------------------------------------------------------- | ---------------------------------------------------- |
| Repository           | on GitHub; local clone in `~/TMP`                                 | new, local only, no remote                           |
| History              | upstream's, by Liviu Ionescu                                      | its own, from 2026-12-02                             |
| `rtos`               | `micro-os-plus/micro-os-plus-iii`, `xpack-development`            | local `micro-os-plus-iii`, `smp-2026-11-27`          |
| ports                | `micro-os-plus/*`, `xpack-development`                            | local clones of the `dan-maio` forks, `smp`          |
| `targets/devices/`   | empty ("reserved")                                                | five device packages, `smp`                          |
| third party          | six xPacks, `xpack-development`                                   | the same six, at the same commits, and lwIP          |
| `.github/workflows/` | none                                                              | `test-ci.yml`, `test-pr.yml`, `test-all.yml`         |
| remote `master`      | `a887105`, newer than the `eccc8e9` the SMP suite was copied from | —                                                    |

### 2.2 The repositories on GitHub and on this machine

| Repository                                                                          | GitHub                  | On this machine, not on GitHub                                                                                 |
| ----------------------------------------------------------------------------------- | ----------------------- | -------------------------------------------------------------------------------------------------------------- |
| kernel `dan-maio/micro-os-plus-iii`                                                 | `origin/smp-2026-11-27` | 10 commits in `~/Work_SMP/micro-os-plus-iii` (`e4fcace8`), and 3 more only in the suite's `rtos/` (`c39aa09b`) |
| ports `dan-maio/micro-os-plus-iii-{cortexm,posix-arch,aarch32,aarch64,riscv}`       | `origin/smp`            | 1 commit each (Step 4, the xCDL generation); the suite and the local repositories are at the same commits      |
| device packages `micro-os-plus-iii-devices-{bcm283x,rk3506,rp2xxx,stm32f4,storage}` | **no repository**       | the five repositories in `~/Work_SMP`, branch `smp` (22, 8, 7, 5 and 11 commits)                               |
| `dan-maio/micro-os-plus-iii-smp2`                                                   | `main`, up to date      | — ; the device folders last changed there on 2026-11-24                                                        |

The device repositories contain smp2's history of each folder, back to
2026-10-06, plus one commit made after the split (the Step 4 xCDL generation),
which smp2 does not have.

## 3. What changes in the cloned suite

Upstream suite files compared with the SMP suite's (`git ls-files`, then `cmp`),
apart from the submodules:

| File                                      | Upstream                                                                       | Needed for "works like now"                                                                                                                    |
| ----------------------------------------- | ------------------------------------------------------------------------------ | ---------------------------------------------------------------------------------------------------------------------------------------------- |
| `.gitmodules`                             | `rtos` and the ports on `micro-os-plus`, `xpack-development`; no devices       | the URLs and branches of section 6, phase 3; five devices added                                                                                |
| `package.json`                            | `xpm-link-submodules` links `rtos`, the 5 ports and the 6 third-party packages | **add** the five `xpm link -C targets/devices/<name>` lines; the name, description and repository URL are a decision (section 8)               |
| `package-lock.json`                       | —                                                                              | no change: the development dependencies are the same                                                                                           |
| `.github/workflows/*.yml`                 | none                                                                           | the SMP suite's three workflows, with their submodule step                                                                                     |
| `README.md`                               | the upstream suite                                                             | the submodule table and rule of the SMP suite                                                                                                  |
| `TODO.md`, `BUILD-AND-TEST.md` and `.pdf` | not there (the `~/TMP` clone has `BUILD-AND-TEST` as three local commits)      | copied from the SMP suite                                                                                                                      |
| `CLAUDE.md`                               | —                                                                              | identical in both, no change                                                                                                                   |
| `3rd-party/lwip/lwip`                     | not there                                                                      | **optional**: the builds use the kernel's own copy (`rtos/tests/third_party/lwip`, an identical subset); the submodule only records the source |

Nothing else differs: the maintenance scripts, the formatting configuration and
the editor settings are the upstream suite's in both.

## 4. The device packages: why not straight from smp2

A submodule records one commit of one repository and checks the whole of it out
at its path. In smp2 the device packages are folders of the superproject (its
submodules are only the five ports), so the possible ways are:

| Option                                           | How                                                                                                       | Result                                                                                                                                                                            |
| ------------------------------------------------ | --------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **A. Five repositories on GitHub (recommended)** | create `dan-maio/micro-os-plus-iii-devices-<name>`, push the `smp` branch of each `~/Work_SMP` repository | the suite records them like the ports; full history from 2026-10-06; includes the Step 4 commit                                                                                   |
| B. smp2 itself as the submodule                  | `targets/devices/<name>` → all of smp2                                                                    | wrong: each would check out the whole smp2 tree (a kernel copy and the ports) at the wrong level; the packages are not at the root, so `xpm link` and the builds cannot find them |
| C. Copy the folders into the suite               | plain files in `targets/devices/`                                                                         | breaks the suite's rule (no code of its own); loses the history and the separate versions                                                                                         |

If the `~/Work_SMP` repositories were lost, option A can be rebuilt from smp2:
`git subtree split --prefix=<smp2 folder> main` in a clone of smp2 gives back
the same commits (the split is deterministic: the same history gives the same
commit IDs), then the Step 4 commit must be made again (section 5.3).

| Package   | Folder in smp2                              |
| --------- | ------------------------------------------- |
| `bcm283x` | `common/micro-os-plus-iii-devices-bcm283x`  |
| `storage` | `common/micro-os-plus-iii-devices-storage`  |
| `rk3506`  | `aarch32/micro-os-plus-iii-devices-rk3506`  |
| `rp2xxx`  | `cortexm/micro-os-plus-iii-devices-rp2xxx`  |
| `stm32f4` | `cortexm/micro-os-plus-iii-devices-stm32f4` |

## 5. The kernel branch `smp-2026-11-27`

### 5.1 What the branch is

`smp-2026-11-27` is the integration of smp2's kernel folder into the kernel
repository: on top of the kernel's own history (shared with `origin/smp` up to
`1bd11138`, 2026-10-06) and four SMP fixes, the commits of 2026-11-29 bring in
smp2's `micro-os-plus-iii/` as of smp2's `beb3d92d` (2026-11-27), regrouped by
topic. The tree at `c8636f93` and smp2's folder have the same 2128 files, eight
of them changed by later fixes. Then come the documentation, the migration to
the suite's method (Steps 3 to 10, 2026-12-02) and three commits of 2026-12-03.

### 5.2 What must change in it: no source, only its publication

Checked in the branch (`git grep` outside the documents): no path to
`~/Work_SMP`, no suite name, no `smp2` reference. The parts that depend on the
suite are generic:

- `check-links` finds the suite with
  `git rev-parse --show-superproject-working-tree`, whatever its folder is
  called;
- `link-dependencies` links packages by their npm names
  (`@micro-os-plus/micro-os-plus-iii-devices-bcm283x`, …), which the device
  packages keep;
- the platforms find the device packages through
  `build/<config>/xpacks/@micro-os-plus/...`, not by a path into the suite.

What must be done:

1. **Bring the local repository level** with the suite's `rtos` (3 commits, a
   fast-forward):
   `git -C ~/Work_SMP/micro-os-plus-iii pull --ff-only ~/Work_SMP/micro-os-plus-iii-smp-suite/rtos smp-2026-11-27`.
2. **Push the 13 commits** to `dan-maio/micro-os-plus-iii`, `smp-2026-11-27`. Do
   not run `npm version` in it: its `postversion` script pushes every branch and
   tag.
3. **Documents only**: eight of its Markdown files name
   `micro-os-plus-iii-smp-suite` or `~/Work_SMP` (`CHANGELOG.md`, `CLAUDE.md`,
   `README-MAINTAINER.md`, `docs/posix-arch-port.md` and four in `docs/tests/`).
   If the new suite keeps that name, they stay correct; if it takes another,
   they are edited in one commit.

### 5.3 The ports and the device packages

- The five ports: push the one Step 4 commit of each to `origin/smp`. No other
  change.
- The five device packages: create the repositories, add `origin`, push `smp`
  (section 4, option A). Their `package.json` names and versions stay. Their
  `package.json` already name a repository, but under `micro-os-plus`
  (`https://github.com/micro-os-plus/micro-os-plus-iii-devices-<name>.git`),
  which does not exist: either change it to the `dan-maio` repository in one
  commit each, or keep it as the intended upstream home (section 8).

## 6. The procedure

The commands are given for review, not to run as they stand: phase 1 publishes,
which is the decision of `TODO.md` item 2.

### Phase 0 — make the local repositories complete

```sh
git -C ~/Work_SMP/micro-os-plus-iii pull --ff-only \
  ~/Work_SMP/micro-os-plus-iii-smp-suite/rtos smp-2026-11-27
# every repository on its branch, nothing uncommitted
```

### Phase 1 — publish what the suite will record

```sh
git -C ~/Work_SMP/micro-os-plus-iii push origin smp-2026-11-27
for p in cortexm posix-arch aarch32 aarch64 riscv; do
  git -C ~/Work_SMP/micro-os-plus-iii-$p push origin smp
done
for d in bcm283x rk3506 rp2xxx stm32f4 storage; do
  # after creating dan-maio/micro-os-plus-iii-devices-$d on GitHub (empty)
  git -C ~/Work_SMP/micro-os-plus-iii-devices-$d remote add origin \
    https://github.com/dan-maio/micro-os-plus-iii-devices-$d.git
  git -C ~/Work_SMP/micro-os-plus-iii-devices-$d push -u origin smp
done
```

### Phase 2 — the clone

A clone of `micro-os-plus/micro-os-plus-iii-suite` cannot be pushed back there.
Either fork it on GitHub (`dan-maio/micro-os-plus-iii-suite`) and clone the
fork, keeping upstream as a second remote, or clone upstream and push it to a
new repository under its own name (section 8):

```sh
git clone https://github.com/dan-maio/micro-os-plus-iii-suite.git \
  micro-os-plus-iii-smp-suite
cd micro-os-plus-iii-smp-suite
git remote add upstream https://github.com/micro-os-plus/micro-os-plus-iii-suite.git
git switch -c smp            # the SMP suite's branch; master follows upstream
```

### Phase 3 — the submodules

Change the URL and the branch of `rtos` and of the five ports, then add the five
device packages:

```sh
set_sm() {  # path url branch
  git config -f .gitmodules submodule."$1".url "$2"
  git config -f .gitmodules submodule."$1".branch "$3"
}
set_sm rtos https://github.com/dan-maio/micro-os-plus-iii.git smp-2026-11-27
set_sm targets/architectures/cortexm         https://github.com/dan-maio/micro-os-plus-iii-cortexm.git    smp
set_sm targets/architectures/synthetic-posix https://github.com/dan-maio/micro-os-plus-iii-posix-arch.git smp
set_sm targets/architectures/aarch32         https://github.com/dan-maio/micro-os-plus-iii-aarch32.git    smp
set_sm targets/architectures/aarch64         https://github.com/dan-maio/micro-os-plus-iii-aarch64.git    smp
set_sm targets/architectures/riscv           https://github.com/dan-maio/micro-os-plus-iii-riscv.git      smp
git submodule sync
git submodule update --init --remote rtos targets/architectures
for d in bcm283x rk3506 rp2xxx stm32f4 storage; do
  git submodule add -b smp \
    https://github.com/dan-maio/micro-os-plus-iii-devices-$d.git targets/devices/$d
done
# optional: lwIP at its release tag
git submodule add https://github.com/lwip-tcpip/lwip.git 3rd-party/lwip/lwip
git -C 3rd-party/lwip/lwip checkout STABLE-2_2_1_RELEASE
```

Then set every SMP submodule to the commit the present SMP suite records, so
that the two suites are equal (section 7):

```sh
# for each SMP submodule: the commit from the present suite
git -C ~/Work_SMP/micro-os-plus-iii-smp-suite submodule status
git -C <path> checkout <that commit>
```

The third-party submodules stay at the commits the upstream suite records: the
SMP suite uses the same ones.

### Phase 4 — the suite's own files

- `package.json`: the five `xpm link -C targets/devices/<name>` lines in
  `xpm-link-submodules`; the name and the repository URL (section 8).
- `.github/workflows/`: the three files of the SMP suite.
- `README.md`, `TODO.md`, `BUILD-AND-TEST.md` and `.pdf`: from the SMP suite,
  without its "Local for now" section, which no longer applies.
- One commit for the submodules, one for the files, as the submodule rule asks.

### Phase 5 — make it the active suite, and test

```sh
npm install
npm --prefix rtos/tests install
xpm run xpm-link-submodules          # the machine-wide links now point here
xpm run install-ci -C rtos/tests
xpm run link-dependencies-ci -C rtos/tests
xpm run check-links -C rtos/tests
xpm run test-ci -C rtos/tests
```

`xpm run xpm-link-submodules` moves the machine-wide links away from
`~/Work_SMP/micro-os-plus-iii-smp-suite`: from then on, building there fails
`check-links` until it is run there again. One suite is active at a time.

## 7. Acceptance: "works like now"

The new suite works like the present one when it records the same commits and
links the same way. Checked, in this order:

1. **The same commits.** `git submodule status` in both suites lists the same
   commit for every path (the new one has no `3rd-party/lwip/lwip` if it was
   left out).
2. **The links.** `xpm run check-links -C rtos/tests` passes in the new suite
   and fails in the old one.
3. **The same build.** For the 32 debug configurations, `compile_commands.json`
   and `ctest -N -V` equal the present suite's, apart from the suite's own path:
   the equivalence check of Chapter 24 (`BUILD-AND-TEST.md`).
4. **The tests.** `test-ci` passes (native, QEMU); every board platform builds;
   one board run by hand, for example `aarch64-rpi4b` with `eth-tcp-server`.
5. **A fresh clone elsewhere.** `git clone --recurse-submodules` of the new
   suite, without `protocol.file.allow`: this is what the local URLs prevent
   today, and the proof that the GitHub repositories are complete.

## 8. Decisions and risks

| Point                               | What to decide or watch                                                                                                                                                                                                                                                             |
| ----------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Publishing                          | Phase 1 puts the kernel's, the ports' and the device packages' commits on GitHub; it is `TODO.md` item 2, not decided yet                                                                                                                                                           |
| The suite's GitHub home             | a fork `dan-maio/micro-os-plus-iii-suite` (history shared, pull requests possible), or a new `dan-maio/micro-os-plus-iii-smp-suite` (the name `package.json` and the kernel's documents already use); with a fork, the SMP work goes on a branch (`smp`), `master` follows upstream |
| Upstream has moved                  | the remote `master` is at `a887105`, the SMP suite was copied from `eccc8e9`: review what changed (it may touch `package.json`, the scripts or the workflows) before phase 4                                                                                                        |
| Upstream's `rtos` fix               | the `~/TMP` clone has a local commit pointing `rtos` at a fix branch (`791641b`, configs-boards); with the SMP kernel it does not apply                                                                                                                                             |
| One active suite                    | the machine-wide `xpm link` registrations follow the last `xpm-link-submodules`; keep the old suite until the new one passes section 7, then retire it                                                                                                                              |
| Detached heads                      | `git submodule update` leaves each submodule detached; switch to its branch before committing in it                                                                                                                                                                                 |
| Pointer before push                 | never record a submodule commit that is not pushed: the workflows and every clone would fail on it                                                                                                                                                                                  |
| Not in Git                          | the Wi-Fi firmware (VisionFive 2 Lite, MangoPi), the WCH and Raspberry Pi OpenOCDs, the probe and Wi-Fi settings: needed for the boards whatever suite (`TODO.md` item 1)                                                                                                           |
| The device packages' repository URL | their `package.json` names `micro-os-plus/micro-os-plus-iii-devices-<name>`, not the `dan-maio` repositories they will be pushed to                                                                                                                                                 |
| lwIP                                | not needed by the builds; keep it only to record the source of the kernel's copy                                                                                                                                                                                                    |
| The upstream suite's own submodules | the third-party commits must stay the ones the SMP suite tested; `npm run update-submodules` would move them to their latest `xpack-development` — limit it to `rtos targets`                                                                                                       |

## 9. Compared with the current SMP suite

|                           | Current (`~/Work_SMP`, new repository)    | Clone of the upstream suite          |
| ------------------------- | ----------------------------------------- | ------------------------------------ |
| History                   | its own, 20 commits (2026-12-02 to 12-04) | upstream's, plus the SMP commits     |
| Upstream changes          | copied by hand                            | merged (`git merge upstream/master`) |
| Pull requests to upstream | not possible                              | possible, from the branch            |
| Submodule URLs            | local paths, this machine only            | GitHub, anywhere                     |
| Workflows                 | cannot run                                | run on GitHub                        |
| Needs publishing first    | no                                        | yes (phase 1)                        |

The present suite need not be thrown away: its recorded commits are the
reference of section 7, and its `TODO.md` and documents move over unchanged.

## 10. The repositories and branches on `dan-maio` afterwards

What GitHub holds under `dan-maio` once the procedure of section 6 is carried
out, with the suite as a fork (the recommended option of section 8). Nothing of
it exists yet.

### 10.1 Existing repositories: one branch gains commits, the others stay

| Repository                                | Branch the suite uses | What is pushed                                                                                           | Other branches                                                                      |
| ----------------------------------------- | --------------------- | -------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------- |
| `dan-maio/micro-os-plus-iii` (the kernel) | `smp-2026-11-27`      | the 13 local commits: the migration to the suite's method (2026-12-02) and the three fixes of 2026-12-03 | `smp`, `xpack`, `xpack-development`, `align/smp-upstream` and the others: unchanged |
| `dan-maio/micro-os-plus-iii-cortexm`      | `smp`                 | 1 commit (the xCDL generation)                                                                           | unchanged                                                                           |
| `dan-maio/micro-os-plus-iii-posix-arch`   | `smp`                 | 1 commit                                                                                                 | unchanged                                                                           |
| `dan-maio/micro-os-plus-iii-aarch32`      | `smp`                 | 1 commit                                                                                                 | unchanged                                                                           |
| `dan-maio/micro-os-plus-iii-aarch64`      | `smp`                 | 1 commit                                                                                                 | unchanged                                                                           |
| `dan-maio/micro-os-plus-iii-riscv`        | `smp`                 | 1 commit                                                                                                 | unchanged                                                                           |
| `dan-maio/micro-os-plus-iii-smp2`         | `main`                | nothing                                                                                                  | the archive the kernel branch and the device packages came from                     |

### 10.2 Five new repositories, one branch each (`smp`, the default)

| New repository                               | Contents                    |
| -------------------------------------------- | --------------------------- |
| `dan-maio/micro-os-plus-iii-devices-bcm283x` | 22 commits, from 2026-10-06 |
| `dan-maio/micro-os-plus-iii-devices-rk3506`  | 8 commits                   |
| `dan-maio/micro-os-plus-iii-devices-rp2xxx`  | 7 commits                   |
| `dan-maio/micro-os-plus-iii-devices-stm32f4` | 5 commits                   |
| `dan-maio/micro-os-plus-iii-devices-storage` | 11 commits                  |

Pushed from the `~/Work_SMP` repositories as they are: smp2's history of each
folder, plus the one xCDL commit made after the split.

### 10.3 The suite: a fork, `dan-maio/micro-os-plus-iii-suite`, two branches

| Branch   | What it is                                                                                                                                                                          |
| -------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `master` | the same as upstream's `master`, never changed by hand; only updated from upstream, to bring its changes in                                                                         |
| `smp`    | the SMP suite: `master` plus the SMP commits (`.gitmodules` pointing at the repositories above, the five device packages added, `package.json`, the three workflows, the documents) |

What the `smp` branch records:

```text
dan-maio/micro-os-plus-iii-suite   (branch smp)
├── rtos                       → dan-maio/micro-os-plus-iii                    smp-2026-11-27
├── targets/architectures/
│   ├── cortexm                → dan-maio/micro-os-plus-iii-cortexm            smp
│   ├── synthetic-posix        → dan-maio/micro-os-plus-iii-posix-arch         smp
│   ├── aarch32                → dan-maio/micro-os-plus-iii-aarch32            smp
│   ├── aarch64                → dan-maio/micro-os-plus-iii-aarch64            smp
│   └── riscv                  → dan-maio/micro-os-plus-iii-riscv              smp
├── targets/devices/
│   ├── bcm283x                → dan-maio/micro-os-plus-iii-devices-bcm283x    smp
│   ├── rk3506                 → dan-maio/micro-os-plus-iii-devices-rk3506     smp
│   ├── rp2xxx                 → dan-maio/micro-os-plus-iii-devices-rp2xxx     smp
│   ├── stm32f4                → dan-maio/micro-os-plus-iii-devices-stm32f4    smp
│   └── storage                → dan-maio/micro-os-plus-iii-devices-storage    smp
└── 3rd-party/                 → xpack-3rd-party/*, lwip-tcpip/lwip  (not dan-maio; unchanged)
```

Each arrow is one exact commit, the same ones the `~/Work_SMP` suite records
today; the branch name says which branch an update follows.

### 10.4 The alternative: a new repository

`dan-maio/micro-os-plus-iii-smp-suite`, with one branch, `master`, holding what
10.3 calls `smp`. Simpler, but it does not share upstream's history: no merges
from upstream, no pull requests to it. The kernel's documents and the SMP
suite's `package.json` already use this name; with the fork, they are edited
once.

### 10.5 In total

Six existing repositories gain a few commits on one branch each, five device
repositories are created, and one fork (or one new repository) holds the suite.
No new branch anywhere, except the suite's `smp`.

## 11. Architecture ports and device packages: the difference

The two kinds of repository the suite gathers under `targets/` do different
jobs, at different levels, and they are not the same kind of repository on
GitHub.

### 11.1 What they contain

|                              | Architecture ports, `dan-maio/micro-os-plus-iii-{cortexm,posix-arch,aarch32,aarch64,riscv}`                                                                                                                                                                                                                          | Device packages, `dan-maio/micro-os-plus-iii-devices-{bcm283x,rk3506,rp2xxx,stm32f4,storage}`                                                                                                                                                                                                                                   |
| ---------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Adapt the kernel to          | a **CPU architecture**: Arm Cortex-M, AArch32, AArch64, RISC-V, or the host (POSIX)                                                                                                                                                                                                                                  | a **chip or a peripheral**: a SoC's registers and on-chip devices, or a driver                                                                                                                                                                                                                                                  |
| Typical contents             | the port contract the kernel includes by fixed path (`rtos/port/os-decls.h`, `os-inlines.h`, `os-core.cpp`). AArch64's, for example: `context_switch.cpp`, `exception_handler.cpp`, `handlers.cpp`, `smp_secondary.cpp`, `mmu.hpp`, the Arm timer, semihosting. RISC-V's: CLINT, PFIC, the atomics (`riscv-amo.hpp`) | `bcm283x`: the BCM2837 and BCM2711 SoCs (Pi Zero 2 W, Pi 3 B, Pi 4 B), their SD and USB drivers for AArch32 and AArch64; `rk3506`: the Luckfox Lyra's SoC; `rp2xxx`: the RP2040 and RP2350 headers and system code; `stm32f4`: the STM32F4 SoCs; `storage`: chip-independent SD-card code, and the card as a POSIX block device |
| How many an application uses | **exactly one**: the kernel does not build without it                                                                                                                                                                                                                                                                | **none, one or several**: a Pi build uses `bcm283x` and `storage`, a Pico build `rp2xxx`, a QEMU build none                                                                                                                                                                                                                     |
| Used by                      | the kernel itself, through the port contract                                                                                                                                                                                                                                                                         | the board platforms and their tests, through the drivers they call                                                                                                                                                                                                                                                              |

The kernel runs **on** an architecture through its port; a board **uses** device
packages to reach the hardware around the CPU.

### 11.2 How they depend on each other

A device package may be specific to an architecture: `bcm283x` has
`drivers/aarch32` and `drivers/aarch64`, because the same SoC runs in both
modes. A port knows nothing of the devices, and the devices do not implement the
port contract. A change to a port affects every board of that architecture; a
change to a device package, only the boards built on that chip.

### 11.3 On GitHub

|                                | Ports                                                                                                                                                                                                            | Device packages                                                                              |
| ------------------------------ | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------- |
| On GitHub                      | yes, in the `dan-maio` account; the SMP work on their `smp` branch                                                                                                                                               | **no**: created by the procedure of section 6                                                |
| Counterpart at `micro-os-plus` | yes: `cortexm` is a fork with `upstream` set; upstream also has `posix-arch`, `aarch32`, `aarch64` and `riscv` (the last three empty placeholders), and the local clones of these four have no `upstream` remote | **none**: the upstream suite's `targets/devices/` is empty ("reserved")                      |
| History                        | the port's own repository history, plus the SMP commits                                                                                                                                                          | each one's history as a folder of smp2 (from 2026-10-06), extracted with `git subtree split` |
| In the suite                   | `targets/architectures/<name>`                                                                                                                                                                                   | `targets/devices/<name>`                                                                     |

The ports are SMP versions of repositories upstream already has; the device
packages are new code with no upstream equivalent. That is also why their
`package.json` naming `micro-os-plus/...-devices-*` repositories, which do not
exist, is a decision before publishing (section 8).

## 12. Will the clone give the result of `~/Work_SMP`?

Yes, when four conditions hold: the clone then builds and tests exactly as
`~/Work_SMP/micro-os-plus-iii-smp-suite` does today. The repository itself is
not identical (another history, other suite files); what is compiled and tested
is.

### 12.1 Why

A suite contains no code of its own: everything compiled comes from the
submodules, and each submodule is fixed at one exact commit. If the clone
records **the same commits** as the `~/Work_SMP` suite, it has, byte for byte,
the same kernel, ports and device packages, and the same test system, which
lives in `rtos/tests`, inside the kernel.

### 12.2 The four conditions

1. **The same commits, not only the same branches.** Set each submodule to the
   commit the `~/Work_SMP` suite records (`git submodule status` there), not to
   "the latest `smp`". The **third-party** submodules too: upstream's `master`
   has moved since the SMP suite was copied (`eccc8e9` → `a887105`) and may
   record other commits for them; if it does, set them back to the ones tested
   here.
2. **The suite's own files.** `package.json` must link the five device packages
   in `xpm-link-submodules`: without those lines the 14 platforms that need them
   (`synthetic-posix`, the default native tests, among them) fail at
   `link-dependencies`. And the three workflows and the documents.
3. **Everything pushed first.** The clone fetches every submodule from GitHub:
   the 13 kernel commits, the five port commits and the five device repositories
   must be there, or `git submodule update` fails on the missing commits.
4. **What no repository holds, made again on the machine:**
   - the Wi-Fi firmware files (VisionFive 2 Lite, MangoPi);
   - the WCH OpenOCD and the Raspberry Pi OpenOCD;
   - the probe and Wi-Fi settings in the build caches;
   - `npm install`, `xpm install` and the build folders;
   - `xpm run xpm-link-submodules` in the clone, which also makes it the active
     suite instead of `~/Work_SMP`.

### 12.3 How to know it worked

Section 7: the same commits in `git submodule status` of both suites;
`check-links` passing in the clone; the same compile and CTest commands for the
32 configurations; `test-ci` passing; and a fresh clone on another machine
working without `protocol.file.allow`. The first and the third prove it is **the
same** as `~/Work_SMP`, not only something that also passes.

## 13. Done on 2026-12-04

### 13.1 Published (phases 0 and 1)

- `~/Work_SMP/micro-os-plus-iii` fast-forwarded to the suite's `rtos`
  (`c39aa09b`).
- Scanned the commits to publish for the Wi-Fi credentials and tokens: none.
- Pushed, all fast-forwards; GitHub then equal to the local branches:

| Repository (`dan-maio/…`)                         | Branch           | Pushed                           |
| ------------------------------------------------- | ---------------- | -------------------------------- |
| `micro-os-plus-iii`                               | `smp-2026-11-27` | 13 commits, `432cc031..c39aa09b` |
| `micro-os-plus-iii-cortexm`                       | `smp`            | `196f336..9a29944`               |
| `micro-os-plus-iii-posix-arch`                    | `smp`            | `95c5487..7792932`               |
| `micro-os-plus-iii-aarch32`                       | `smp`            | `e8165dd..2bedd46`               |
| `micro-os-plus-iii-aarch64`                       | `smp`            | `dd429d6..b258191`               |
| `micro-os-plus-iii-riscv`                         | `smp`            | `87ea472..e3bb155`               |
| `micro-os-plus-iii-devices-bcm283x` (new, public) | `smp`, default   | `d95a58f`                        |
| `micro-os-plus-iii-devices-rk3506` (new, public)  | `smp`, default   | `ce44e83`                        |
| `micro-os-plus-iii-devices-rp2xxx` (new, public)  | `smp`, default   | `45fb301`                        |
| `micro-os-plus-iii-devices-stm32f4` (new, public) | `smp`, default   | `578abea`                        |
| `micro-os-plus-iii-devices-storage` (new, public) | `smp`, default   | `f1562d0`                        |

- The `~/Work_SMP` suite's `.gitmodules` now points at these GitHub URLs
  (`git submodule sync`); every commit it records is on its branch on GitHub,
  and it no longer needs `protocol.file.allow`.

### 13.2 The trial clone (phases 2 to 5)

In `/tmp/micro-os-plus-iii-suite`, not published:

1. `git clone https://github.com/micro-os-plus/micro-os-plus-iii-suite.git`, at
   upstream's `master` `a887105`; a local branch `smp`.
2. `rtos` and the five ports replaced, the commands of the form

   ```sh
   git rm -f rtos && rm -rf .git/modules/rtos &&
     git submodule add -b smp-2026-11-27 https://github.com/dan-maio/micro-os-plus-iii.git rtos
   git rm -f targets/architectures/cortexm && rm -rf .git/modules/targets/architectures/cortexm &&
     git submodule add -b smp https://github.com/dan-maio/micro-os-plus-iii-cortexm.git targets/architectures/cortexm
   ```

   then the five device packages (`git submodule add -b smp …`) and lwIP at
   `STABLE-2_2_1_RELEASE`.

3. **All 18 submodules at the commits the `~/Work_SMP` suite records**, the
   third-party ones included (upstream's four newer commits did not move them).
4. `package.json`: the five `xpm link -C targets/devices/<name>` lines.
   Upstream's newer `package.json` (`git-submodule-urls`) needed no other
   change.
5. `npm install`, `xpm run xpm-link-submodules`, `install-ci`,
   `link-dependencies-ci`, `check-links`: all passed.

| Test                                                                            | Result                                                             |
| ------------------------------------------------------------------------------- | ------------------------------------------------------------------ |
| `test-ci`, native GCC and clang, debug and release                              | 80 of 80 passed                                                    |
| `test-ci`, QEMU Cortex-M0, M3, M7F, 2×Cortex-M33, debug and release             | 26 of 26 passed                                                    |
| `aarch64-rpi4b-cmake-gcc-debug` under QEMU (AArch64 port, `bcm283x`, `storage`) | 29 passed, 3 skipped (they need a network or a USB host), 0 failed |

Afterwards `xpm run xpm-link-submodules` was run again in `~/Work_SMP`, the
active suite.

### 13.3 What is left

- Done the same day: the fork `dan-maio/micro-os-plus-iii-suite` (its `master`
  equal to upstream's `a887105`), and its branch `smp` pushed from the trial
  clone: the two commits of 13.2, then the suite's own files (phase 4): the
  three workflows (on pushes and pull requests to `smp`), `TODO.md`,
  `BUILD-AND-TEST`, this document, and the SMP's `README.md` as `README-SMP.md`
  (upstream's `README.md` and `.claude/project.md` kept, so that merges from
  upstream stay simple).
- The `~/Work_SMP` suite stays a separate local repository (its own history, no
  remote); the fork's `smp` is the published form of the same submodule commits.
- Left: enable Actions on the fork; the device packages' `package.json`
  repository URL (section 8).

### 13.4 Upstream's `development` merged (2026-12-05)

The fork follows upstream's `development` branch from now on: the fork's
`development` mirrors upstream's, and `smp` takes upstream's work by merging
upstream's `development` (`HOWTO.md` section 3).

The first merge brought 14 upstream commits: the `tests/sources`, `helpers/top`,
`helpers/tests`, `targets/devices/qemu-cortexm` and
`targets/devices/stm32f411ret6-cubemx` submodules, a newer `arm-cmsis-core`
(only its `package.json` changed), the regenerated maintenance scripts
(`xcdl-export`, the formatters, their templates) and `.claude/` skills, and
changes to `package.json`, `README.md` and `.claude/project.md`. The conflicts
were in `.gitmodules` and `package.json` (resolved as the union of both sides)
and in the `rtos` pointer (the SMP kernel kept). The new submodules are
registered by `xpm-link-submodules`; the SMP tests do not use them yet.

A trial of the procedure of section 6, rebuilt from upstream's suite in `/tmp`
on the same day, is recorded in `HOWTO.md` section 3.1.
