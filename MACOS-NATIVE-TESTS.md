# macOS native tests: status and history

The state of the native (synthetic POSIX) tests of the µOS++ IIIe SMP suite on
macOS, as run by the GitHub CI: what was done, what works, what fails, and what
remains open. Written on 2026-12-04, for the `smp` branch of
`dan-maio/micro-os-plus-iii-suite`. From that date to 2026-12-09 macOS was not
tested by the CI; since 2026-12-09 it is tested again, as non-blocking jobs
(section 2). The fault in section 7 is unresolved.

## Contents

1. [Summary](#1-summary)
2. [Context](#2-context)
3. [What the macOS port needed](#3-what-the-macos-port-needed)
4. [History of the CI rounds](#4-history-of-the-ci-rounds)
5. [The full audit](#5-the-full-audit)
6. [Current state](#6-current-state)
7. [The open fault: the secondary CPUs stay idle](#7-the-open-fault-the-secondary-cpus-stay-idle)
8. [The diagnostic runs](#8-the-diagnostic-runs)
9. [What is not tested on macOS](#9-what-is-not-tested-on-macos)
10. [Next steps](#10-next-steps)

## 1. Summary

- The native tests build, link and start on macOS (Intel and Apple Silicon). The
  tick keeps the host's time, and the tests that use only CPU 0 pass, as does
  the CMSIS RTOS validator.
- The tests that need the secondary CPUs (1 to 3) fail or time out on macOS: the
  secondary CPUs start and enter their idle threads, but then almost never
  switch again, so no test thread ever runs on them.
- The same code passes all 20 native tests on GNU/Linux, including a
  configuration that reproduces the macOS path (the tick thread, libucontext,
  and sleeps 4 ms too long). The cause is therefore in how macOS delivers or
  handles the signals of the secondary CPUs; it has not yet been identified.
- Two diagnostic runs located the point: on the secondary CPUs, the tick and IPI
  signals are sent to the right host thread, without error, and are not blocked,
  yet macOS never delivers them; the CPUs stay in `sigsuspend()` for the whole
  test. Why macOS does not deliver them is not known.
- Since 2026-12-09 the CI runs macOS again (Intel and Apple Silicon), as
  non-blocking jobs: their results are shown, but a failure there does not fail
  the workflow run. On that day both macOS jobs (`macos-26-intel` and
  `macos-26`) gave the result of section 6 in two runs (suite `98f4f57`, and
  `b6cad90` with the kernel's `0f3054af`): native clang Debug, 5 of 14 passed;
  the GNU/Linux jobs passed.

## 2. Context

The POSIX port (`targets/architectures/synthetic-posix`) runs µOS++ on a host
operating system: each CPU is a host thread, the context switches are
`makecontext()` and `swapcontext()`, the tick and the inter-processor interrupt
(IPI) are signals, and their handlers switch contexts directly.

There is no macOS machine available for development; the only macOS test
machines were the GitHub-hosted runners `macos-26-intel` (Intel, x86_64),
`macos-26` and `macos-15` (Apple Silicon, arm64), in the `test-ci`, `test-pr`
and `test-all` workflows.

On 2026-12-04 all the macOS runners were commented out in the workflows, and
macOS is no longer tested by the CI: GitHub cancelled the Apple Silicon jobs
three times without running them, for lack of runners, and the SMP tests fail on
Intel (section 7). The runners stayed in the workflows as comments.

On 2026-12-09 they were enabled again (`macos-26-intel` and `macos-26` in
`test-ci` and `test-pr`, and also `macos-15` in `test-all`), with
`continue-on-error: ${{ startsWith(matrix.os, 'macos') }}` on the job: the macOS
jobs run and show the state of the fault on every push, but they do not fail the
run. The GNU/Linux jobs alone decide the result. Once the fault is fixed, the
`continue-on-error` line is removed, and macOS becomes blocking.

On macOS the CI builds the native platform with clang only (as upstream does;
there is no native GCC configuration on macOS), plus the QEMU Cortex-M
platforms.

## 3. What the macOS port needed

GNU/Linux and macOS differ in several places used by the port:

| Area                | GNU/Linux                                                  | macOS                                                                          | What the port does on macOS                                      |
| ------------------- | ---------------------------------------------------------- | ------------------------------------------------------------------------------ | ---------------------------------------------------------------- |
| Per-thread timers   | `timer_create()` with `SIGEV_THREAD_ID`                    | not available                                                                  | one tick thread sends the tick to each CPU with `pthread_kill()` |
| Real-time signals   | `SIGRTMIN`, `SIGRTMIN + 1`                                 | not available                                                                  | `SIGUSR2` (tick) and `SIGVTALRM` (IPI)                           |
| Signal queueing     | real-time signals queue                                    | ordinary signals merge                                                         | the ticks missed are counted (`g_ticks_owed`) and paid by CPU 0  |
| Sleep accuracy      | about 1 ms                                                 | several ms for a 1 ms request                                                  | the tick thread owes every period a late wake-up missed          |
| `ucontext`          | supported                                                  | deprecated; on Apple Silicon `makecontext()` cuts pointer arguments to 32 bits | libucontext for all the native tests, as upstream                |
| Linker              | GNU ld (`--wrap`, `-Map`, weak undefined symbols are null) | `ld64.lld` (no `--wrap`; undefined weak symbols are errors)                    | explicit calls instead of `--wrap`; empty weak defaults          |
| Heap section        | ELF section                                                | Mach-O `__DATA,__uos_heap,zerofill`                                            | a Mach-O branch in `heap.cpp`                                    |
| `librt`             | separate (before glibc 2.34)                               | does not exist                                                                 | no `rt` dependency                                               |
| SD-card image tools | `sfdisk`, `mkfs.fat`                                       | not installed                                                                  | no SD-card tests on a macOS host                                 |

## 4. History of the CI rounds

Each round below was one push and one CI run; each fixed the first failure the
previous run showed. This one-failure-per-round approach was too slow, and was
replaced by the full audit described in section 5.

| Round | Failure on macOS                                                       | Fix                                                                                      |
| ----- | ---------------------------------------------------------------------- | ---------------------------------------------------------------------------------------- |
| 1     | `SIGRTMIN` and `timer_create()` do not exist                           | the tick thread and ordinary signals (port `acd97e6`)                                    |
| 2     | `getcontext()` deprecated, `dladdr`, `gregs`, the ELF heap section     | warnings silenced, Mach-O fault PC and heap section (port `a31ee1f`, kernel `03a67a4d`)  |
| 3     | link: `library not found for -lrt`                                     | no `rt` dependency (port `78d0b0b`)                                                      |
| 4     | link: duplicate `_main`                                                | the kernel's `main()` made weak (kernel `652bec5d`)                                      |
| 5     | link: `unknown options: --wrap=os_main`                                | explicit calls on Apple (kernel `3e07f054`)                                              |
| 6     | link: three undefined weak hooks                                       | empty weak defaults on Apple (kernel `75aef51a`)                                         |
| 7     | Intel: 7 of 20 passed; the tick 5.7 times too slow; `sfdisk` missing   | the tick owes the missed periods (port `7f64335`); SD tests left out (kernel `1eae6b43`) |
| 8     | Apple Silicon: crash at the first switch, at an address cut to 32 bits | pointers passed as 32-bit halves (port `c323260`)                                        |
| 9     | Apple Silicon: `Assertion failed: (stack ().check_bottom_magic ())`    | found by the audit: see section 5                                                        |

GitHub cancelled the Apple Silicon job three times without running it ("The job
was not acquired by Runner of type hosted even after multiple attempts …
capacity constraints"); those runs give no information about the code.

## 5. The full audit

Instead of further single fixes, the whole macOS path was compared with
upstream's working setup, and every change was verified on GNU/Linux before it
was pushed.

### Findings

- **libucontext.** Every upstream native test defines `OS_INCLUDE_LIBUCONTEXT`
  and links libucontext, which supports Mach-O. In the SMP suite only three
  tests did (`mutex-stress`, `rtos-apis`, `smp-rtos-apis`), and two of these
  were exactly the tests that passed on Apple Silicon. The other tests used
  Apple's own `ucontext`, which failed with the stack assertion.
- **`_XOPEN_SOURCE`.** The port defined it as `700` and libucontext as `700L`;
  with both on one command line, the CMSIS validator (built with `-Werror`)
  fails on the macro redefinition.
- **`_GNU_SOURCE`.** libucontext's sources must be built without it, as the
  board tests already did; the validator did not.
- **Output lost on timeout.** Under CTest, `stdout` is a pipe and fully
  buffered; a test killed at its timeout lost its `printf()` output.
- **Static scan.** No other GNU/Linux-only interface remains unguarded in the
  native build (`timer_create`, `SYS_gettid` and `gregs` are in GNU/Linux-only
  branches); the link options are split per platform.

### Changes (commits port `36d5ade`, kernel `e87f5ccf`, suite `519eda7`)

| Repository | File                                                           | Change                                             |
| ---------- | -------------------------------------------------------------- | -------------------------------------------------- |
| POSIX port | `xcdl-package.jsonc`, `CMakeLists.txt`, `meson.build`          | `_XOPEN_SOURCE=700L`                               |
| POSIX port | `src/host_cpu.cpp`                                             | the 32-bit halves only with Apple's own `ucontext` |
| kernel     | `tests/platforms/synthetic-posix/cmake/platform-library.cmake` | on Apple, every native test uses libucontext       |
| kernel     | `tests/platforms/synthetic-posix/cmake/artefacts.cmake`        | `-U_GNU_SOURCE` for libucontext in the validator   |
| kernel     | `tests/cmake/uos-tests-run.cmake`                              | no SD-card or network tests on a macOS host        |
| kernel     | `tests/platforms/synthetic-posix/src/stdout-buffering.cpp`     | line-buffered `stdout` in every native test        |

### Verification on GNU/Linux

| Configuration                                                                    | Result                |
| -------------------------------------------------------------------------------- | --------------------- |
| macOS path simulated: libucontext for all, the tick thread, sleeps 4 ms too long | 20 of 20 passed       |
| native GCC debug                                                                 | 20 of 20 passed       |
| native clang debug                                                               | 20 of 20 passed       |
| native clang release                                                             | 20 of 20 passed       |
| the changed files compiled as Apple code (both `ucontext` variants)              | no errors or warnings |

## 6. Current state

GitHub run 47332381541 (commit `519eda7`): both GNU/Linux jobs passed. The Apple
Silicon job was cancelled by GitHub for lack of a runner. The Intel job ran the
14 native tests that are registered on macOS:

| Test                 | Result  | Notes                                                   |
| -------------------- | ------- | ------------------------------------------------------- |
| `mutex-ceiling-test` | passed  |                                                         |
| `smp-mutex-stress`   | timeout | the threads bound to cores 1 to 3 never run             |
| `smp-rtos-apis`      | timeout | core 0 passes; the secondary CPUs never run their part  |
| `mutex-stress`       | passed  |                                                         |
| `rtos-apis`          | passed  |                                                         |
| `smp_test0`          | passed  | only CPU 0 is involved                                  |
| `smp_test1`          | failed  | `pong on c0 (want c1), logger on c0 (want c2)`          |
| `smp_test2`          | timeout | `w1=0 w2=0 w3=0` for 300 s                              |
| `smp_test3`          | failed  |                                                         |
| `smp_test4`          | failed  | 8 workers without affinity: `c1=0 c2=0 c3=0` throughout |
| `smp-pro-cons-test`  | failed  |                                                         |
| `smp-mat-test`       | timeout |                                                         |
| `clock-test`         | timeout | both clock checks `[ok]`; then it does not end          |
| `cmsis-os-validator` | passed  |                                                         |

5 of 14 passed. Compared with round 7, the tick is now correct (`clock-test`:
5000 ticks in 5,001,590 µs of host time) and the build issues are gone; what
remains is a single fault, described next.

## 7. The open fault: the secondary CPUs stay idle

All the failures above have one pattern: nothing ever runs on CPUs 1 to 3. The
clearest evidence is the thread list printed by `smp-rtos-apis`:

```text
main, 4% (2696/65528), wait, 5, 764
idle1, 1% (1272/65528), run, 2, 8
idle2, 1% (1272/65528), run, 2, 8
idle3, 1% (1272/65528), run, 2, 7
drv, 3% (9512/262136), run, 2, 21
idle, 4% (2840/65528), rdy, 2, 6789
```

The idle threads of the secondary CPUs (`idle1` to `idle3`) are running, with
only 7 or 8 switches each, against 6789 for the idle thread of CPU 0. So the
secondary CPUs start, reach their idle threads, and then almost never switch
again. An idle CPU waits in `sigsuspend()` for its tick or an IPI, whose handler
switches to a ready thread; on macOS this apparently does not happen on the
secondary CPUs.

What is known:

- the secondary CPUs come up (`join: c1=3 c2=3 c3=3`);
- the tick of CPU 0 works (CPU 0 switches thousands of times);
- the same code, with the same tick thread and libucontext, works on GNU/Linux;
- the earlier Intel run, with Apple's own `ucontext`, showed the same pattern,
  so libucontext is not the cause.

The diagnostic runs of section 8 narrowed the fault to one point: the signals
sent to the secondary CPUs are not delivered by macOS.

## 8. The diagnostic runs

Two temporary changes (port `fc79cb6` and `d013061`, reverted in `952141e`)
counted, per CPU and on macOS only, and printed once a second to `stderr`.

### Round 1 (GitHub run 47341940981)

| Counter                      | Meaning                                                                                     |
| ---------------------------- | ------------------------------------------------------------------------------------------- |
| `tick sent`, `ipi sent`      | signals sent to that CPU's host thread                                                      |
| `err`                        | `pthread_kill()` calls that failed                                                          |
| `tick got`, `ipi got`        | signals that reached the handler                                                            |
| `ep none`, `locked`, `klock` | why the handler did not switch: nothing pending, the scheduler locked, the kernel lock held |
| `switch`, `back`             | switches started, and resumptions after them                                                |
| `wfi in`, `out`              | entries into and exits from the idle `sigsuspend()`                                         |

On GNU/Linux, with the tick thread forced, every CPU shows `tick got` equal to
`tick sent`, no errors, and one switch per tick. On macOS Intel, the same in
every SMP test (here `smp_test4`, after about 2 s):

```text
[diag c0] tick sent=589 err=0 got=582 | ... switch=582 back=582 | wfi in=0 out=0
[diag c1] tick sent=589 err=0 got=0   | ... switch=0   back=0   | wfi in=1 out=0
[diag c2] tick sent=589 err=0 got=0   | ... switch=0   back=0   | wfi in=1 out=0
[diag c3] tick sent=589 err=0 got=0   | ... switch=0   back=0   | wfi in=1 out=0
```

CPU 0 receives its ticks. CPUs 1 to 3 enter the idle `sigsuspend()` once and
never return from it; every `pthread_kill()` to them succeeds, but their handler
never runs.

### Round 2 (GitHub run 47350505938)

Two explanations were left: the signals go to the wrong host thread, or they are
blocked in the mask given to `sigsuspend()`. Round 2 recorded each CPU's own
`pthread_self()` and thread id against the thread the tick thread signals, and
the membership of the tick and IPI signals in the `sigsuspend()` mask:

```text
[diag c1] target=0x70000d66f000 (tid 92521) self=0x70000d66f000 (tid 92521) same=1 | wfi mask: tick blocked=0 ipi blocked=0 | body: tick blocked=1
[diag c2] target=0x70000d6f2000 (tid 92522) self=0x70000d6f2000 (tid 92522) same=1 | wfi mask: tick blocked=0 ipi blocked=0 | body: tick blocked=1
[diag c3] target=0x70000d775000 (tid 92523) self=0x70000d775000 (tid 92523) same=1 | wfi mask: tick blocked=0 ipi blocked=0 | body: tick blocked=1
```

Both explanations are ruled out: the signals go to the right thread, and they
are not blocked in `sigsuspend()`. The counters of round 1 were unchanged.

### What remains

On macOS, a secondary host thread (created with `pthread_create()` from a µOS++
thread, running on a µOS++ thread stack, its tick blocked when it starts) waits
in `sigsuspend()` with the tick and the IPI unblocked, and `pthread_kill()` of
those signals to it succeeds, yet they are never delivered. The main thread
(CPU 0) receives the same signals, in the same kind of `sigsuspend()`. The next
step needs a real Mac, or a small standalone program on a macOS runner, to find
which of these conditions prevents the delivery.

## 9. What is not tested on macOS

- **SD-card tests** (`sd_test`, `smp-mat-sdcard-test`, `smp-num-test`,
  `smp-pipeline-test`, `smp-shapes-test`): the card image is made with `sfdisk`
  and `mkfs.fat`, GNU/Linux tools. Not registered on a macOS host, for the
  native and the QEMU platforms; the images are still built.
- **Network tests** (`wifi-net`, `wifi-tcp-server`, `eth-net`,
  `eth-tcp-server`): not registered on a macOS host.
- **Native GCC**: not configured on macOS, as upstream.

## 10. Next steps

1. Find why macOS does not deliver the signals to the secondary host threads
   (section 8, "What remains"), on a real Mac or with a small standalone program
   on a macOS runner.
2. Fix the port, verify it on GNU/Linux and on macOS.
3. Make the macOS jobs blocking: remove their `continue-on-error` line from the
   three workflows (enabled as non-blocking on 2026-12-09).
4. Update `TODO.md` (item 4), `README-SMP.md`, `HOWTO.md`, `BUILD-AND-TEST.md`
   and this document.
