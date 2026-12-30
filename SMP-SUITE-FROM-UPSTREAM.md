# The SMP suite: how it was made, how to rebuild it, how to keep it up to date

This document explains, in plain words, how the latest SMP superproject on
GitHub, the **`smp` branch of `dan-maio/micro-os-plus-iii-suite`**, was made
from the upstream µOS++ IIIe Suite (`micro-os-plus/micro-os-plus-iii-suite`). It
then gives the commands, step by step, to build the same thing again from
upstream's **`development`** branch, and to keep it up to date while upstream
continues to change on its own. The last chapters list the inadvertences found
while writing it, and how to fix them.

Written on 2026-12-09, from the repositories as they were on that day. The merge
recipe of chapter 5 was tried on that day, in a scratch clone, against
upstream's `development` at `b672fc4`.

**Just the commands?** `SMP-SUITE-SIMPLE.md` has the two recipes, fresh clone
and update, step by step, without the explanations. This document is the
reference behind them.

## Contents

1. [In short](#1-in-short)
2. [The pieces](#2-the-pieces)
3. [How the SMP suite was made](#3-how-the-smp-suite-was-made)
4. [Rebuilding it from upstream's `development`, step by step](#4-rebuilding-it-from-upstreams-development-step-by-step)
5. [Keeping it up to date with upstream, step by step](#5-keeping-it-up-to-date-with-upstream-step-by-step)
6. [Inadvertences found, and their fixes](#6-inadvertences-found-and-their-fixes)
7. [Quick reference](#7-quick-reference)
8. [Quick start: a fresh clone, with upstream and the dan-maio repositories integrated](#8-quick-start-a-fresh-clone-with-upstream-and-the-dan-maio-repositories-integrated)
9. [When upstream is stable: integrating the SMP work into upstream](#9-when-upstream-is-stable-integrating-the-smp-work-into-upstream)

## 1. In short

- A **suite** (also called a superproject) contains almost no code. It is a list
  of pointers, the Git submodules, each one fixed at one exact commit of another
  repository: the kernel, the architecture ports, the device packages and the
  third-party packages. Its value is the record of **which commits work
  together**.
- The SMP suite is a **fork** of the upstream suite. Its `smp` branch is
  upstream's suite with six pointers changed (the kernel and the five ports
  point to the SMP versions under `dan-maio`), six pointers added (five SMP
  device packages and lwIP), and a few files of its own (workflows and
  documents).
- It was built on 2026-12-04 from upstream's **`master`** (`a887105`), and on
  2026-12-05 upstream's **`development`** was merged into it. Since then it
  follows `development`.
- Upstream keeps changing. On 2026-12-09 its `development` is 18 commits ahead
  of the last merge, with renamed repositories and a new way of linking the
  packages. Chapter 5 shows how to take those changes in without losing the SMP
  work.

## 2. The pieces

### 2.1 The upstream suite

`micro-os-plus/micro-os-plus-iii-suite`, maintained by Liviu Ionescu. Its
submodules follow the `xpack-development` branch of each project:

| Folder                                              | What                                                 | State upstream                |
| --------------------------------------------------- | ---------------------------------------------------- | ----------------------------- |
| `rtos/`                                             | the kernel, µOS++ IIIe                               | single-core, no SMP           |
| `targets/architectures/cortexm`, `synthetic-posix`  | the Cortex-M and POSIX ports                         | functional, no SMP            |
| `targets/architectures/aarch32`, `aarch64`, `riscv` | the other ports                                      | empty placeholders            |
| `targets/devices/qemu-cortexm`, `stm32…-cubemx`     | device packages                                      | not used by the SMP tests yet |
| `tests/sources`, `helpers/top`, `helpers/tests`     | upstream's test sources and helpers                  | added in `development`        |
| `external/…`                                        | CMSIS, FatFs, libucontext, SEGGER RTT and SystemView | used as they are              |

The SMP kernel does not build against upstream's ports, and upstream has no
packages for the Raspberry Pi, Luckfox Lyra or Pico boards. That is why the
pointers must change.

### 2.2 Where the SMP code came from

1. **`dan-maio/micro-os-plus-iii-smp2`**: one large repository. The kernel and
   the device packages are plain folders inside it; only the four ports are
   submodules. A folder cannot be a submodule of another project, so the device
   packages could not be used from there directly.
2. **`~/Work_SMP/micro-os-plus-iii-smp-suite`** (2026-12-02): a first suite,
   copied by hand from upstream's files. Local only, with no remote, and many of
   the commits it recorded existed only on this machine.
3. **`dan-maio/micro-os-plus-iii-suite`, branch `smp`** (2026-12-04): the
   published suite, described here.

### 2.3 The repositories the SMP suite points to

| Folder                                  | Repository                                   | Branch followed                  |
| --------------------------------------- | -------------------------------------------- | -------------------------------- |
| `rtos`                                  | `dan-maio/micro-os-plus-iii`                 | `smp-2026-11-27`                 |
| `targets/architectures/cortexm`         | `dan-maio/micro-os-plus-iii-cortexm`         | `smp`                            |
| `targets/architectures/synthetic-posix` | `dan-maio/micro-os-plus-iii-posix-arch`      | `smp`                            |
| `targets/architectures/aarch32`         | `dan-maio/micro-os-plus-iii-aarch32`         | `smp`                            |
| `targets/architectures/aarch64`         | `dan-maio/micro-os-plus-iii-aarch64`         | `smp`                            |
| `targets/architectures/riscv`           | `dan-maio/micro-os-plus-iii-riscv`           | `smp`                            |
| `targets/devices/bcm283x`               | `dan-maio/micro-os-plus-iii-devices-bcm283x` | `smp`                            |
| `targets/devices/rk3506`                | `dan-maio/micro-os-plus-iii-devices-rk3506`  | `smp`                            |
| `targets/devices/rp2xxx`                | `dan-maio/micro-os-plus-iii-devices-rp2xxx`  | `smp`                            |
| `targets/devices/stm32f4`               | `dan-maio/micro-os-plus-iii-devices-stm32f4` | `smp`                            |
| `targets/devices/storage`               | `dan-maio/micro-os-plus-iii-devices-storage` | `smp`                            |
| `3rd-party/lwip/lwip`                   | `lwip-tcpip/lwip`                            | none: tag `STABLE-2_2_1_RELEASE` |
| everything else                         | upstream's own                               | upstream's                       |

The branch only says which branch an update follows. What the suite records is
always one exact commit per folder.

## 3. How the SMP suite was made

### Step 1 — Put everything on GitHub first (2026-12-04)

A clone of a suite downloads each submodule from its URL, at the recorded
commit. A commit that exists only on one machine makes the clone fail. So
everything the suite would record was pushed first:

- the kernel, `dan-maio/micro-os-plus-iii`, branch `smp-2026-11-27`: 13 commits;
- the five ports, branch `smp`: one commit each (the xCDL generation);
- **five new repositories** for the device packages,
  `dan-maio/micro-os-plus-iii-devices-{bcm283x,rk3506,rp2xxx,stm32f4,storage}`.
  Each one was cut out of smp2 with `git subtree split --prefix=<folder>`, which
  keeps the history of that folder back to 2026-10-06.

Before pushing, the commits were searched for the Wi-Fi credentials and for
tokens; none were found.

### Step 2 — Fork upstream

The upstream suite was forked on GitHub as `dan-maio/micro-os-plus-iii-suite`. A
fork shares upstream's history, so upstream's later changes can be merged in,
and the SMP work could one day be offered back as pull requests. The first,
hand-copied suite could do neither.

In the fork, `master` and `development` are meant to stay **identical to
upstream's** (never edited by hand), and a new branch `smp` holds the SMP work.

### Step 3 — Change the pointers

In the `smp` branch:

1. The `rtos` submodule and the five port submodules were removed and added
   again, pointing to the `dan-maio` repositories and branches of section 2.3.
2. The five device repositories were added under `targets/devices/`.
3. lwIP was added and set to its release tag `STABLE-2_2_1_RELEASE`.
4. Each of these was set to **exactly the commit the local suite had tested**,
   so that the published suite and the local one were the same.
5. The third-party packages were left at upstream's commits.

### Step 4 — The configuration and the suite's own files

- `package.json`: the `xpm-link-submodules` action was then a fixed list of
  `xpm link -C <folder>` lines. Five lines were added, one per SMP device
  package, so that `xpm` could find them.
- Files of the SMP suite: three CI workflows in `.github/workflows/` (on push,
  on pull request and manual; GNU/Linux only, macOS commented out because the
  POSIX SMP tests fail there; macOS was enabled again on 2026-12-09, as
  non-blocking jobs), `README-SMP.md`, `TODO.md`, `BUILD-AND-TEST`,
  `ADD-SUBMODULES`, `HOWTO` and `MACOS-NATIVE-TESTS`, each as `.md` and `.pdf`.

### Step 5 — Test, then publish

First in a trial clone in `/tmp`:

| Tests                                   | Result                                        |
| --------------------------------------- | --------------------------------------------- |
| native GCC and clang, Debug and Release | 80 of 80 passed                               |
| QEMU Cortex-M0, M3, M7F, 2×Cortex-M33   | 26 of 26 passed                               |
| Raspberry Pi 4 B, AArch64, under QEMU   | 29 passed, 3 skipped (network, USB), 0 failed |

Then `smp` was pushed to the fork. The CI workflows run on every push to `smp`;
on GitHub there are 18 runs, the last ones successful (2026-12-05).

### Step 6 — Follow upstream's `development` (2026-12-05)

Upstream does its new work on `development`, and `master` lags behind. So the
fork changed to follow `development`: upstream's `development` (`cd170b7`, 14
commits newer than `master` at the time) was merged into `smp`.

- It brought new submodules (`tests/sources`, `helpers/top`, `helpers/tests`,
  `targets/devices/qemu-cortexm`, `targets/devices/stm32f411ret6-cubemx`) and
  regenerated maintenance scripts.
- Conflicts in `.gitmodules` and `package.json` were resolved by keeping both
  sides. For `rtos`, the SMP kernel was kept.
- All 36 configurations of the `latest` group (native and every QEMU platform,
  Debug and Release) passed.

### The result

The `smp` branch is upstream's `development` of 2026-12-04 plus **28 commits**
of SMP work. The local clone in `~/Work_SMP/micro-os-plus-iii-suite` is
identical to the copy on GitHub.

## 4. Rebuilding it from upstream's `development`, step by step

This chapter builds the SMP suite again, from nothing, starting from upstream's
`development`. It is useful:

- to see exactly what the SMP work adds to upstream;
- to recover, if the fork were ever lost or damaged;
- to check that the published `smp` branch still matches what it claims.

The rebuilt branch has its own history, not that of the published `smp`, so it
must **not** replace `smp` (no force-push). To keep `smp` current, use
chapter 5.

### 4.0 What is needed

- `git`, `node` and `npm`, and `xpm` 0.23.2 or later
  (`npm install --global xpm`);
- for the QEMU and hardware tests, see `HOWTO.md` chapter 2;
- an empty parent folder, for example `~/TMP/rebuild`.

### 4.1 Clone upstream's `development`, with all its submodules

```sh
mkdir -p ~/TMP/rebuild && cd ~/TMP/rebuild
git clone -b development --recurse-submodules \
  https://github.com/micro-os-plus/micro-os-plus-iii-suite.git \
  micro-os-plus-iii-suite
cd micro-os-plus-iii-suite
git log -1 --format='%h %ad %s' --date=short   # note which upstream commit this is
```

This is upstream exactly as it is today: its kernel, its ports (three of them
empty), its devices.

### 4.2 Start the SMP branch, and get the published `smp` as a reference

```sh
git switch -c smp
git remote add dan https://github.com/dan-maio/micro-os-plus-iii-suite.git
git fetch dan smp
```

`dan/smp` is used only as a reference: to know which commit of each SMP project
was tested (step 4.5), and to copy the SMP suite's own files (step 4.7).

### 4.3 Replace the kernel and the five ports

The upstream way to point an existing submodule elsewhere is the
`git-submodule-readd` pattern of its `package.json`: remove the submodule,
remove its stored copy in `.git/modules`, add it again with the new URL and
branch.

```sh
replace_sm() {  # <path> <url> <branch>
  git rm -q -f "$1" &&
    rm -rf ".git/modules/$1" &&
    git submodule add -q -b "$3" "$2" "$1"
}

replace_sm rtos https://github.com/dan-maio/micro-os-plus-iii.git smp-2026-11-27

for p in cortexm:cortexm synthetic-posix:posix-arch aarch32:aarch32 \
         aarch64:aarch64 riscv:riscv; do
  replace_sm "targets/architectures/${p%%:*}" \
    "https://github.com/dan-maio/micro-os-plus-iii-${p##*:}.git" smp
done
```

Note that the POSIX port has a different repository name
(`micro-os-plus-iii-posix-arch`) from its folder (`synthetic-posix`); the
`folder:name` pairs take care of it.

### 4.4 Add the five SMP device packages and lwIP

```sh
for d in bcm283x rk3506 rp2xxx stm32f4 storage; do
  git submodule add -q -b smp \
    "https://github.com/dan-maio/micro-os-plus-iii-devices-$d.git" \
    "targets/devices/$d"
done

git submodule add -q https://github.com/lwip-tcpip/lwip.git 3rd-party/lwip/lwip
git -C 3rd-party/lwip/lwip checkout -q STABLE-2_2_1_RELEASE
git add 3rd-party/lwip/lwip
```

The final `git add` is needed: `git submodule add` records lwIP's `master`, and
only `git add` records the release tag's commit instead. Without it, the next
`git submodule update` moves lwIP back to `master`.

### 4.5 Set every SMP submodule to the tested commit

`git submodule add -b <branch>` takes the **newest** commit of the branch, which
may not be the one that was tested. Set each SMP folder to the commit that the
published `smp` records:

```sh
for p in rtos \
         targets/architectures/{cortexm,synthetic-posix,aarch32,aarch64,riscv} \
         targets/devices/{bcm283x,rk3506,rp2xxx,stm32f4,storage} \
         3rd-party/lwip/lwip; do
  c=$(git rev-parse "dan/smp:$p")        # the commit the published smp records
  git -C "$p" checkout -q "$c"
  git add "$p"
  echo "$p -> ${c:0:8}"
done
git submodule update --init --recursive   # nested submodules, if any
git submodule status                      # no + or - in front of any line
```

To take the newest commit of each SMP branch instead (and test it), leave this
step out.

### 4.6 `package.json`: normally nothing to do

Upstream's `development` of 2026-12-09 no longer lists the folders to link one
by one. Its `xpm-link-submodules` action is now:

```text
node maintenance/scripts/foreach-submodule.mjs --has-property=xpack -- xpm link
```

It links **every** submodule whose `package.json` has an `xpack` section. The
five SMP device packages, the SMP kernel and the SMP ports all have one (checked
on 2026-12-09), and lwIP has no `package.json`, so it is skipped. So **no change
to `package.json` is needed.** Check it:

```sh
grep -A2 '"xpm-link-submodules"' package.json
```

Only if this still shows a list of `xpm link -C …` lines (an older upstream) add
the five lines `"xpm link -C targets/devices/<name>"` for `bcm283x`, `rk3506`,
`rp2xxx`, `stm32f4` and `storage`, as was done on 2026-12-04.

### 4.7 Add the SMP suite's own files

Copy them from the published `smp`; do **not** touch upstream's `README.md` or
`.claude/project.md` (section 6, item 4):

```sh
git checkout dan/smp -- \
  .github/workflows \
  README-SMP.md TODO.md \
  BUILD-AND-TEST.md BUILD-AND-TEST.pdf \
  ADD-SUBMODULES.md ADD-SUBMODULES.pdf \
  HOWTO.md HOWTO.pdf \
  MACOS-NATIVE-TESTS.md MACOS-NATIVE-TESTS.pdf \
  SMP-SUITE-FROM-UPSTREAM.md SMP-SUITE-FROM-UPSTREAM.pdf
```

(Leave out the last two names if this document has not been committed to `smp`
yet.)

### 4.8 Commit, in two commits

The suite's rule: the submodule changes in one commit, the files in another.

```sh
git commit -m "smp: the SMP kernel and ports (dan-maio), the five device packages, lwIP" -- \
  .gitmodules rtos targets 3rd-party/lwip/lwip
git commit -m "the SMP suite's own files: workflows, README-SMP, TODO, documents"
```

### 4.9 Install, link and test

```sh
npm install                       # the suite's tools
npm --prefix rtos/tests install   # the tests' tools
xpm run xpm-link-submodules       # makes THIS checkout the active suite

cd rtos/tests
xpm install
xpm run install-ci
xpm run link-dependencies-ci
xpm run check-groups
xpm run check-links               # must end: "all links point into <this suite> or into the store"
xpm run test-ci                   # native and QEMU Cortex-M
cd ../..
```

Then, if wanted, the larger groups (`-latest`, `-all`) and the boards, as in
`HOWTO.md` chapters 5 to 8.

`xpm run xpm-link-submodules` moves the machine-wide links to this checkout.
When done, run it again in the suite normally used
(`~/Work_SMP/micro-os-plus-iii-suite`), or its builds fail `check-links`.

### 4.10 Compare with the published `smp`

```sh
git diff --stat dan/smp smp
git diff dan/smp smp -- .gitmodules package.json
```

The differences should be only upstream's newer work (renamed URLs, new
submodules, scripts), never an SMP pointer. If a comparison is to be kept on
GitHub, push it under another name, for example
`git push dan smp:smp-rebuilt-$(date +%F)`; never over `smp`.

## 5. Keeping it up to date with upstream, step by step

Upstream changes on its own, on `development`. The fork takes those changes by
**merging**, never by rebuilding. Each working session starts with these steps,
in this order (the same as `HOWTO.md` section 3.2, made more precise).

All commands run at the root of the local clone,
`~/Work_SMP/micro-os-plus-iii-suite`, which has two remotes: `origin` (the fork)
and `upstream` (micro-os-plus).

### 5.1 Bring the fork's `development` and `master` level with upstream's

```sh
git fetch upstream
git fetch origin
git push origin upstream/development:refs/heads/development
git push origin upstream/master:refs/heads/master
```

These are fast-forwards: the fork's `development` and `master` are never edited,
they only mirror upstream. (GitHub's "Sync fork" button does the same.) If a
push is refused as not a fast-forward, someone committed to the mirror branch by
mistake: find out what, before doing anything else.

See what is coming:

```sh
git log --oneline smp..upstream/development
git diff --stat smp...upstream/development
```

### 5.2 Merge upstream's `development` into `smp`

```sh
git switch smp
git pull --ff-only origin smp
git status --short                 # must be empty before merging
git merge --no-commit upstream/development
```

`--no-commit` leaves the result open, to be checked and tested before it is
committed.

### 5.3 Resolve the conflicts

A trial merge of upstream's `development` at `b672fc4` (2026-12-09) gave exactly
these conflicts, and the same kinds will come back at most merges:

| Conflict                                               | Why                                                                                                                                                                                 | Resolution                                                              |
| ------------------------------------------------------ | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------- |
| `.gitmodules`                                          | upstream renamed its repositories (`…-rtos-xpack`, `…-architecture-<x>-xpack`), reordered the entries and added three STM32 devices; the SMP changed six URLs and added six entries | take upstream's file, then put the SMP entries back (commands below)    |
| `package.json`                                         | upstream replaced the list of `xpm link` lines with `foreach-submodule`                                                                                                             | take upstream's file: it links the SMP packages by itself (section 4.6) |
| `README.md`, `.claude/project.md`                      | the SMP branch had edited these upstream files                                                                                                                                      | take upstream's (section 6, item 4)                                     |
| `package-lock.json`                                    | upstream changed its root npm dependencies (2026-12-19)                                                                                                                             | take upstream's lock, then `npm install` updates it                     |
| `rtos` and the five `targets/architectures/*` pointers | both sides moved them                                                                                                                                                               | keep the SMP commits                                                    |

The whole resolution, as commands:

```sh
# 1. Upstream's version of the four files (whether they conflicted or not).
git checkout upstream/development -- \
  .gitmodules package.json README.md .claude/project.md

# 2. Take upstream's lock when it conflicts (updated by npm install later).
git checkout upstream/development -- package-lock.json

# 3. Put the SMP entries back into .gitmodules.
set_sm() {  # <path> <url> <branch>
  git config -f .gitmodules submodule."$1".url "$2"
  git config -f .gitmodules submodule."$1".branch "$3"
}
set_sm rtos https://github.com/dan-maio/micro-os-plus-iii.git smp-2026-11-27
for p in cortexm:cortexm synthetic-posix:posix-arch aarch32:aarch32 \
         aarch64:aarch64 riscv:riscv; do
  set_sm "targets/architectures/${p%%:*}" \
    "https://github.com/dan-maio/micro-os-plus-iii-${p##*:}.git" smp
done
for d in bcm283x esp32 rk3506 rp2xxx stm32f4 storage; do
  git config -f .gitmodules submodule.targets/devices/$d.path targets/devices/$d
  set_sm targets/devices/$d \
    https://github.com/dan-maio/micro-os-plus-iii-devices-$d.git smp
done
git config -f .gitmodules submodule.3rd-party/lwip/lwip.path 3rd-party/lwip/lwip
git config -f .gitmodules submodule.3rd-party/lwip/lwip.url \
  https://github.com/lwip-tcpip/lwip.git
# lwIP has no branch line on purpose: it stays on its release tag.

# 4. Keep the SMP kernel and ports: record the commits smp had before the merge.
for p in rtos targets/architectures/{cortexm,synthetic-posix,aarch32,aarch64,riscv}; do
  git update-index --cacheinfo 160000,"$(git rev-parse HEAD:$p)","$p"
done

# 5. Mark the files as resolved.
git add .gitmodules package.json package-lock.json README.md .claude/project.md
git diff --name-only --diff-filter=U        # must print nothing
```

For step 3, `git checkout --ours` does not work on a submodule pointer; the
`git update-index --cacheinfo 160000,<commit>,<path>` form writes the pointer
directly. `HEAD` is the `smp` branch before the merge.

Check that only upstream's changes went into `.gitmodules`, and no SMP entry was
lost:

```sh
diff <(git show HEAD:.gitmodules | git config -f - --list | sort) \
     <(git config -f .gitmodules --list | sort)
```

On 2026-12-09 this showed only upstream's three new STM32 devices and the
renamed `tests/sources` URL. Any line starting with `<` that mentions `dan-maio`
or lwIP is an SMP entry that was lost: fix it before going on.

The merge of 2026-12-19 (upstream's `39a29c9`) also moved the third-party
submodules from `3rd-party/` to `external/` (lwIP stays in `3rd-party/lwip/lwip`),
renamed their CMake targets, and changed `xpm-link-submodules` to select
submodules with an `xpm-link` action; the SMP submodules do not define it, so
the script restores `foreach-submodule.mjs --has-property=xpack -- xpm link`
in the SMP `package.json`. The SMP `rtos/tests` CMake files and dependency
versions were adapted to the new packages in the `rtos` submodule.

The merge of 2026-12-30 (upstream's `dfa8177`) updated upstream's submodules
and test project; in the same session the `rtos` fork merged upstream's
`xpack-development` (`116dd953`) and the five ports took contract version 2.
The kernel package was renamed to `@micro-os-plus/micro-os-plus-iii-rtos`
(target `micro-os-plus::iii-rtos`), the SMP `rtos/tests` files and documents
were adapted, and upstream's documents now live in `rtos/maintenance/docs/`.

If a new upstream change conflicts somewhere not listed here, the rule is:
**upstream's version for upstream's files and structure, the SMP version for the
SMP pointers and the SMP files**, and both sides where they only add.

### 5.4 Bring every submodule in

```sh
git submodule sync --recursive
git submodule update --init --recursive
git submodule status
```

No line may start with `+` (checked out at another commit than recorded), `-`
(not checked out) or `U` (unresolved). `rtos`, the ports, the SMP devices and
lwIP must show the same commits as before the merge.

### 5.5 Check what the merge took in silently

Some upstream changes merge without a conflict, because the SMP side never
touched them. Check these by hand:

```sh
git diff --stat HEAD -- external 3rd-party helpers tests/sources targets/devices
```

- **Third-party packages.** The merge of `b672fc4` moves five of them to newer
  commits (`arm-cmsis-core`, `arm-cmsis-rtos-validator`, `chan-fatfs`,
  `libucontext`, `segger-system-view`). That follows upstream, which is the
  intent, but it is a change for the SMP tests: run them (step 5.7). If one of
  them breaks a test, put its old commit back with the `update-index` command of
  step 5.3 (`git rev-parse HEAD:<path>` gives the old one), and note it in
  `TODO.md`.
- **New submodules** (on 2026-12-09: three STM32 device packages and an empty
  `targets/platforms/` folder). The SMP tests do not use them; they are linked
  by `xpm-link-submodules` like the others.

### 5.6 Verify the configuration, build and test system

```sh
npm install                       # package-lock.json follows the merged package.json
npm --prefix rtos/tests install
xpm run xpm-link-submodules       # now through foreach-submodule; registers the new ones too
cd rtos/tests
xpm install
xpm run install-latest
xpm run link-dependencies-latest
xpm run check-groups
xpm run check-links
cd ../..
```

If upstream changed something the SMP build depends on (an action renamed or
removed, a package moved, a new submodule that must be linked), fix it here.
Follow upstream's way: extend its actions and lists rather than adding new
mechanisms; edit only the sources (`package.json`, `xcdl-package.jsonc`) and
regenerate with upstream's actions (`xpm run xcdl-export`); format with
upstream's scripts.

### 5.7 Run the tests

```sh
cd rtos/tests
xpm run test-latest               # native and every QEMU platform, Debug and Release
cd ../..
```

A known intermittent QEMU failure under heavy load is rerun alone (`TODO.md`
items 5 and 6). The boards, if the change can affect them, as in `HOWTO.md`
chapter 8.

### 5.8 Commit and push

```sh
git commit                        # the merge; say what conflicted and how it was resolved
git push origin smp
```

Fixes needed by the merge go in their own commits after it. The CI workflows
then run on GitHub; check them:

```sh
gh run list -R dan-maio/micro-os-plus-iii-suite -b smp -L 3
```

### 5.9 Updating the SMP projects themselves

This is separate from following upstream. When the kernel, a port or a device
package changes:

1. Work in the submodule (or in its own clone), on its branch:
   `git -C rtos switch smp-2026-11-27` (a submodule is normally on a detached
   head).
2. Commit **and push** there first. Never record a commit that is not on GitHub.
3. Move only the SMP pointers, never the third-party ones:

   ```sh
   node maintenance/scripts/update-submodules.mjs --dry-run rtos targets
   node maintenance/scripts/update-submodules.mjs rtos targets
   ```

   Without the paths, the script also moves lwIP to its `master`.

4. Test, then commit the new pointers alone (`update submodules`), and push
   `smp`.

## 6. Inadvertences found, and their fixes

Found on 2026-12-09, while writing this document.

| #   | What                                                                                                                                                                                                               | Effect                                                                                                               | Fix                                                                                                                                                        |
| --- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | -------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 1   | The suite is said to be built "from `development`". It was built from upstream's `master` (`a887105`), and `development` was merged a day later.                                                                   | Confusing history; nothing is broken.                                                                                | Stated correctly in chapter 3. Chapter 4 now really starts from `development`.                                                                             |
| 2   | The fork's mirror branches are stale: `origin/development` is at `cd170b7` and `origin/master` at `a887105`, while upstream's are both at `b672fc4`. Step 1 of the working procedure was not run after 2026-12-05. | The fork on GitHub shows old upstream content; "behind upstream" warnings.                                           | Section 5.1.                                                                                                                                               |
| 3   | `smp` is 18 upstream commits behind (`b672fc4`, 2026-12-09), with renamed repositories and a new link mechanism.                                                                                                   | The longer it waits, the larger the merge.                                                                           | Chapter 5; the conflicts are known (section 5.3).                                                                                                          |
| 4   | The SMP branch edited upstream's `README.md` and `.claude/project.md` (an SMP note, the macOS remark, extra table rows), although `README-SMP.md` says upstream's are kept unchanged.                              | These two files conflict at every merge.                                                                             | At the next merge take upstream's versions (section 5.3); keep SMP notes only in `README-SMP.md` and the other SMP documents.                              |
| 5   | The five `xpm link -C targets/devices/<name>` lines in `package.json` are obsolete with upstream's `development` of 2026-12-09, which links every submodule that has an `xpack` section.                           | Keeping the old list would lose upstream's new mechanism; adding the lines again would link twice.                   | Take upstream's `package.json` (sections 4.6 and 5.3). The step "add five lines" in `ADD-SUBMODULES.md` and `HOWTO.md` 3.1 applies only to older upstream. |
| 6   | Upstream renamed its repositories (`micro-os-plus-iii` → `micro-os-plus-iii-rtos-xpack`, the ports → `micro-os-plus-iii-architecture-<x>-xpack`, the tests → `micro-os-plus-iii-tests-xpack`).                     | `.gitmodules` conflicts; the npm package names did **not** change (checked), so `link-dependencies` is not affected. | Section 5.3. The `dan-maio` port forks keep their old names; GitHub redirects the old upstream names, so their fork relation still works.                  |
| 7   | The rule "the third-party packages stay at their recorded commits" cannot hold when following upstream: a merge takes upstream's newer third-party commits without a conflict (five of them in `b672fc4`).         | Silent change of tested code.                                                                                        | Accept upstream's, test, and pin back only what breaks (section 5.5). Reword the rule in `README-SMP.md`: only lwIP stays fixed.                           |
| 8   | lwIP must be recorded with `git add` after checking out its tag, and must not be moved by `update-submodules.mjs` without paths or by `git submodule update --remote`.                                             | lwIP silently on `master`.                                                                                           | Sections 4.4 and 5.9.                                                                                                                                      |
| 9   | `TODO`/`ADD-SUBMODULES.md` 13.3 says "Left: enable Actions on the fork", and `README-SMP.md` says the workflows run "once this suite has a GitHub home".                                                           | Out of date: Actions run on the fork (18 runs, last successful 2026-12-05).                                          | Update both texts.                                                                                                                                         |
| 10  | The fork's default branch on GitHub is `master` (upstream's content). A plain `git clone` of the fork gives upstream's suite, not the SMP one.                                                                     | A newcomer gets the wrong suite.                                                                                     | Always clone with `-b smp` (as `README-SMP.md` does), or make `smp` the fork's default branch on GitHub (a decision for the owner).                        |
| 11  | The five SMP device packages' `package.json` name a repository under `micro-os-plus` that does not exist (open since 2026-12-04).                                                                                  | Wrong links in the npm metadata.                                                                                     | Point them to `dan-maio/micro-os-plus-iii-devices-<name>`, one commit each, or keep them as the intended upstream home (a decision).                       |
| 12  | `npm run generate-top-commons` drops `"isSuite": true` from `maintenance/config/top-templates.json`.                                                                                                               | The generated files lose the suite settings.                                                                         | Keep that line after regenerating (already in `README-SMP.md`).                                                                                            |
| 13  | Running `npm version` in the kernel: its `postversion` script pushes every branch and tag.                                                                                                                         | Unwanted pushes.                                                                                                     | Do not run it in `rtos`.                                                                                                                                   |
| 14  | `xpm run xpm-link-submodules` registers machine-wide links: one suite is active per machine.                                                                                                                       | Builds of another checkout fail `check-links`.                                                                       | Run it again in the checkout you work in (section 4.9).                                                                                                    |

## 7. Quick reference

| Section | Use it to                                                          | Where                                | Publishes? |
| ------- | ------------------------------------------------------------------ | ------------------------------------ | ---------- |
| 7.1     | try upstream's latest `development` on the SMP suite, from scratch | a new folder, for example in `/tmp`  | no         |
| 7.2     | take upstream's latest `development` into `smp` for real           | `~/Work_SMP/micro-os-plus-iii-suite` | yes        |
| 7.3     | remember the rules                                                 | —                                    | —          |

The explanations of each step are in sections 5.1 to 5.9.

### 7.1 Start fresh: clone, merge, test

What you need: `git`, `node`, `npm`, and `xpm` 0.23.2 or later
(`npm install --global xpm`). `xpm` installs the compilers and QEMU itself.

The whole procedure in four blocks:

| Block | What it does                                               | Time     |
| ----- | ---------------------------------------------------------- | -------- |
| A     | clone the published `smp`, fetch upstream                  | minutes  |
| B     | merge upstream's `development`, resolve, check             | a minute |
| C     | install, link and test                                     | hours    |
| D     | commit locally; give the active suite back to `~/Work_SMP` | a minute |

#### Block A — get the sources

```sh
SUITE=/tmp/micro-os-plus-iii-suite-merge
git clone -b smp --recurse-submodules \
  https://github.com/dan-maio/micro-os-plus-iii-suite.git "$SUITE"
cd "$SUITE"
git remote add upstream https://github.com/micro-os-plus/micro-os-plus-iii-suite.git
git fetch upstream
git log --oneline smp..upstream/development
```

The last command lists upstream's commits that `smp` does not have yet. If it
lists nothing, there is nothing to merge: go to block C to test, or stop.

Lines such as `Could not access submodule '…'` during the fetch are harmless:
they name submodules that upstream added and that this clone does not have yet.

#### Block B — merge, resolve, check

The same block, with its checks, is the script `smp-merge-upstream.sh` at the
root of the suite (`./smp-merge-upstream.sh`); it never commits.

Run it as one block. Each command is explained by its comment.

```sh
# 1. Merge without committing. Git stops with conflicts: that is expected.
git merge --no-commit upstream/development

# 2. Take upstream's version of its four files.
git checkout upstream/development -- \
  .gitmodules package.json README.md .claude/project.md

# 3. Put the SMP repositories back into .gitmodules.
sm() { git config -f .gitmodules "submodule.$1.$2" "$3"; }
G=https://github.com/dan-maio
sm rtos url    "$G/micro-os-plus-iii.git"
sm rtos branch smp-2026-11-27
for p in cortexm:cortexm synthetic-posix:posix-arch aarch32:aarch32 \
         aarch64:aarch64 riscv:riscv; do
  sm "targets/architectures/${p%%:*}" url "$G/micro-os-plus-iii-${p##*:}.git"
  sm "targets/architectures/${p%%:*}" branch smp
done
for d in bcm283x esp32 rk3506 rp2xxx stm32f4 storage; do
  sm "targets/devices/$d" path   "targets/devices/$d"
  sm "targets/devices/$d" url    "$G/micro-os-plus-iii-devices-$d.git"
  sm "targets/devices/$d" branch smp
done
sm 3rd-party/lwip/lwip path 3rd-party/lwip/lwip
sm 3rd-party/lwip/lwip url  https://github.com/lwip-tcpip/lwip.git

# 4. Keep the SMP kernel and ports at the commits smp had.
for p in rtos targets/architectures/{cortexm,synthetic-posix,aarch32,aarch64,riscv}; do
  git update-index --cacheinfo 160000,"$(git rev-parse HEAD:$p)","$p"
done
git add .gitmodules package.json README.md .claude/project.md

# 5. Bring every submodule in.
git submodule sync --recursive
git submodule update --init --recursive

# 6. Checks.
git diff --name-only --diff-filter=U                       # (a)
diff <(git show HEAD:.gitmodules | git config -f - --list | sort) \
     <(git config -f .gitmodules --list | sort)            # (b)
git submodule status | grep -v '^ '                        # (c)
```

What the checks must show:

- **(a)** nothing: no conflict is left.
- **(b)** only lines starting with `>` (upstream's additions). A line starting
  with `<` that names `dan-maio` or lwIP means an SMP entry was lost: compare
  with step 3.
- **(c)** nothing: every submodule is at its recorded commit.

If step 1 reports a conflict in a file not handled by steps 2 to 4, resolve it
by the rule of section 5.3: upstream's version for upstream's files, the SMP
version for the SMP pointers and files.

Upstream's newer third-party packages come in without a conflict.
`git diff --cached --stat HEAD -- external 3rd-party` shows which; the tests of
block C decide whether they are kept (section 5.5).

#### Block C — install, link, test

```sh
npm install
npm --prefix rtos/tests install
xpm run xpm-link-submodules          # this clone becomes the active suite
cd rtos/tests
xpm install
xpm run install-latest
xpm run link-dependencies-latest
xpm run check-groups
xpm run check-links
xpm run test-latest > ../../test-latest.log 2>&1
grep -E 'tests passed|\*\*\*Failed|\*\*\*Timeout' ../../test-latest.log
cd ../..
```

- Run the commands one after another, never in parallel with another
  `xpm install` on the same machine: two parallel downloads of the same package
  corrupt the shared xPack store.
- `check-links` must end with
  `all links point into <this folder> or into the store`.
- `test-latest` runs 36 configurations (native GCC and clang, and every QEMU
  platform, in Debug and Release) and takes hours. Every line printed by the
  `grep` must say `100% tests passed`. A QEMU test that fails only under heavy
  load is rerun alone (`TODO.md` items 5 and 6).

#### Block D — commit, and give the machine back

```sh
git add package-lock.json            # updated by npm install
git commit                           # the merge commit
cd ~/Work_SMP/micro-os-plus-iii-suite
xpm run xpm-link-submodules          # ~/Work_SMP is the active suite again
```

- Commit only when block C passed. Other changes (fixes, workflows, documents)
  go in separate commits after the merge.
- The commit stays in this clone. To publish it from here,
  `git push origin smp`; `~/Work_SMP` then needs
  `git pull --ff-only origin smp`. Usually the merge is simply done again, for
  real, as in 7.2.
- The last command matters: until it runs, builds in `~/Work_SMP` fail
  `check-links`, because the machine-wide links point into this clone.

### 7.2 The real update, in `~/Work_SMP`

The same as 7.1, with three differences: no clone, the fork's mirror branches
are brought up to date first, and the result is pushed.

```sh
cd ~/Work_SMP/micro-os-plus-iii-suite

# Before: the fork's development and master follow upstream (fast-forwards).
git fetch upstream && git fetch origin
git push origin upstream/development:refs/heads/development
git push origin upstream/master:refs/heads/master

# smp up to date and clean.
git switch smp
git pull --ff-only origin smp
git status --short                   # must print nothing
```

Then blocks B and C of 7.1, and of block D only the first two lines
(`git add package-lock.json`, `git commit`); this folder stays the active suite.
Finally:

```sh
git push origin smp
gh run list -R dan-maio/micro-os-plus-iii-suite -b smp -L 3   # the CI result
```

### 7.3 The rules

- The fork's `master` and `development` mirror upstream; never commit to them.
- `smp` takes upstream only by merging; never rebase it, never force-push it.
- Upstream's files stay as upstream has them; SMP notes go in the SMP documents.
- A change to a submodule is committed and pushed in the submodule first; its
  new pointer is then committed in the suite, alone.
- One active suite per machine: the last folder where
  `xpm run xpm-link-submodules` ran.
- Never two `xpm install` at the same time on one machine.

### 7.4 Status of this procedure

Tried on 2026-12-09 in `/tmp/micro-os-plus-iii-suite-merge`, with upstream's
`development` at `b672fc4`:

- Blocks A and B: run. At the time, step 2 was
  `git checkout --theirs -- <files>` and step 3 used the `set_sm` helper of
  section 5.3. Steps 2 and 3 as written here were then checked separately:
  applied to upstream's `.gitmodules`, they give exactly the same file.
- Block C: run; all 36 configurations of `test-latest` passed (482 tests, 0
  failed; the network and USB tests are skipped under QEMU), in 77 minutes.
- Block D: run; the merge was committed in that clone (`02f364e`) and pushed to
  `smp`, with the workflows and documents (`98f4f57`).
- Afterwards: the fork's `development` and `master` were brought level with
  upstream (`b672fc4`), and `~/Work_SMP` took the new `smp` with
  `git pull --ff-only origin smp`. The GitHub CI passed on GNU/Linux x64 and Arm
  (12 configurations each).
- Then, the same day, the kernel's `rtos/tests/package.json` was brought closer
  to upstream's (kernel `0f3054af`, suite `798d502` and `42d69c5`): the 53
  former action names (aliases and hand-written chains) were removed, as
  upstream has none, and the two family chains became upstream's
  `test-qemu-cortex-cmake-all` and `test-synthetic-posix-cmake-all`. The
  commands of this document do not use the removed names.
- After that change (suite `b6cad90`), block C ran again in `~/Work_SMP`: all 36
  configurations of `test-latest` passed (482 tests, 0 failed), in 57 minutes;
  the CI run of `b6cad90` passed on GNU/Linux x64 and Arm, and both macOS jobs,
  non-blocking, gave 5 of 14 native tests passed, as before.
- `smp-merge-upstream.sh` (block B as a script) was tested in a scratch clone,
  from `smp` before the merge (`31a398e`): all its checks ok, and the result
  equal to the tested merge `02f364e` except `package-lock.json`.

## 8. Quick start: a fresh clone, with upstream and the dan-maio repositories integrated

This chapter makes the `dan-maio` suite current, from a fresh clone, in one
pass:

1. it takes the newest work of the upstream suite
   (`micro-os-plus/micro-os-plus-iii-suite`, branch `development`);
2. it takes the newest commit of every `dan-maio` repository of the SMP work:
   the kernel with its tests (`rtos`, whose `rtos/tests` holds all the test
   applications and platforms), the five ports and the five device packages;
3. it tests the result, and publishes it as the new `smp` of
   `dan-maio/micro-os-plus-iii-suite`.

| Step | What it does                                                    | Time     |
| ---- | --------------------------------------------------------------- | -------- |
| 8.1  | clone the `dan-maio` suite, fetch upstream                      | minutes  |
| 8.2  | bring the fork's `development` and `master` level with upstream | seconds  |
| 8.3  | merge upstream's `development` into `smp`                       | a minute |
| 8.4  | bring every `dan-maio` repository to its newest commit          | a minute |
| 8.5  | install, link and test                                          | hours    |
| 8.6  | commit and push `smp`                                           | a minute |
| 8.7  | update the usual clone, `~/Work_SMP`                            | minutes  |

What you need: `git`, `node`, `npm`, `xpm` 0.23.2 or later
(`npm install --global xpm`), and `gh` for 8.6. `xpm` installs the compilers and
QEMU itself. Steps 8.2 and 8.6 write to GitHub: they need push rights on
`dan-maio/micro-os-plus-iii-suite`.

The `dan-maio` repositories integrated in step 8.4:

| Folder                                  | Repository                                   | Branch           |
| --------------------------------------- | -------------------------------------------- | ---------------- |
| `rtos` (kernel and `rtos/tests`)        | `dan-maio/micro-os-plus-iii`                 | `smp-2026-11-27` |
| `targets/architectures/cortexm`         | `dan-maio/micro-os-plus-iii-cortexm`         | `smp`            |
| `targets/architectures/synthetic-posix` | `dan-maio/micro-os-plus-iii-posix-arch`      | `smp`            |
| `targets/architectures/aarch32`         | `dan-maio/micro-os-plus-iii-aarch32`         | `smp`            |
| `targets/architectures/aarch64`         | `dan-maio/micro-os-plus-iii-aarch64`         | `smp`            |
| `targets/architectures/riscv`           | `dan-maio/micro-os-plus-iii-riscv`           | `smp`            |
| `targets/devices/bcm283x`               | `dan-maio/micro-os-plus-iii-devices-bcm283x` | `smp`            |
| `targets/devices/rk3506`                | `dan-maio/micro-os-plus-iii-devices-rk3506`  | `smp`            |
| `targets/devices/rp2xxx`                | `dan-maio/micro-os-plus-iii-devices-rp2xxx`  | `smp`            |
| `targets/devices/stm32f4`               | `dan-maio/micro-os-plus-iii-devices-stm32f4` | `smp`            |
| `targets/devices/storage`               | `dan-maio/micro-os-plus-iii-devices-storage` | `smp`            |

To only use the published suite, without integrating anything, run 8.1, then
8.5, and skip the rest.

### 8.1 Clone the dan-maio suite, fetch upstream

```sh
SUITE=/tmp/micro-os-plus-iii-suite-fresh       # any new folder
git clone -b smp --recurse-submodules \
  https://github.com/dan-maio/micro-os-plus-iii-suite.git "$SUITE"
cd "$SUITE"
git remote add upstream https://github.com/micro-os-plus/micro-os-plus-iii-suite.git
git fetch upstream
```

`-b smp` is needed: the fork's default branch is `master`, upstream's suite
without the SMP work. Lines such as `Could not access submodule '…'` during the
fetch are harmless.

### 8.2 Bring the fork's development and master level with upstream

```sh
git push origin upstream/development:refs/heads/development
git push origin upstream/master:refs/heads/master
```

Both are fast-forwards: the fork's `development` and `master` only mirror
upstream. If one is refused, someone committed to it: find out what before going
on.

### 8.3 Merge upstream's development into smp

```sh
git log --oneline smp..upstream/development    # empty: nothing to merge, go to 8.4
git merge --no-commit upstream/development
```

If the merge stops with conflicts, resolve them with block B of section 7.1
(steps 2 to 6): upstream's version of its own files, the `dan-maio` entries put
back into `.gitmodules`, the SMP kernel and ports kept. Its check (a) must print
nothing before going on.

### 8.4 Bring every dan-maio repository to its newest commit

```sh
SMP_PATHS="rtos targets/architectures/cortexm targets/architectures/synthetic-posix
  targets/architectures/aarch32 targets/architectures/aarch64 targets/architectures/riscv
  targets/devices/bcm283x targets/devices/rk3506 targets/devices/rp2xxx
  targets/devices/stm32f4 targets/devices/storage"

node maintenance/scripts/update-submodules.mjs --dry-run $SMP_PATHS   # what would move
node maintenance/scripts/update-submodules.mjs $SMP_PATHS             # move them
git submodule update --init --recursive
git diff --submodule=log -- $SMP_PATHS                                # the new commits
```

- The script follows the branch that `.gitmodules` names for each folder (the
  table above), switches each folder to that branch and fast-forwards it. It
  reports each one as `current` or `outdated`; on 2026-12-09 all eleven were
  `current`.
- Only these eleven folders are named: the third-party packages and lwIP stay
  where upstream and the suite put them.
- A repository with uncommitted changes or unpushed commits is left untouched
  and reported: push its work first (in its own clone), then run the script
  again.

### 8.5 Install, link and test

```sh
npm install
npm --prefix rtos/tests install
xpm run xpm-link-submodules        # this clone becomes the active suite
cd rtos/tests
xpm install
xpm run install-latest
xpm run link-dependencies-latest
xpm run check-groups
xpm run check-links                # must end: "all links point into <this folder> or into the store"
xpm run test-latest > ../../test-latest.log 2>&1
grep -E 'tests passed|\*\*\*Failed|\*\*\*Timeout' ../../test-latest.log
cd ../..
```

- `test-latest` runs 36 configurations (native GCC and clang, and every QEMU
  platform, Debug and Release) and takes over an hour. Every line of the `grep`
  must say `100% tests passed`. For a quicker check, use `ci` instead of
  `latest` in `install-`, `link-dependencies-` and `test-` (12 configurations,
  minutes).
- Run the commands one after another, never at the same time as another
  `xpm install` on the machine.
- The boards are tested as in `HOWTO.md` chapters 7 and 8.

### 8.6 Commit and push smp

Only when 8.5 passed. One commit per kind of change:

```sh
# The merge of 8.3, if there was one.
git add package-lock.json
git commit                         # "Merge upstream development into smp"

# The new dan-maio commits of 8.4, if any moved.
git add $SMP_PATHS
git commit                         # "update submodules": for each folder, old..new and the subjects

git push origin smp
gh run list -R dan-maio/micro-os-plus-iii-suite -b smp -L 1    # the CI run
```

The CI decides on GNU/Linux x64 and Arm; the macOS jobs run but do not decide
(section 5.8).

### 8.7 Update the usual clone, ~/Work_SMP

```sh
cd ~/Work_SMP/micro-os-plus-iii-suite
git pull --ff-only origin smp
git submodule sync --recursive
git submodule update --init --recursive
npm install
npm --prefix rtos/tests install
xpm run xpm-link-submodules        # ~/Work_SMP is the active suite again
xpm run check-links -C rtos/tests
```

Then delete the fresh clone's folder. Without `xpm-link-submodules` here, builds
in `~/Work_SMP` fail `check-links`, because the machine-wide links still point
into the fresh clone.

## 9. When upstream is stable: integrating the SMP work into upstream

Written on 2026-12-09, as a plan: nothing in this chapter has been done.

When upstream stops changing, keeping the `dan-maio` suite current is short: one
last update (`SMP-SUITE-SIMPLE.md`, recipe B), after which
`./smp-merge-upstream.sh` reports "Nothing to merge" every time.

Bringing the SMP work **into** upstream is a different and larger task. The
suite fork is only a test bench: the integration is made repository by
repository, as pull requests to the `micro-os-plus` repositories, and the fork's
`smp` branch then disappears.

### 9.1 Ask upstream first

- Open an issue in the upstream suite (`micro-os-plus/micro-os-plus-iii-suite`),
  which takes the cross-project issues: propose the SMP work, the order of the
  pull requests, and the naming.
- The acceptance is the decision of the upstream maintainer. Without agreement,
  the rest of this chapter is wasted work.

### 9.2 Remove what blocks the acceptance, in the dan-maio repositories

| What                                        | Why it blocks                                                                                                                                                                                                                                                                                      |
| ------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| The macOS native tests fail (5 of 14 pass)  | Upstream's rules state that the POSIX port works on macOS and GNU/Linux. An SMP kernel that breaks macOS will not be accepted: fix it (`MACOS-NATIVE-TESTS.md`), or make SMP off by default on macOS.                                                                                              |
| The single-core behaviour must not change   | The SMP changes alter the port contract. Without `OS_USE_SMP_SCHEDULER`, upstream's own tests (`tests/sources`, upstream's platforms) must pass with the SMP kernel.                                                                                                                               |
| The port contract rule                      | Every contract change updates all the implemented ports (`cortexm`, `synthetic-posix`); each commit names the commits of the other repositories it needs; the releases go RTOS first, then the ports.                                                                                              |
| The tests are not where upstream keeps them | Upstream keeps its test sources in `tests/sources` (`micro-os-plus-iii-tests-xpack`). The SMP tests, today all in `rtos/tests`, move there, with the platforms split as upstream does between `rtos/tests/platforms` and `targets/`.                                                               |
| The test configurations differ              | Remove `inherit` (136 of the 165 configurations use it; upstream uses none) and the last former names (`native-cmake-*`, `prepare`). Propose `check-links` and `check-groups` to upstream, or drop them.                                                                                           |
| The names differ                            | Upstream renamed its repositories (for example `micro-os-plus-iii-architecture-cortexm-xpack`); the `dan-maio` forks keep the former names, and the five device packages follow neither pattern. Their `package.json` files still name `micro-os-plus/...` as their repository (`TODO.md` item 2). |
| The code conventions                        | Each repository is reviewed with its own skills (code review, Doxygen review): British English, the order of the includes, the pragmas, the licence headers.                                                                                                                                       |

### 9.3 The pull requests, in upstream's release order

1. **The kernel** (`micro-os-plus-iii-rtos-xpack`, branch `xpack-development`):
   the SMP commits, in small steps. A plan exists in
   `rtos/maintenance/docs/smp-integration/GITHUB-PROGRESSIVE-PR-GUIDE.md`; it was written
   before 2026-12-09 and needs a review.
2. **The ports**: `cortexm` and `posix-arch`, their SMP code; `aarch32`,
   `aarch64` and `riscv`, where upstream has only placeholders, the SMP work
   supplies their whole content, which must be tested.
3. **The five device packages** (`bcm283x`, `rk3506`, `rp2xxx`, `stm32f4`,
   `storage`): new repositories under `micro-os-plus`, which upstream must
   create.
4. **The tests**: into `tests/sources`.
5. **The suite**: the submodules pointed at the merged commits.

### 9.4 After the merges

- `.gitmodules` points back to the `micro-os-plus` repositories, and the `smp`
  branch of the fork is no longer needed.
- `smp-merge-upstream.sh` and the SMP documents at the root of the suite
  (`README-SMP.md`, `HOWTO.md`, `TODO.md`, and the others) move into the
  kernel's documentation, or are removed.
- The `dan-maio` repositories become ordinary forks again.

### 9.5 Assessment

Sections 9.2 and 9.3 are weeks of work, not days. The two largest items are
moving the tests to `tests/sources` and fixing macOS. Neither depends on
upstream stopping its changes, so both could start now; a stable upstream only
means no more merges in between.
