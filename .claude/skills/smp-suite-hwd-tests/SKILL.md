---
name: smp-suite-hwd-tests
description: Build and run the µOS++ IIIe SMP suite's hardware (hwd) tests on a real board - Raspberry Pi 4 B, 3 B, Zero 2 W, Luckfox Lyra, Pico 2 (Arm and RISC-V), VisionFive 2 Lite, MangoPi MQ-Pro, Milk-V Duo, CH32V307, ESP32-C6 - through CTest, with the safety rules for probes, serial ports, flash and Wi-Fi credentials. Use only when the user asks for tests on a board.
---

# Hardware tests on the boards

Only when the user asks, for the board they name, with the board connected by
them. The procedure for each board is in the suite's `HOWTO.md`: section 7
(common) and section 8 (board by board). Read the board's section first; it
lists the SD card or flash preparation, the probe, the `-D` settings, and the
tests that need something on the PC.

## Safety rules

- **Never open a serial port** (`/dev/ttyACM*`, `/dev/ttyUSB*`,
  `/dev/serial/by-id/*`): the user's `tio` is on it. Ask the user to read the
  console when needed. The one exception is a USB serial test, whose host script
  (`usb-host.py`, `usb-file-host.py`) opens the board's **own** test port
  (`cafe:4013`): only after the user has allowed it for that board.
- **Never kill the user's OpenOCD** or any process you did not start. If a
  probe is busy, say so and ask.
- Do not run `kbd_forward`. Do not change ufw, ModemManager or udev without
  asking.
- **ESP32 flash**: writes only at or above `0x400000`; the file system at or
  above `0x500000`. Never erase the whole flash.
- **Wi-Fi**: the SSID and password come only from the git-ignored
  `wifi-credentials.h` (or `-D WIFI_TEST_SSID=… -D WIFI_TEST_PASS=…` built
  inside a command from that file with `sed`); never print them, never put
  them in a log you show, a document or a commit.
- Run board tests **through CTest** (`ctest -L hwd`), one board per kind of
  probe at a time (or select by `UOS_HW_ADAPTER_SERIAL`). Do not rebuild while
  CTest runs.
- **Several boards at once** need different OpenOCD ports. The Milk-V Duo uses
  the default ones (3333); the VisionFive 2 with `UOS_VF2_PROBE=picoprobe` uses
  3334 to 3337; the Pico 2, the F411 and the Lyra open none. Check with
  `ss -ltnp`. Boards with their own probes run in parallel, each selected with
  `UOS_HW_ADAPTER_SERIAL`, the Lyra too. Never run the USB serial tests of two
  boards at the same time: both appear as `cafe:4013`, and a board's device can
  stay on the bus after its test, so have its cable unplugged first.
- Select tests by name with `-R '^<name>-hwd$'`: the `-hwd-reset` steps are
  fixtures, run by CTest itself, not tests to start or to count.

## Steps

```sh
cd ~/Work_SMP/micro-os-plus-iii-suite/rtos/tests
export GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=core.commitGraph GIT_CONFIG_VALUE_0=false
C=<platform>-cmake-gcc-debug          # see the table
xpm run install           --config $C  # boards are not in the latest group
xpm run link-dependencies --config $C
xpm run setup             --config $C
xpm run build             --config $C
ctest --test-dir build/$C -N -L hwd    # list
ctest --test-dir build/$C -L hwd -V    # or: xpm run test-hwd --config $C
```

`-D` settings (HOWTO 7.4): configure once with
`cmake -S . -B build/$C -D NAME=value` (normal `PATH`), then
`xpm run setup --config $C`; they stay in the cache.

A case passes on its `RESULT: PASS` line. The AArch boards first run a
`-hwd-reset` fixture; if it cannot reach the board, the test is not run (a
power or cable problem, not a test failure).

## Boards (HOWTO section 8; counts of 2027-01-01, `smp-development-8.1`)

| Board                   | Configuration                                | Tests   | Probe / notes                                                                               |
| ----------------------- | -------------------------------------------- | ------- | ------------------------------------------------------------------------------------------- |
| Raspberry Pi 4 B        | `aarch64-rpi4b-cmake-gcc`                    | 24      | CMSIS-DAP (Pico debugprobe) or J-Link; SD with `config.txt` of 8.1; Ethernet, USB host apps |
| Raspberry Pi Zero 2 W   | `aarch32-` / `aarch64-rpi-zero-2w-cmake-gcc` | 20 each | `PROBE=jlink` (default), `olimex`, `cmsis-dap`                                              |
| Raspberry Pi 3 B        | `aarch32-rpi3b` (17), `aarch64-rpi3b` (19)   |         | Ethernet tests (`eth-net`, `eth-tcp-server`) on AArch64 need the LAN and a host script      |
| Luckfox Lyra            | `aarch32-luckfox-lyra-cmake-gcc`             | 23      | RK3506                                                                                      |
| Pico 2, Arm             | `cortexm-pico2-cmake-gcc`                    | 23      | Raspberry Pi Debug Probe                                                                    |
| Pico 2, RISC-V          | `riscv-pico2-cmake-gcc`                      | 21      | the Raspberry Pi OpenOCD (found in `~/.pico-sdk`, here on the external disk)                |
| PiZero (RP2350B, PSRAM) | `cortexm-pico2-pizero-cmake-gcc`             | 16      | XV-Link `0416:5951`; `psram-exec` needs two keys from the user                              |
| WeAct F411              | `cortexm-weactf411-cmake-gcc`                | 5       | WCH-Link in CMSIS-DAP mode                                                                  |
| VisionFive 2 Lite       | `riscv-visionfive2-lite-cmake-gcc`           | 28      | `UOS_VF2_PROBE` daplink or picoprobe; Wi-Fi firmware file (`smp-suite-setup`)               |
| MangoPi MQ-Pro          | `riscv-mangopi-mq-pro-cmake-gcc`             | 18      | `xfel`; Wi-Fi firmware file; 4 more tests with a FAT card in the slot                       |
| Milk-V Duo              | `riscv-milkv-duo-cmake-gcc`                  | 21      | SD with the fip.bin of 8.10; no reset line: a hung board needs the user's power cycle       |
| CH32V307V-EVT           | `riscv-ch32v307-evt-cmake-gcc`               | 10      | WCH OpenOCD in `~/.local/openocd-wch` (found at `setup`)                                    |
| WeAct ESP32-C6-A        | `riscv-esp32c6-weact-cmake-gcc`              | 20      | Espressif OpenOCD (`UOS_ESP_OPENOCD`); flash rule above; Wi-Fi credentials                  |

Check the counts with `ctest -N -L hwd`; they change with the tests. The `smp`
branch does not have `smp-wake-test` and `smp-cpu-online-test`. The Pi 4 B's
count is without the tutor's 42 cases, the VisionFive 2's is 26 without the Wi-Fi
firmware file.

## Before a run

1. The user has said that this board is on; the probe with its serial number is
   on the bus (`lsusb`, `/sys/bus/usb/devices/*/serial`).
2. No other `ctest`, `openocd` or `ninja` runs. Note which ports a `tio` holds
   (`pgrep -af '^tio '`): it must not be the one a USB serial test will get.
3. The build has ended without an error. After a change of a kernel or port
   header it takes minutes (the Pi 4 B with its tutor has 5200 steps), and the
   console stays silent until the first test starts: tell the user.
4. The test commands name the right OpenOCD
   (`ctest --test-dir build/$C -N -V -L hwd | grep 'Test command'`).

When every case fails within a second or two, no test has run: read one log
before blaming the board.

**A test that is silent is not yet stuck.** Before stopping it, compare its time
with the last one (`build/$C/Testing/Temporary/CTestCostData.txt`) and read its
source: it may wait for a key or for a program on the PC. On 2027-01-01 a
`psram-exec` that only waited for the user's keys was stopped for nothing. When it
is really stuck, stop CTest and its OpenOCD (by process id), and read the
registers of both cores **before** any reset.

## Both branches

The procedure is the same on `smp` and `smp-development-8.1`; record each
result under the branch it ran on (HOWTO 8 per board, and 13.6 for
`smp-development-8.1`, with the suite and kernel commits; 13.7 for the upstream
update, 13.8 for the kernel patches of 2026-12-31 and 13.9 for the six
patches of 2027-01-01). Facts from the
2026-12-25 runs on `smp-development-8.1`:

- **A new clone lacks the git-ignored files** (`wifi-credentials.h`, Wi-Fi
  firmware): copy them from an older clone (`smp-suite-setup`). Configure the
  Wi-Fi settings from the file inside one command (HOWTO 8.2); a bare `cmake`
  may return 1 in `FindPython`: check that the cache has both values by their
  length only, then `setup` and `build`. In a **new** build folder run
  `xpm run setup` before that bare `cmake`: otherwise the system CMake creates
  the folder with Unix Makefiles and `/usr/bin/make`, and `setup` fails; mend
  the cache (HOWTO 8.9), never delete the folder.
- **Pico 2, RISC-V:** the Raspberry Pi OpenOCD is on the external disk
  (`/run/media/<user>/<uuid>/home/<user>/.pico-sdk/openocd/`). If it is not
  mounted, mount it as the user (`udisksctl mount -b <dev>`) before `setup`;
  do not build OpenOCD. Remind the user to unmount it afterwards.
- **Zero 2 W JTAG:** `scan chain interrogation failed: all ones` means nothing
  drives TDO (board off, wire loose, probe on another board); `all zeroes`
  means the board holds JTAG down (the probe's reset line on RUN, a loose
  TRST). It is not the clock speed. After the user rewires or power-cycles,
  scan once every 5 s (`init; shutdown`) until `tap/device found:
0x4ba00477`, then run CTest; it took about a minute.
- The host apps (USB, TCP) can be run by Claude when the user asks: build a
  C++ host app into the scratchpad, start it when the device appears
  (`lsusb`), and give the TCP client the address found on the LAN, never a
  `--serial` port.

Facts from the 2026-12-31 runs, with upstream's updates merged (HOWTO 13.7):

- **Pico 2, Arm or RISC-V:** the image in the flash decides the mode, not the
  power cycle. To switch without BOOTSEL, program an image of the wanted kind
  over the probe, with the OpenOCD of the mode the board is in (HOWTO 8.5).
- **Pico and Pico 2, Arm:** the hang of `rtos-apis` is solved since kernel
  `d7ae9d23` (`TODO.md` item 18): the board programs did not open the
  semihosting console, so `printf()` went to OpenOCD's standard input and
  blocked when nothing read it. If a test hangs there again, it is a new fault:
  report it, and do not just run it once more.
- **`Invalid ACK` while loading** (Pi 4, Zero 2 W) is the debug link, not the
  test: ask the user to reset the board, then repeat that test.
- **Pi 4 tutor:** 42 more cases, `tutor-NN-name-Ncpu`; lessons 19 and 21 have
  their own `run.sh` (HOWTO 8.1).
- **Pi 4 B, everything (66 cases):** first the 60 that need nothing from the PC,
  `ctest --test-dir build/$C -L hwd -E 'eth-tcp-server|usb_big_test|tutor-(19|21)-' -V`
  (21 min); then `usb_big_test` and `eth-tcp-server` with their host programs,
  and lessons 19 and 21 with `run.sh 1cpu` and `run.sh 4cpu`. It needs the
  Ethernet cable and the USB-C port on the PC. Set `TMPDIR` to the scratchpad:
  the `run.sh` scripts write their logs and files there.
- **Pico 2, Arm (23 cases):** CTest does not start the PC side of the two USB
  tests. Run the others with `-E usb`; then start each USB case, wait for its
  device (`cafe:4013` CDC, `cafe:4012` HID), and run
  `platforms/riscv-pico2/usb-host.py cdc` or `hid`.
- **After a switch from Arm to RISC-V**, ask the user to power-cycle the board
  before the first test.
- **`--- core N: resumed after a served semihosting call ---`** (AArch64 boards)
  is normal: `uos-hwd.tcl` freed a core that OpenOCD had left halted.
- **RISC-V Pico 2, every case fails at once**, OpenOCD not finding
  `target/rp2350-riscv.cfg`: the build folder was configured while the disk with
  the Raspberry Pi OpenOCD was not mounted. Mount it, `cmake build/<C>`, and
  check the command with `ctest -N -V -L hwd` before the run.
- **USB serial tests:** no `tio` may wait on the `/dev/ttyACM<n>` the board's
  device gets; it can take the first bytes (`TODO.md` item 9).
- **Lyra, no answer to the reset fixture** (`did not reach the board`): ask the
  user to power-cycle the board, then repeat the cases marked `Not Run`.
- **Lyra:** `smp_test6` and `smp_test7` need `usb_test_host`, started 5 s after
  `2207:0019` appears; its own result counts, not only the board's (`TODO.md`
  item 10). `smp_test7` then waits up to 20 minutes for the user's `y` on the
  console. Leave `smp_test_int3` and `smp_test_int4` to the user.

After the RISC-V clock fix of 2027-01-01 (HOWTO 13.10, port `b3df38b`):

- `smp-clock-test` is new in `riscv-pico2` and `riscv-pico2-rp2350b-psram`, so
  there is one case more than in the table. It passed on the WeAct RP2350 board
  and the PiZero, loaded by hand into SRAM; the registered case, from flash, has
  not been run yet.
- With this port the VisionFive 2 Lite (four harts), the boards with one hart and
  the rest of the Pico 2's RISC-V set have not been run: say so in a report.

Facts from the 2027-01-01 runs (HOWTO 13.9):

- **MangoPi:** nothing is printed on USB; its console is UART0 (PB8 TX, PB9 RX),
  and the verdict is read from RAM by `xfel`. If the SD card tests fail while the
  card is found, ask the user to push the card in again, then repeat them.
- **MangoPi, SD card errors that change from run to run** (sector not readable, then
  `errno 5`, then a pass) point to the card's contact, not to the sources; not
  proven on 2027-01-01, but the same sources then passed three times in a row.
- **PiZero in RISC-V mode:** the xPack OpenOCD reads the `DPIDR`, but `examination
failed` for `cm0` and `cm1`, while the Raspberry Pi OpenOCD examines `rv0` and
  `rv1`. Program any Arm test image with the Raspberry Pi OpenOCD
  (`target/rp2350-riscv.cfg`, `program <elf> verify; reset run`), then check with
  the xPack one that both `Cortex-M33` are detected. `cannot read IDR` just after
  the probe was plugged in can pass by itself: try for about 10 s.
- **PiZero, order:** the 13 cases without USB or keys (`-E 'usb|psram-exec'`), HID,
  `psram-exec` (the user presses **ESC**, then **`x`**, on the board's console),
  and the USB serial test last. CTest does not start the PC side of the two USB
  tests (`platforms/riscv-pico2/usb-host.py hid` and `cdc`).
- **The names `/dev/ttyACM<n>` change when a probe is plugged in again.** A `tio`
  that waits for a name that is now free takes the board's USB serial test port
  when it appears. Look with `ls -l /dev/serial/by-id` and `pgrep -af '^tio '`, and
  ask the user to close that one before the USB serial test.
- **A restart of the board or its probe during a run** gives `No such device` or
  `unable to find a matching CMSIS-DAP device` for every case after it: repeat only
  those.
- **The USB serial script takes the first `cafe:4013` on the bus:** before the
  test, `lsusb -d cafe:` must show no device of another board.
- **Zero 2 W, all 20:** first the 17 with `-E 'wifi|usb_test'`, then `usb_test`
  (`send_file.py <file> --get --terminate` once `1d6b:0104` appears), `wifi-net`
  and `wifi-tcp-server`. The board's address is found by its MAC prefix; a probe of
  port 7 that sends nothing does not change the verdict. Check the mode over JTAG
  before the run: `halted in AArch64 state` or `AArch32`.
- **ESP32-C6:** 20 of 20 in 7.5 minutes, in parallel with a board on another
  probe. `fs-test` waits 60 s for an answer, then goes on.
- **Lyra, `Could not read DSCR register`:** the debug link dropped, and the test
  may wait for ever in a semihosting call. Ask for a power cycle and repeat it.

## Tests that need the PC

- Started by CTest: the RISC-V USB tests and the RAM-disk tests
  (`cmake/uos-hwd-host.py`). A USB CDC failure `[Errno 11] Resource
temporarily unavailable` means that another program had just opened the new
  port, most likely ModemManager: rerun that test alone (`TODO.md` item 9). Ask
  the user to close any `tio` that waits for a new `/dev/ttyACM<n>` first.
- Started from a second terminal while the test waits (each listed in the
  board's section of HOWTO 8): give the user the exact command and wait, or
  start it yourself when the user has asked for it.

## Report

Per board: configuration, passed of total, the failed cases with the
`RESULT:` line and a short extract, and whether a failure was the board
(reset fixture, probe) or the test. Hardware results go into HOWTO 8 and
`TODO.md` only with the user's approval (`smp-suite-commit`). Say which cases
passed only on a repeat, and which were not run. Never write that a cause is known
when it is only likely.
