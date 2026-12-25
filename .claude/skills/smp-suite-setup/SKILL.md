---
name: smp-suite-setup
description: Clone the µOS++ IIIe SMP suite (dan-maio/micro-os-plus-iii-suite, branch smp or smp-development-8.1) with all its submodules into ~/Work_SMP and do the one-time npm and xpm setup, with the checks that prove it worked. Use when the suite has to be made from nothing, refreshed, or its xpm links repaired.
---

# Clone and set up the SMP suite

The suite folder is `~/Work_SMP/micro-os-plus-iii-suite` unless the user names
another. Every command below runs with the commit-graph workaround of git
2.56.1:

```sh
export GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=core.commitGraph GIT_CONFIG_VALUE_0=false
```

## Part 1: the clone

Choose the branch: `B=smp` (default), or `B=smp-development-8.1` (the SMP
suite on upstream's 8.1 kernel, HOWTO section 13). It names the same branch
in `rtos` and the five ports through `.gitmodules`.

**From nothing** (the folder must not exist or must be empty; never delete a
non-empty folder without asking):

```sh
mkdir -p ~/Work_SMP && cd ~/Work_SMP
git clone -b $B --recurse-submodules \
  https://github.com/dan-maio/micro-os-plus-iii-suite.git
cd micro-os-plus-iii-suite
git remote add upstream https://github.com/micro-os-plus/micro-os-plus-iii-suite.git
git fetch upstream
git branch --track master origin/master
git branch --track development origin/development
```

That one clone fetches every submodule from where `.gitmodules` points (the
SMP kernel and ports from `dan-maio`, the rest from upstream and third
parties). Nothing has to be adapted by hand.

**An existing clone** (keep local changes; never reset):

```sh
cd ~/Work_SMP/micro-os-plus-iii-suite
git status --porcelain                 # report anything listed
git fetch origin && git fetch upstream
git pull --ff-only origin $(git branch --show-current)
git submodule sync --recursive
git submodule update --init --recursive
```

**Check:**

```sh
git rev-parse --abbrev-ref HEAD                  # smp or smp-development-8.1
git log -1 --format='%h %cs %s'
git submodule status | wc -l                     # 31 on 2026-12-23
git submodule status | grep -c '^[^ ]'           # must be 0
```

A line starting with `+` (other commit), `-` (not checked out) or `U`
(conflict) is a problem: report it, then `git submodule update --init
--recursive` once.

**Switch an existing clone** (only when the user asks; commit or report local
changes first):

```sh
git fetch origin
git switch smp-development-8.1          # or: git switch smp
git submodule sync --recursive
git submodule update --init --recursive
```

The kernel and the ports change with the switch: `xpm run clean --config <C>`
for each configuration before the next build (never delete a build folder).

In the suite, every submodule is a detached HEAD. That is normal. Before
editing one, switch it to its branch (`smp-suite-commit`).

### The files that are not in git

They are needed only for some hardware tests; copy them by hand when the user
asks for those boards:

| File                                                | Folder (under `rtos/tests/platforms/`)                                                                                                     |
| --------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------ |
| `rtw8723d_fw.bin` (MangoPi Wi-Fi)                   | `riscv-mangopi-mq-pro/wifi/src/third_party/rtw88/`; from `zstd -d /usr/lib/firmware/rtw88/rtw8723d_fw.bin.zst -o <folder>/rtw8723d_fw.bin` |
| `fmacfw_8800d80_*u02.bin` (VisionFive 2 Lite Wi-Fi) | `riscv-visionfive2-lite/tests/smp-wifi/third_party/aic8800/`                                                                               |
| `wifi-credentials.h` (ESP32-C6 Wi-Fi)               | `riscv-esp32c6-weact/tests/wifi-scan/`; written by the user, `chmod 600`, git-ignored; check with `git check-ignore -v <file>`             |

Never print the content of `wifi-credentials.h`. A new clone does not have
the git-ignored files: copy them from an older clone, file to file, without
showing them (`install -m 600 <old>/<path> <path>`), then check with
`git check-ignore -v <path>` that git ignores the copy.

## Part 2: the one-time setup

```sh
cd ~/Work_SMP/micro-os-plus-iii-suite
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

Redirect the output to a log in the scratchpad and show only its end; the
installs print a lot.

**What each does:**

- `npm install` at the root: the suite's maintenance tools (Prettier, the
  helpers).
- `npm --prefix rtos/tests install`: the tests' tools.
- `xpm run xpm-link-submodules`: registers every submodule that has an
  `xpack` section in `package.json` with `xpm link`. The registrations are
  machine-wide: **this checkout becomes the active suite**; any other clone
  (for example `~/Work_SMP_`) stops being linked until it runs the same
  action again. The SMP suite keeps
  `foreach-submodule.mjs --has-property=xpack -- xpm link` for this action;
  upstream's form (`--has-xpm-action=xpm-link`) would skip the SMP
  submodules, which have no `xpm-link` action.
- `xpm install` in `rtos/tests`: the tests project itself.
- `install-latest`, `link-dependencies-latest`: the pinned tools (CMake,
  Ninja, cross GCC, QEMU) into `~/.local/xPacks` and the links into every
  build folder of the `latest` group (2 native pairs and 16 emulated pairs,
  36 configurations).

**Checks that must pass:**

- `check-groups`: every group names existing configurations.
- `check-links` ends with
  `check-links: all links point into <the suite> or into the store`.
  If a link points elsewhere (usually another clone), run
  `xpm run xpm-link-submodules` at the suite root again, then
  `xpm run link-dependencies-latest`.

## One configuration outside `latest`

Board configurations and the other native versions are not in `latest`:

```sh
cd ~/Work_SMP/micro-os-plus-iii-suite/rtos/tests
C=<platform>-cmake-gcc-debug
xpm run install           --config $C
xpm run link-dependencies --config $C
xpm run setup             --config $C
xpm run build             --config $C
```

Never `build` before `setup`. If a folder was built first: delete only
`build/$C/CMakeCache.txt` and `build/$C/CMakeFiles/`, then `setup`.

A bare `cmake` run with the build folder's `xpacks/.bin` first on the `PATH`
breaks FindPython. For `-D` settings use
`cmake -S . -B build/$C -D NAME=value` with the normal `PATH`, then
`xpm run setup --config $C`.
