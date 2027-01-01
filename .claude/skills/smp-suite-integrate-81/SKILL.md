---
name: smp-suite-integrate-81
description: Integrate the µOS++ IIIe SMP suite on upstream's 8.1 kernel line in a chosen folder. Create or refresh the superproject on branch smp-development-8.1, take in upstream's suite branch development and the upstream kernel branch xpack-development-8.1-posix, resolve conflicts with upstream's single-core RTOS always winning, build the kernel and its tests on every port, run the full emulated test set (native POSIX and QEMU), and push to dan-maio only if every configuration passes. Use when the 8.1 line must be made from nothing, or brought level with upstream.
---

# Integrate the SMP suite on the 8.1 line

The agent `uos-smp-integrator` follows this skill at each start. The folder
is the first argument (default `~/Work_SMP`); the branch is always
`smp-development-8.1`. Every command runs with the git 2.56.1 workaround:

```sh
export GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=core.commitGraph GIT_CONFIG_VALUE_0=false
```

## Step 1: the superproject

Variables:

```sh
FOLDER="${1:-$HOME/Work_SMP}"
SUITE="$FOLDER/micro-os-plus-iii-suite"
B=smp-development-8.1
```

If the folder does not exist or is empty (never delete a non-empty folder
without asking):

```sh
mkdir -p "$FOLDER" && cd "$FOLDER"
git clone -b $B --recurse-submodules \
  https://github.com/dan-maio/micro-os-plus-iii-suite.git
```

If it exists, refresh it:

```sh
cd "$SUITE"
git fetch origin
git switch $B
git submodule sync --recursive
git submodule update --init --recursive
```

Check: `git submodule status` shows no `+` or `-` in front of any of the 31
submodules; `git branch --show-current` says `$B`.

## Step 2: the upstream remotes and the freshness check

```sh
cd "$SUITE"
git remote add upstream \
  https://github.com/micro-os-plus/micro-os-plus-iii-suite.git 2>/dev/null || true
git fetch upstream
cd rtos
git remote add upstream \
  https://github.com/micro-os-plus/micro-os-plus-iii.git 2>/dev/null || true
git fetch upstream
```

Compare, both from the folder that holds the branch:

```sh
# suite: upstream commits not in the local branch
cd "$SUITE" && git log --oneline $B..upstream/development | head -20
# kernel: upstream commits not in the local branch
cd "$SUITE/rtos" && git log --oneline $B..upstream/xpack-development-8.1-posix | head -20
```

If both lists are empty, there is nothing to merge: report that the line is
level with upstream and go to step 5 (setup and tests) or step 6 (push).

## Step 3: the suite takes upstream in

Only if the suite list above is not empty:

```sh
cd "$SUITE"
git merge upstream/development
```

Resolve the conflicts:

- `.gitmodules`: keep the dan-maio entries — the six forks (suite, `rtos`,
  the five ports) on branch `$B`, and lwIP at its tag; take upstream's URLs
  and branches for the rest.
- the submodule pointers: keep the SMP commits of the six forks; take
  upstream's for the unchanged submodules, unless the SMP suite deliberately
  pins another commit.
- the suite's own files (`README.md`, `BUILD-AND-TEST.md`, the workflows):
  take upstream's, then re-add the SMP entries (the six device packages,
  lwIP, the SMP documents).

Do not commit yet; the commit comes in step 6, after the tests.

## Step 4: the kernel takes upstream in, and the SMP work is rebuilt on it

Only if the kernel list above is not empty (or the user asks to redo it):

```sh
cd "$SUITE/rtos"
git switch $B            # or: git switch -c $B smp-2026-11-27, when new
git merge upstream/xpack-development-8.1-posix
```

Resolve with the agent's rules, in this order:

1. **Upstream's single-core RTOS always wins.** SMP is a guarded layer on
   top of it (`OS_USE_SMP_SCHEDULER`, `OS_NCPU`), never a replacement. Where
   upstream and SMP differ and SMP is not strictly necessary for multicore,
   take upstream.
2. File-level rules (HOWTO section 13.5):
   - `tests/`: the SMP version, whole;
   - the build files (`CMakeLists.txt`, `meson.build`, `xcdl-package.jsonc`,
     `package.json`): the SMP version, plus upstream's two POSIX layer
     components in `xcdl-package.jsonc`, then `xpm run xcdl-export`;
   - the scheduler (`os-sched.h`, `os-core.cpp`, `os-thread.cpp`,
     `os-idle.cpp`): upstream's structure, with the SMP per-CPU parts added
     back (`current_thread_[OS_NCPU]`, per-CPU ready lists, per-CPU
     reschedule-pending and rotation flags, the picker skipping a thread
     still current on another CPU);
   - every `scheduler::critical_section` of a kernel object becomes
     `kernel_critical_section`;
   - the rest: upstream's version.
   - Changes of this line that a merge must not lose (HOWTO section 13.8):
     `thread::resume()` sends an IPI to an idle CPU; `scheduler::cpu_online()`;
     the mutex constructed before the scheduler takes no kernel lock; and in the
     ports `aarch32` and `aarch64`, `interrupts::uncritical_section::enter()`
     unmasks the interrupts only outside a handler (`in_handler_mode ()`). The
     tests that catch a loss: `smp-wake-test` (a board only),
     `smp-cpu-online-test`, and `cmsis-os-validator`.
   - The six patches of 2027-01-01 (HOWTO section 13.9), which a merge must not
     lose either: in `rtos`, `os_rtos_thread_switch_out_hook()` and
     `os_rtos_thread_switch_in_hook()` (weak), `thread::acquired_mutexes()`, weak
     `__cxa_get_globals()` and `__cxa_get_globals_fast()`, `mscratch` 0 on core 1
     of the RISC-V Pico 2; in `cortexm`, the check of the save of a thread without
     privilege (RP2350); in `riscv`, `RISCV_USER_MODE` and
     `riscv_port_switch_in_hook()`. **The suite's tests do not catch a loss of
     these**, except by a build error: only the two RP2350 projects use them. They
     pin commits of these branches and apply no patch of their own. After a merge
     that touches these places, say that those projects need their own build and
     self-test before their pins move.
3. **Semantic conflicts escalate.** When the SMP code implies a change to
   upstream's single-core behaviour (a difference of meaning, not a text
   conflict), state the problem, propose at least two solutions with their
   trade-offs, and ask the user to choose one or to propose another. Wait
   for the answer before continuing.

Then make the kernel and its tests build, single core and SMP, on every
port. The build philosophy of upstream is strictly respected: xpm packages,
`xpm link`, xCDL generating CMake, one `build/<configuration>` folder with
the pinned tools. Apply every SMP update or correction this needs (port
contract version 2, the POSIX layer enabled with `OS_INCLUDE_POSIX_LAYER`,
the SMP guards). Iterate build and fix until:

```sh
cd "$SUITE/rtos/tests"
xpm run build --config synthetic-posix-cmake-gcc-debug   # native, single core
xpm run build --config 2xcortex-m33-cmake-gcc-debug      # SMP, two cores
```

pass (and, for the record, one configuration per port: `qemu-cortex-m3`,
`aarch32-rpi3b`, `aarch64-rpi3b`, `qemu-riscv64`, each debug).

### The five ports

`aarch32`, `aarch64` and `riscv`: merge upstream's `xpack-development` into
`$B`, not committed, as for the kernel (`upstream` is
`https://github.com/micro-os-plus/micro-os-plus-iii-architecture-<port>-xpack.git`).

`cortexm` and `synthetic-posix` have diverged too much to merge. Bring over one
fix at a time, only when the user asks, on the separate branch
`upstream-fixes-8.1` (made from `$B`), one commit for each fix:

- leave out what the port already has, and the restructuring;
- a fix to `os-inlines.h` may be needed in all four copies (`include`,
  `include-m33`, `include-rp2040`, `include-rp2350`);
- run the native and Cortex-M configurations, and a board, with the branch
  checked out; compare the compiler's warnings before and after;
- the suite keeps recording `$B` until the user decides otherwise: switch both
  submodules back to `$B` before the suite's commit.

The list of the fixes brought over and left out is in HOWTO section 13.7.

## Step 5: setup and the full emulated tests

```sh
cd "$SUITE"
npm install
npm --prefix rtos/tests install
npm --prefix rtos install
xpm run xpm-link-submodules
cd rtos/tests
xpm install
xpm run install-latest
xpm run link-dependencies-latest
xpm run check-groups
xpm run check-links
```

After a switch between `smp` and `smp-development-8.1`, clean each
configuration before building (`xpm run clean --config <C>`); never delete
the build folders. Then the whole `latest` group:

```sh
sh ../../.claude/skills/smp-suite-qemu-tests/run-latest.sh <log-folder>
```

or, one configuration per port first (HOWTO section 13.4):

```sh
for C in synthetic-posix-cmake-gcc-debug qemu-cortex-m3-cmake-gcc-debug \
         aarch32-rpi3b-cmake-gcc-debug aarch64-rpi3b-cmake-gcc-debug \
         qemu-riscv64-cmake-gcc-debug; do
  xpm run build --config $C && xpm run test --config $C
done
```

A passing configuration ends with `100% tests passed, 0 tests failed out of
<n>`. One rerun of a failed case is allowed (the known intermittent QEMU
failure: the AArch64 `smp-pipeline-test-qemu` timer stall; HOWTO 13.7 has one
more, `tutor-10-flags-4cpu-qemu`, seen once; the validator's is fixed, HOWTO
13.8, so a new one is a real failure); a second failure of the same case is a real
failure.

## Step 6: publish, only if all pass

If and only if every configuration of the group passed:

```sh
cd "$SUITE"
CHECK="$SUITE/.claude/skills/smp-suite-commit/check-secrets.sh"
# the ports and rtos first, then the suite; in each repository that changed:
git status --short                    # know every file; add files by name
git add <files>
bash "$CHECK" staged                  # must end: check-secrets: clean
git commit                            # a merge keeps its default subject
bash "$CHECK" commit HEAD
bash "$CHECK" range origin/$B..HEAD   # clean, or no push
git push origin $B
```

The commit messages follow the skill `smp-suite-commit` (the format, the
issue references, the closing comment). If any configuration failed, push
nothing and report the failures with their CTest summaries.

## The report

One line per configuration (`<configuration>: <n> passed, <m> failed`), the
merge commits taken in (suite and kernel), the commits made, and the pushed
branches. State plainly what passed and what did not; never soften a
failure.
