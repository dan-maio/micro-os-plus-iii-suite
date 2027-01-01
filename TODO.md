# What remains after the migration to the suite's method

The plan of `BUILD-AND-TEST.md`, Chapter 24 (Steps 0 to 10), is done, and its
repositories are on GitHub since 2026-12-04 (item 2); this suite is not. Its
status is in section 24.8 of `BUILD-AND-TEST.md` (here, a copy of
`~/TMP/micro-os-plus-iii-suite`'s, where it is maintained), and its results and
lessons in Chapter 25. What remains, most important first. Written on
2026-12-02.

## Needs the hardware or a decision

1. **The board runs by hand after the migration.** On 2026-12-03, debug builds,
   every hardware test of these boards passed, the host sides run beside them
   (`ctest -L hwd` in the build folder):

   | Board                    | Tests | Notes                                                                                                                                                                                                                                                           |
   | ------------------------ | ----- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
   | `aarch64-rpi4b`          | 21    | `eth-tcp-server` with `eth-tcp-host.py` (board at `192.168.1.191`), `usb_big_test` with `usb_test_host --big`                                                                                                                                                   |
   | `aarch64-rpi3b`          | 17    | 2026-12-13, `PROBE=olimex`; `eth-tcp-server` with `eth-tcp-host.py` (the board found by its MAC, `b8:27:eb:...`)                                                                                                                                                |
   | `cortexm-pico2`          | 21    | the two USB tests with `platforms/riscv-pico2/usb-host.py`, run by hand: CTest does not start it on this platform                                                                                                                                               |
   | `riscv-pico2`            | 21    | needs the Raspberry Pi OpenOCD (`UOS_RISCV_PICO_OPENOCD`; not found on this machine, built from source for the run)                                                                                                                                             |
   | `aarch32-rpi-zero-2w`    | 18    | `PROBE=cmsis-dap`; Wi-Fi tests need `WIFI_TEST_SSID`/`WIFI_TEST_PASS` at configure time; `usb_test` with `send_file.py`                                                                                                                                         |
   | `aarch64-rpi-zero-2w`    | 18    | as above                                                                                                                                                                                                                                                        |
   | `aarch32-luckfox-lyra`   | 21    | over several runs (below); `smp_test6` with `usb_test_host --big` (1 MiB), `smp_test7` with a file of at most 512 KiB, not a multiple of 512 bytes (8000 bytes of text), and `y` typed on the UART; the host tool is built from `tests/smp_test6/host` (`make`) |
   | `riscv-visionfive2-lite` | 26    | `UOS_VF2_PROBE=picoprobe` (the Pico probe, not the DAPLink); the Wi-Fi tests need the AIC8800 firmware in `smp-wifi/third_party/aic8800/` (not in git; copied from smp2)                                                                                        |
   | `riscv-mangopi-mq-pro`   | 18    | no microSD card in the board; the Wi-Fi tests need `rtw8723d_fw.bin` in `wifi/src/third_party/rtw88/` (not in git; copied from smp2)                                                                                                                            |
   | `riscv-milkv-duo`        | 20    | booted from its SD card (fip.bin)                                                                                                                                                                                                                               |
   | `riscv-ch32v307-evt`     | 9     | `usb-cdc-stream` needs a data cable from the board's P6 (USB HS) to the PC                                                                                                                                                                                      |

   Left: the release builds, and the boards not run yet (`aarch32-rpi3b`, the
   other Cortex-M and RISC-V Pico boards). Run
   `send_file.py` as `python3 send_file.py`, not `python3 -I`: it imports
   `host_xfer.py` from its own folder.

   Open on the Lyra: in a full run the 7 tests after `smp_test5` failed while
   OpenOCD loaded them (`Failed to write memory at 0x80110080`, an address in no
   image), then a reset did not reach the board; each passed run alone, and
   `smp_test5` then `smp_test7` passed in a row. `smp_test7`'s gadget queues a
   64 KiB read after the header: a file that is a multiple of 512 bytes never
   completes it (no short packet). On 2026-12-13 (suite after the merge of
   upstream's `cae61f0`) only `smp_test5` failed so, at the same address; it
   passed alone, and every test after it passed in the full run.

   On the VisionFive 2 Lite's Wi-Fi the PC's first TCP connection, right after
   the board's beacon, failed with "No route to host" in both runs (an ARP
   exchange lost; the AP also rejects the board's first join); `wifi_fs.py` now
   retries the connection. Its Ethernet linked at 100 Mb/s, as known: the
   kernel's `c8636f93` (2026-11-29) made the GMAC work at 10/100 Mb/s and
   records that the link falls back to 100 Mb/s on the cable and switch port in
   use; the 1000 Mb/s path was not re-run after that change (it needs a link
   that negotiates gigabit).

   A flaky USB link to the CMSIS-DAP probe (the probe on another hub) broke the
   Zero 2 W runs: reset sessions passed without resetting the board, and a test
   was loaded over the previous one. The reset fixture now fails, after three
   tries, when OpenOCD could not drive the board (`cmake/uos-hwd-reset.cmake`).

2. **The suite's GitHub home.** Published on 2026-12-04, under `dan-maio`: the
   kernel (13 commits on `smp-2026-11-27`), the five ports (one commit each on
   `smp`) and the five device packages (new public repositories, `smp` the
   default branch); `.gitmodules` points at them. A clone of the upstream suite
   with these submodules (in `/tmp`, `ADD-SUBMODULES.md` section 13) recorded
   the same commits as this suite and passed `test-ci` (106 tests) and the Pi 4
   B's QEMU tests.

   The suite's GitHub home is the fork `dan-maio/micro-os-plus-iii-suite`,
   branch `smp`. Since 2026-12-05 the fork follows upstream's `development`
   branch: its `development` mirrors upstream's, and `smp` is upstream's
   `development` plus the SMP commits (`HOWTO.md` section 3.2); upstream's
   `development` was merged again on 2026-12-09 (`b672fc4`, merge `02f364e`),
   and the fork's `development` and `master` were brought level with it. This
   `~/Work_SMP` folder is a clone of the fork (`origin`, with `upstream` as a
   second remote), and `smp` is pushed from it; the fork's workflows run on
   GNU/Linux, and on macOS as non-blocking jobs (item 4).

   Left: the device packages' `package.json`, which still name
   `micro-os-plus/micro-os-plus-iii-devices-*` as their repository.

## Left from the plan

3. **`xcdl-test.jsonc` per test application** (part of Step 6). The test
   applications (`rtos/tests/sources/*`) and the board tests
   (`rtos/tests/board-tests/`) keep their hand-written `CMakeLists.txt`. It
   works as it is; this is conformance with the suite.

4. **macOS: the SMP tests fail; tested by the CI, non-blocking. Windows: not
   verified.** The SMP synthetic POSIX port did not build on macOS (CI of
   2026-12-04: `SIGRTMIN` and `::sigismember` in `os-decls.h` and
   `os-inlines.h`; its non-Linux branch still called `timer_create()`). Since
   the port's `acd97e6`, without per-thread timers a tick thread sends the tick
   to each CPU with `pthread_kill()` (`SIGUSR2`, the IPI `SIGVTALRM`), counting
   the ticks an ordinary signal absorbs. On Linux the generated code is
   unchanged, and the macOS path, forced with `OS_USE_POSIX_TICK_THREAD`, passed
   the native clang debug tests (20 of 20). On macOS Intel (CI of 2026-12-04)
   the native tests build and start, and those that use only CPU 0 pass, but the
   secondary CPUs never receive their tick or IPI: the signals are sent to the
   right thread and are not blocked, yet macOS does not deliver them (two
   diagnostic runs; details in `MACOS-NATIVE-TESTS.md`). Finding the cause needs
   a real Mac or a standalone probe. Since 2026-12-09 the macOS runners run
   again in the workflows, as non-blocking jobs (`continue-on-error`), so that
   the fault stays visible without failing the runs; they become blocking once
   it is fixed. Windows: not verified (libucontext).

## Problems found during the migration

5. **`smp-pipeline-test-qemu` on `aarch32-rpi-zero-2w` stalls now and then under
   QEMU** (about 1 run in 15 to 30, more under host load). Investigated on
   2026-12-03; the cause is a QEMU bug, not µOS++:

   - The guest's clock almost stops (0.7 s of guest time in 25 s of host time):
     the four cores re-arm their generic timer about 1 ms ahead and wait in
     `WFI`, and QEMU's main loop stays asleep in `poll` instead of firing the
     timers. Anything that wakes the main loop ends the stall (a gdb connection;
     the test then passes). Under ctest it reaches the timeout.
   - The guest is consistent: the tick count matches the hardware counter
     (CNTPCT) at every tick, and the clock's memory is never overwritten
     (checked with temporary instrumentation, since removed).
   - Not caused by the migration: the `smp2` image of 2026-11-24 stalls the same
     way (2 of 32 runs) under the same QEMU.
   - Not fixed in any QEMU: xPack 9.2.4 and 8.2.6 stall, and so do upstream
     v9.2.0 and today's master (11.1.92), built locally.
   - Masked by slirp: a QEMU built with slirp (the default when libslirp is
     installed; the xPack builds have none) creates a default user-mode network,
     which keeps waking the main loop. Master built with its default features
     passed 160 of 160 runs; the same binary with `-nic none` stalled (1 in 32),
     and so did master built without slirp (1 in 33). A bisect between v9.2.0
     and master was therefore meaningless.
   - No workaround on the command line: an unused monitor socket
     (`-monitor unix:<path>,server,nowait`) still stalled (1 in 26 ctest runs);
     gdb reading the guest every 5 s prevented it (0 of 96), which is not usable
     under ctest.

   Next, if worth it: find why the timer's re-arm does not wake QEMU's main loop
   (`util/qemu-timer.c`, `util/main-loop.c`, `target/arm` gt timers), and report
   it upstream (to be decided). The scripts and the local QEMU builds are in
   this session's scratch folder, not kept.

   ```sh
   cd rtos/tests/build/aarch32-rpi-zero-2w-cmake-gcc-debug
   PATH=$PWD/xpacks/.bin:$PATH ctest -R smp-pipeline-test-qemu --repeat until-fail:30
   ```

   Not only on the Zero 2 W under AArch32: on 2026-12-05 the same timeout (1000
   s) occurred on `aarch64-rpi-zero-2w` release (twice, in two runs of
   `test-latest`) and on `aarch32-rpi3b` debug; each passed on a rerun.

   Much more often on `aarch64-rpi3b` release: on 2026-12-09 (suite `3818c54`,
   in `~/Work_SMP`) it timed out in the second full run of the day, and again in
   1 of 2 reruns of the test alone. Then 10 runs of the test alone, one at a
   time, with no other load, each stopped after 150 s (a normal run takes 32 s):
   7 passed, 3 hung, the guest's progress lines stopping at t = 11, 6 and 7 s.
   The same picture as on the Zero 2 W (the output stops, nothing fails). The
   first run of the same day passed it. This board is the best place to study
   the stall: about 1 run in 3.

   ```sh
   cd rtos/tests/build/aarch64-rpi3b-cmake-gcc-release
   PATH=$PWD/xpacks/.bin:$PATH ctest -R smp-pipeline-test-qemu --repeat until-fail:10
   ```

   Again on 2026-12-13, after the merge of upstream's `development` (`cae61f0`),
   in a fresh clone in `~/Work_SMP`: `aarch32-rpi3b` debug, the guest's progress
   lines stopping at t = 29 s of 30, then the 1000 s timeout; it passed in 2
   reruns of the test alone (30.5 s each). The same day the test passed on
   the real boards, every time: the Pi 3 B in AArch64 (33.7 s), the Zero 2 W
   in AArch32 (38.2 s), the Pi 4 B, the Lyra and the MangoPi; the stall is
   QEMU's alone.

6. **Solved: the CMSIS RTOS validator failed now and then under QEMU**, on the
   Pi 3 B, the Pi 4 B and the Zero 2 W, AArch32 and AArch64 (`RV_MsgQueue.c` line
   188, `TC_MsgFromThreadToISR`; `RV_MailQueue.c` line 238,
   `TC_MailFromThreadToISR`); seen since 2026-12-04, and a rerun usually passed.
   It was not QEMU timing, as first thought, but a fault of the AArch32 and
   AArch64 ports. The validator's interrupt handler receives a message;
   `message_queue::try_receive()` copies it in an
   `interrupts::uncritical_section`, which unmasked the interrupts although the
   caller was a handler. A pending tick then ran a second handler inside the
   first, which took the next message before the first one was delivered: out of
   order. A busy PC only makes a pending tick more likely; a board could show it
   too, rarely.
   Fixed on 2026-12-31 (`aarch64` `56ca57b`, `aarch32` `ab34bbe`): in a handler,
   the interrupts stay masked. Reproduced on demand by running the test 12 at a
   time (`aarch64-rpi4b` debug): without the fix 30 of 30 runs failed, with it 30
   of 30 passed. The RISC-V validator passed 12 of 12 under the same kind of
   load, without a change. Results in `HOWTO.md`, section 13.8. If the validator
   fails again, it is a new fault: do not just run it once more.

7. **`smp-pipeline-test-host` crashes now and then on native clang release**: a
   null read in `os::rtos::port::scheduler::switch_stacks()` on CPU 1, from
   `clock::sleep_for()` in the pipeline's SD-writer or worker thread, after 16
   or 28 s of the 30 s run (2026-12-04: 2 of 8 full clang-release runs here; 0
   of 20 runs of the test alone). Not caused by the macOS change: the port's
   generated code for Linux is identical before and after it; seen with both
   tick mechanisms. Not seen in debug builds. Next: run it in a loop under the
   full suite's load, with a debugger or core dumps, and look at what
   `switch_stacks()` reads as null (a thread's context or the next thread).
   Again on 2026-12-09, in the second full run of the day (suite `3818c54`): the
   SD-writer thread, from `sleep_for()`, after about 8 s; the configuration
   passed 20 of 20 on a rerun.
   Again on 2026-12-13, after the merge of upstream's `cae61f0`, and for the
   first time in a debug build: native xPack GCC debug, run while a board's
   hardware tests ran on the same PC. The SD-writer thread, from `sleep_for()`
   (`smp-pipeline-test/main.cpp` line 394), `critical_section::enter()`,
   `reschedule()`, `switch_stacks()`, a null read on CPU 3 after about 7 s. A
   new clue: the crash report lists the same thread, `sdwrt1`, as the current
   thread of CPU 2 and of CPU 3, which points to the hand-over of a thread
   between two CPUs in the POSIX port's `switch_stacks()`, rather than to the
   test.

8. **`raspberrypi-pico`** runs `xpm link @xpack-3rd-party/raspberrypi-pico-sdk`,
   which has no submodule and no development link on this machine, so its
   `link-dependencies` fails on that line. The configuration builds with the
   installed release. Either add the Pico SDK as a submodule
   (`external/raspberrypi/pico-sdk/`) or remove that link command. The merge
   of 2026-12-13 (upstream's `cae61f0`) brought the Pico SDK submodule (now
   `external/raspberrypi/pico-sdk`, moved from `3rd-party/` in the merge of
   2026-12-19), which `xpm-link-submodules` links: check whether
   `link-dependencies` of `raspberrypi-pico` now passes, and close this item
   if it does.

9. **The USB CDC host script gives up when the new tty is busy.** On
   2026-12-13, on the Milk-V Duo (`smp-test-usb-cdc-acm`), the host script
   (`rtos/tests/platforms/riscv-pico2/usb-host.py cdc`, started by
   `cmake/uos-hwd-host.py`) found `/dev/ttyACM1` as soon as the board's device
   enumerated, and failed to open it with `[Errno 11] Resource temporarily
unavailable`: another program had just opened it, most likely ModemManager,
   which probes every new `ttyACM` device. The test failed on the PC side
   while the board waited for its line; the same script run by hand a minute
   later passed, and so did the test rerun alone. Fix: retry the open for a
   few seconds on `EAGAIN` and `EBUSY` before giving up.
   Seen again on 2026-12-31, on the VisionFive 2 Lite, same test: no other
   program had the port open when looked at a little later, ModemManager was
   running, and the rerun passed.
   A related failure the same day, on the same board: `smp-test-usb-cdc-file`
   ended with `bad reply header`, once; the first 140 bytes of the board's reply
   (the 12-byte header and 128 bytes of the file) did not reach the host script,
   and the rest was in order. A `tio` had been open on `/dev/ttyACM1`, the name
   the device then got, shortly before the run, and may have read them; 6 of 6
   runs without it passed. Not proven: a loss in the board's USB driver would
   look the same. If it comes back with no other program on the port, look there.
   A third cause, on 2027-01-01, on the Milk-V Duo: the script takes the first
   `cafe:4013` on the bus, and that was the VisionFive 2 Lite's, still there after
   its own USB test. Limited to the Duo's USB port, and retrying the open, it
   passed. Fix: an option of the script to name the USB port, besides the retry.

10. **Lyra tests that pass without their PC side.** On 2026-12-13
    `smp_test6` reported `RESULT: PASS` in a full run in which its host tool
    (`usb_test_host --big`, 1 MiB) lost the device after its first read
    (`LIBUSB_ERROR_IO`, then `LIBUSB_ERROR_NO_DEVICE`) and sent nothing; rerun
    alone, with the tool started 5 s after `2207:0019` appeared, the transfer
    passed (1 MiB echoed identical, in 91 s), but the board's verdict came at
    75 s, before the transfer ended. `smp_test_int3` and `smp_test_int4`
    passed too with no `kbd_forward` started by the run. The verdict of these
    tests should require their PC side (the bytes received and their CRC, the
    keystrokes counted), or report SKIP without it.

## In one release

11. **Remove the former names.** The former action names were removed on
    2026-12-09, as upstream has none (53 actions: `test-native-cmake*`,
    `link-deps`, `link-deps-all`, `test-<platform>-cmake`, `build-<board>-cmake`,
    `test-cortex-cmake`, `test-smp-cmake`, `test-qemu-riscv-cmake`,
    `test-synthetic-posix-cmake`, `install-qemu-cortex-latest`,
    `test-qemu-cortex-latest`, `run-qemu-cortex-latest`, `clean-cortex-cmake`,
    `clean-synthetic-posix-cmake`, `clean-native-cmake`); the two family chains
    became upstream's `test-qemu-cortex-cmake-all` and
    `test-synthetic-posix-cmake-all` (`rtos/docs/tests/RUNNING-TESTS.md`). Left:
    the `native-cmake-*` configurations and the `prepare` alias, and `link-deps`
    in the README of the `riscv` and `cortexm` ports.

12. **The Pi 3 B Ethernet on AArch32.** `aarch64-rpi3b` has `eth-net` and
    `eth-tcp-server` since 2026-12-13 (kernel `c2b17c75`); `aarch32-rpi3b` has
    neither. The `net/src/` sources should build for AArch32 with the cache
    maintenance in `usb_host.cpp` done through CP15, as the bcm283x gadget
    driver does.
13. **The Pi 3 B's USB power-on call times out.** On 2026-12-13 the aliased
    `SET_POWER_STATE` (USB, wait for the domain) of
    `micro-os-plus-iii-devices-bcm283x` timed out and its retry got no answer
    either (`g_last_alias` 0, `g_last_code` 0, read through OpenOCD). USB
    works because the firmware leaves the domain on. Worth a longer wait for
    that call. Before the mailbox fix `b23ac6f`, the late reply also answered
    the next call (the Ethernet MAC query).
14. **The Zero 2 W's `led.hpp` talks to the mailbox on its own.** Its
    `set_state()` rings the property channel with a lock of its own, not the
    one in `mailbox.cpp`. Since `b23ac6f` a call drains stale replies before
    it rings, so an LED call running at the same time on another core can
    lose its reply (it returns false). Better: let `led.hpp` call
    `mailbox::property_call()`.
15. **The Pi 3 B's USB host does no split transactions.** `usb_host.cpp`
    enumerates only high-speed devices behind the LAN9514's hub; full- and
    low-speed devices (keyboards, mice) are skipped. Needed for a USB host
    test with such devices; a USB 2.0 stick would work as it is.

16. **Merge upstream into the kernel and port forks.** The suite merge keeps
    the kernel and the five ports at the SMP commits, so upstream's changes to
    them arrive only by merging upstream's `xpack-development` into each fork.
    On 2026-12-13: the kernel lacks 165 upstream commits (shared history since
    2026-10-01; 24 patches missing, 103 diverged), including fixes #144 to
    #162; `cortexm` 30 (its review fixes #1 to #12, Armv8-M stack limits);
    `synthetic-posix` 26 (fixes #3 to #6); `aarch32`, `aarch64` and `riscv` 1
    each. Do it in a separate branch per fork, then QEMU everywhere and the
    boards. HOWTO section 1.1 has the table.
    On 2026-12-31, for the `smp-development-8.1` branches (HOWTO section 13.7):
    the kernel, `aarch32`, `aarch64` and `riscv` are merged up to upstream's
    commits of that day and tested; eight fixes for `cortexm` and two for
    `synthetic-posix` are on their branches `upstream-fixes-8.1`, tested. Left:
    decide whether the suite uses those two branches; the restructuring
    (`cortexm` #10 and #11, `synthetic-posix` #7) and the MVE part of the FPU
    save; and the same work for the `smp` branches.
17. **An incomplete load on the AArch32 Pi 3 B.** On 2026-12-25
    (`aarch32-rpi3b-cmake-gcc-debug`, `PROBE=olimex`) `rtos-apis` crashed in
    nested Data Aborts when it ran straight after `mutex-stress`; after a
    power cycle it passes (15 of 15). Traced: the first fault is in newlib's
    `strlen`, called by the first `trace::printf` of the start-up, because
    the last ~20 KiB of the image (end of `.rodata`, all of `.data`, from
    about `0x50000`) still held `mutex-stress`'s memory. OpenOCD logged
    `Failed to write memory at 0x80010080` (the core's DCC register) during
    `load_image`, then `downloaded <n> bytes` as if the load were complete.
    MMU and caches were off at the load. The same message also appears in
    loads that turn out complete (a full read-back matched the ELF), so a
    check on it alone blocks every run. Open: why that write fails on this
    board, and a reliable check that the load is complete (for example, a
    read-back of the image's end) in `cmake/uos-hwd.tcl`.
18. **Solved: `rtos-apis` sometimes hung on the Pico 2, Cortex-M.** On
    2026-12-31 (`cortexm-pico2-cmake-gcc-debug`) it hung until the 300 s time
    limit in 2 of 3 full runs; in one of them `mutex-stress`, run next, hung as
    well. That one was examined: core 0 was waiting in a semihosting
    `SYS_WRITE` at the first line of the test's output, with no fault. Cause:
    the board programs of `cortexm-pico` and `cortexm-pico2` replace the
    kernel's startup and never called `initialise_monitor_handles()`, so
    `printf()` wrote to handle 0, which for OpenOCD is its own standard input.
    The text was lost, and when that input was a socket that nothing read, it
    filled up and the write blocked. Reproduced on demand with such an input.
    Fixed in the kernel repository (`d7ae9d23`): the console is opened at the
    first write. Results in `HOWTO.md`, section 8.5.

19. **Solved: six patches of the RP2350 OS projects.** Tested and merged into
    `smp-development-8.1` on 2027-01-01 (`rtos` `48298a25`, `cortexm` `734dcbe`,
    `riscv` `a94c133`): QEMU 580 of 580, and ten boards (`HOWTO.md` section
    13.9). The two projects build without any patch since the same day (their
    branch `smp-8.1`), and their images are byte for byte the same. Not run with the patches: the Raspberry Pi
    3 B, the RP2040 Pico and the CH32V307V-EVT.

## Reminders

- One suite is active on a machine at a time: the machine-wide `xpm link`
  registrations now point here. To work in `~/TMP/micro-os-plus-iii-suite`, run
  `xpm run xpm-link-submodules` there, and here again afterwards.
- Commit inside a submodule first (switch it to its branch), then the pointer
  here.
- Do not run `npm version` in `rtos`: its `postversion` script pushes every
  branch and tag.
- Push a submodule's commit before recording it here.
