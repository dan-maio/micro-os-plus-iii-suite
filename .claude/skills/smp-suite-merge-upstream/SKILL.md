---
name: smp-suite-merge-upstream
description: Integrate the latest micro-os-plus/micro-os-plus-iii-suite development branch into the SMP suite's smp branch, keeping the dan-maio kernel, ports, device packages and lwIP; resolve the usual conflicts (.gitmodules, package.json, package-lock.json), adapt renamed xPack targets in rtos/tests, and leave the merge uncommitted for review. Also how upstream's kernel and port changes reach the dan-maio forks.
---

# Take upstream's development into smp

HOWTO section 3.2 and `SMP-SUITE-FROM-UPSTREAM.md` chapter 5 are the
reference. This is for the `smp` branch. On `smp-development-8.1` the kernel
follows upstream's kernel branch `xpack-development-8.1-posix` (skill
`smp-suite-integrate-81`, HOWTO 13.5 and 13.7:
merge it in `rtos` on `smp-development-8.1`, keep the SMP per-CPU parts);
merge upstream's suite into that suite branch only when the user asks, with
`git switch smp-development-8.1` in place of `git switch smp` below. At the suite root, with:

```sh
export GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=core.commitGraph GIT_CONFIG_VALUE_0=false
```

## 1. See what is coming

```sh
cd ~/Work_SMP/micro-os-plus-iii-suite
git status --porcelain                 # must be empty before a merge
git fetch upstream && git fetch origin
git log --oneline smp..upstream/development
git diff --stat smp...upstream/development
```

If the count is 0, stop here: report "smp already contains
upstream/development at <commit>".

## 2. Level the fork's mirror branches (needs the user's OK: it pushes)

```sh
git push origin upstream/development:refs/heads/development
git push origin upstream/master:refs/heads/master
```

These are fast-forwards; the fork's `development` and `master` are never
edited. A refused push means someone committed to a mirror: stop and report.
Skip this step when the user has not approved pushes; the merge works from the
`upstream/development` ref anyway.

## 3. Merge, with the script

```sh
git switch smp
git pull --ff-only origin smp
./smp-merge-upstream.sh                # default ref: upstream/development
```

The script never commits. It:

1. merges with `--no-commit --no-ff`;
2. takes upstream's version of upstream's files (`package.json`,
   `README.md`, `.claude/project.md`), then puts back the SMP entries of
   `.gitmodules` (the `dan-maio` URLs and branches of `rtos`, the five ports
   and the six device packages, and lwIP) and the SMP form of
   `xpm-link-submodules`;
3. keeps `rtos` and the five ports at the commits `smp` had;
4. brings every submodule in;
5. checks: no unmerged file, every SMP `.gitmodules` entry kept, every
   submodule at its recorded commit.

It ends with "The merge is ready, not committed" or "The merge is NOT ready".
To give up: `git merge --abort && git submodule update --init --recursive`.

## 4. What the script leaves, and how it was resolved before

- **`package-lock.json` unmerged** (upstream changed its npm dependencies):
  ```sh
  git checkout upstream/development -- package-lock.json
  git add package-lock.json
  git diff --name-only --diff-filter=U  # must print nothing
  ```
  `npm install` afterwards updates it.
- **A new SMP device package** must be in the script's list
  (`for d in bcm283x esp32 rk3506 rp2xxx stm32f4 storage`), or the merge drops
  its `.gitmodules` entry. Check after every merge:
  ```sh
  git config -f .gitmodules --get-regexp url | grep -c dan-maio   # 12
  ```
- **Moved or renamed submodules** (2026-12-19: `3rd-party/` to `external/`,
  except lwIP): run `git submodule sync --recursive` and
  `git submodule update --init --recursive`, then the setup again.

## 5. Renamed upstream targets in rtos/tests

The SMP tests are in the `rtos` submodule; a merge does not change them.
After upstream renames third-party CMake targets, search `rtos/tests` for the
old names and adapt them (uncommitted; the suite then shows ` M rtos`). The
renames of 2026-12-19, already applied in `rtos`:

| Old                                        | New                                                      |
| ------------------------------------------ | -------------------------------------------------------- |
| `xpack-3rd-party::arm-cmsis-core-cortex-m` | `xpack-3rd-party::arm-cmsis-core-cortexm`                |
| `xpacks::chan-fatfs`                       | `xpack-3rd-party::chan-fatfs`                            |
| `xpacks::arm-cmsis-os-validator`           | `xpack-3rd-party::arm-cmsis-rtos-validator`              |
| `segger::rtt`, `segger::system-view`       | `xpack-segger::rtt`, `xpack-segger::system-view`         |
| `xpack-3rd-party::libucontext`             | `xpack-3rd-party::libucontext-x86` or `-arm64` (by host) |

```sh
grep -rnE 'arm-cmsis-core-cortex-m\b|xpacks::|(^|[^-])segger::|xpack-3rd-party::libucontext([^-_]|$)' \
  rtos/tests/cmake rtos/tests/platforms --include=*.cmake     # 0 lines on 2026-12-23
```

Also align the third-party version ranges in `rtos/tests/package.json` with
the `external/` submodules, and the documents that name old paths.

## 6. After the merge: always the setup and the tests

Upstream may have added submodules, changed actions or moved packages:

```sh
npm install
npm --prefix rtos/tests install
xpm run xpm-link-submodules
cd rtos/tests
xpm install
xpm run install-latest
xpm run link-dependencies-latest
xpm run check-groups
xpm run check-links
```

Then every QEMU and native configuration (`smp-suite-qemu-tests`). Fix what
upstream broke in the JSON or xCDL sources only, the upstream way (regenerate
with `xpm run xcdl-export`).

## 7. Commit only when the tests pass, and only with approval

Ask the user. Then (`smp-suite-commit`):

```sh
git commit                             # the merge, its default message
git push origin smp
```

Record the merge in HOWTO section 3.2 (date, upstream commit, results) and in
`TODO.md` when something stays open.

## The kernel and port forks are separate

The suite merge keeps `rtos` and the five ports at their SMP commits:
upstream's changes to the kernel and ports arrive only by merging upstream's
`xpack-development` into each fork (`TODO.md` item 16). To measure:

```sh
cd rtos
git fetch https://github.com/micro-os-plus/micro-os-plus-iii-rtos-xpack.git xpack-development
git rev-list --count HEAD..FETCH_HEAD          # upstream commits not in the fork
git log --oneline HEAD..FETCH_HEAD | head -30
```

Ports: `micro-os-plus-iii-architecture-{aarch32,aarch64,cortexm,riscv,synthetic-posix}-xpack`.
Doing that merge is a separate, larger task (conflicts in the scheduler core):
do it only when the user asks, on a new branch, then QEMU everywhere and the
boards.
