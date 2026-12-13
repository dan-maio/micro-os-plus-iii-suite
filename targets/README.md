# Targets

This folder holds the reusable definitions of the hardware and the
environments that µOS++ runs on, in three levels. Each entry is a Git
submodule.

| Folder | Holds | Content |
| --- | --- | --- |
| `architectures/` | the CPU and ISA support | the Arm Cortex-M and synthetic POSIX ports, which are functional, and the AArch32, AArch64, and RISC-V placeholders, which are not yet implemented |
| `devices/` | the MCU and SoC definitions | the Cortex-M devices emulated by QEMU, and the STM32F411RET6, STM32F767ZIT6, STM32H533RET6, and STM32H745ZIT6 devices, generated with STM32CubeMX, and the Raspberry Pi devices, of which the RP2040 and the Arm cores of the RP2350 are ported |
| `platforms/` | the boards, emulators, and synthetic hosts | not yet populated |

Several devices can share one architecture, and several platforms can share
one device. A build uses exactly one platform, which links its device,
which in turn links its architecture.
