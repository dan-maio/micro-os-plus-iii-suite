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
  console when needed.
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

## Boards (HOWTO section 8; counts of 2026-12)

| Board                 | Configuration                                | Tests   | Probe / notes                                                                          |
| --------------------- | -------------------------------------------- | ------- | -------------------------------------------------------------------------------------- |
| Raspberry Pi 4 B      | `aarch64-rpi4b-cmake-gcc`                    | 21      | J-Link (or `PROBE=`); SD card with `config.txt` of 8.1; Ethernet, USB, PWM             |
| Raspberry Pi Zero 2 W | `aarch32-` / `aarch64-rpi-zero-2w-cmake-gcc` | 18 each | `PROBE=jlink` (default), `olimex`, `cmsis-dap`                                         |
| Raspberry Pi 3 B      | `aarch32-rpi3b` (15), `aarch64-rpi3b` (17)   |         | Ethernet tests (`eth-net`, `eth-tcp-server`) on AArch64 need the LAN and a host script |
| Luckfox Lyra          | `aarch32-luckfox-lyra-cmake-gcc`             | 21      | RK3506                                                                                 |
| Pico 2, Arm           | `cortexm-pico2-cmake-gcc`                    | 21      | Raspberry Pi Debug Probe                                                               |
| Pico 2, RISC-V        | `riscv-pico2-cmake-gcc`                      | 21      | `-D UOS_RISCV_PICO_OPENOCD=` the Raspberry Pi OpenOCD                                  |
| VisionFive 2 Lite     | `riscv-visionfive2-lite-cmake-gcc`           | 26      | `UOS_VF2_PROBE` daplink or picoprobe; Wi-Fi firmware file (`smp-suite-setup`)          |
| MangoPi MQ-Pro        | `riscv-mangopi-mq-pro-cmake-gcc`             | 18      | `xfel`; Wi-Fi firmware file                                                            |
| Milk-V Duo            | `riscv-milkv-duo-cmake-gcc`                  | 21      | SD with the fip.bin of 8.10; no reset line: a hung board needs the user's power cycle  |
| CH32V307V-EVT         | `riscv-ch32v307-evt-cmake-gcc`               | 9       | `-D UOS_RISCV_WCH_OPENOCD=`                                                            |
| WeAct ESP32-C6-A      | `riscv-esp32c6-weact-cmake-gcc`              | 20      | Espressif OpenOCD (`UOS_ESP_OPENOCD`); flash rule above; Wi-Fi credentials             |

Check the counts with `ctest -N -L hwd`; they change with the tests.

## Tests that need the PC

- Started by CTest: the RISC-V USB tests and the RAM-disk tests
  (`cmake/uos-hwd-host.py`). A USB CDC failure `[Errno 11] Resource
temporarily unavailable` is ModemManager probing the new port: rerun that
  test alone (`TODO.md` item 9).
- Started by the user from a second terminal while the test waits (each listed
  in the board's section of HOWTO 8): tell the user the exact command and wait.

## Report

Per board: configuration, passed of total, the failed cases with the
`RESULT:` line and a short extract, and whether a failure was the board
(reset fixture, probe) or the test. Hardware results go into HOWTO 8 and
`TODO.md` only with the user's approval (`smp-suite-commit`).
