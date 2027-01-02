---
name: smp-suite-qemu-tests
description: Run every emulated (QEMU) and latest native test configuration of the µOS++ IIIe SMP suite (rtos/tests, the `latest` group: 16 QEMU pairs and 2 native pairs, debug and release, 36 configurations), one configuration at a time, with one rerun of failed cases, and report a per-configuration table. Also how to rerun one configuration or one case. No hardware.
---

# All QEMU and native tests of the SMP suite

The tests project is `rtos/tests` in the suite (not `tests/`). The setup of
`smp-suite-setup` must have run (`install-latest`, `link-dependencies-latest`,
`check-links` clean).

Both suite branches (`smp`, `smp-development-8.1`) run the same matrix. After
a switch between them, `xpm run clean --config <C>` for each configuration
first (never delete a build folder); say in the report which branch and
kernel commit were tested.

## The matrix comes from package.json

Do not guess it; read it:

```sh
cd ~/Work_SMP/micro-os-plus-iii-suite/rtos/tests
node -e 'const p=require("./package.json").xpack.properties;
console.log(p["configs-emulated"].join("\n"))'
```

The `latest` group (`compute-latest-configs`) is:

- the native pairs `synthetic-posix-cmake-gcc` (not on macOS) and
  `synthetic-posix-cmake-clang`;
- every pair of `configs-emulated`. On 2026-12-23: `qemu-cortex-m0`, `-m3`,
  `-m4f`, `-m7f`, `2xcortex-m33`, `pico2-1cpu`, `cortexm-pico`,
  `cortexm-pico2`, `cortexm-pico2-rp2350b-psram`, `aarch32-rpi-zero-2w`,
  `aarch32-rpi3b`, `aarch64-rpi-zero-2w`, `aarch64-rpi3b`, `aarch64-rpi4b`,
  `qemu-riscv32`, `qemu-riscv64` (each `-cmake-gcc`).

Every pair runs as `<pair>-debug` and `<pair>-release`: 36 configurations.
`qemu-riscv32` and `qemu-riscv64` have 18 cases each since 2027-01-01
(`smp-clock-test`, the only one there with two harts; before it 17).

Not in `latest`, and not run unless asked: `synthetic-posix-cmake-sys` (system
compilers), the versioned native toolchains (`-gcc11`… `-clang19`, the `all`
group), and every board configuration (`configs-boards`, hardware).

## Run them all: the bundled runner

`xpm run test-latest` stops at the first failure. Use the runner next to this
file instead; it goes through every configuration and reruns failed cases
once:

```sh
D=<scratchpad>/qemu-run                  # a fresh log folder
bash ~/Work_SMP/micro-os-plus-iii-suite/.claude/skills/smp-suite-qemu-tests/run-latest.sh "$D"
```

Start it in the background (it takes about 1 to 2 hours) and wait for the
completion notification; do not poll. Then read `"$D/summary.txt"`: one line
per configuration,

```
<config> | PASS|FAIL | <seconds>s | <CTest summary> | first: … | failed: … | rerun: PASS|FAIL
```

and the line `ALLDONE` at the end. The last three fields are present only
when the first run failed.

Only some pairs: `run-latest.sh "$D" ~/Work_SMP/micro-os-plus-iii-suite aarch32-rpi3b-cmake-gcc qemu-riscv64-cmake-gcc`.

Nothing else may build in `rtos/tests` while it runs.

## By hand, one configuration

```sh
cd ~/Work_SMP/micro-os-plus-iii-suite/rtos/tests
C=aarch64-rpi4b-cmake-gcc-debug
xpm run setup --config $C          # always before build
xpm run build --config $C
xpm run test  --config $C          # ends: 100% tests passed, 0 tests failed out of N
```

One pair, both build types, stopping at the first failure: `xpm run test-<pair>`.

## One case

```sh
ctest --test-dir build/$C -N                       # list the cases
ctest --test-dir build/$C -R '^<exact name>$' -V   # -R is a regular expression: anchor it
ctest --test-dir build/$C --rerun-failed --output-on-failure
```

If `ctest` cannot find QEMU, put the folder's tools first:
`PATH="$PWD/build/$C/xpacks/.bin:$PATH" ctest …`.

## Judging the results

- PASS only with the CTest line `100% tests passed`.
- **Known intermittent failures** (`TODO.md` items 5 and 7). A rerun normally
  passes; record "passed on retry" and name the case:
  - `smp-pipeline-test-qemu` stalls or times out on `aarch32-rpi3b`,
    `aarch32-rpi-zero-2w` and `aarch64-rpi3b` release (QEMU only);
  - on 2026-12-31, once, release build: `tutor-10-flags-4cpu-qemu` on
    `aarch64-rpi4b`;
  - `smp-pipeline-test-host` crashes now and then on the native gcc debug and
    clang release builds.
- **`cmsis-os-validator` is no longer on that list**: its intermittent failure
  (`RV_MsgQueue`, `RV_MailQueue`) was a fault of the AArch32 and AArch64 ports,
  fixed on 2026-12-31 on `smp-development-8.1` (`TODO.md` item 6). There, a new
  failure is a new fault: report it. The `smp` branches do not have the fix.
- A failure the rerun does not fix: report the case names, a short extract of
  the failed output (`$D/<config>.log.rerun`), and the log path. Do not
  delete the build folder, and do not change sources to make it pass unless
  the user asks.
- `This platform must be built with the pinned xPack …`: `build` ran before
  `setup`. Delete `build/$C/CMakeCache.txt` and `build/$C/CMakeFiles/`, then
  `setup`, `build`, `test`.
- A link error naming another clone's path: run `xpm run xpm-link-submodules`
  at the suite root and `xpm run link-dependencies --config $C`.

## The report

A table of the 36 configurations: result, tests passed of total, time,
retries; the total of tests; each persistent failure as above; the suite
commit tested; "no hardware test was run". Results from earlier runs, for
comparison: 2026-12-19, 36 configurations, 486 tests, 0 failed, 0 retries;
2026-12-31, on `smp-development-8.1` with upstream's updates, 36 configurations,
570 tests (the 486 and the Pi 4 tutor's 42, debug and release), 0 failed,
2 passed on retry; the same day, with the kernel patches of HOWTO 13.8, 570
tests, 0 failed, 0 retries; 2027-01-01, with the six patches of HOWTO 13.9, 580
tests (`smp-cpu-online-test` makes 10 more), 0 failed, 0 retries.
