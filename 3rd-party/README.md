# Third-party packages

This folder holds the xPacks of third-party projects used by the µOS++ IIIe
RTOS, its ports, and its tests. Each is a Git submodule, grouped by vendor
or author, with its own repository and its own maintenance; none is part
of µOS++.

| Folder | Repository | Content |
| --- | --- | --- |
| `arm/arm-cmsis-core` | [arm-cmsis-core-xpack](https://github.com/xpack-3rd-party/arm-cmsis-core-xpack) | the Arm CMSIS core headers |
| `arm/arm-cmsis-rtos-validator` | [arm-cmsis-rtos-validator-xpack](https://github.com/xpack-3rd-party/arm-cmsis-rtos-validator-xpack) | the Arm CMSIS RTOS validator, used by the tests |
| `chan/chan-fatfs` | [chan-fatfs-xpack](https://github.com/xpack-3rd-party/chan-fatfs-xpack) | the FatFs file system, used by the tests |
| `libucontext/libucontext` | [libucontext-xpack](https://github.com/xpack-3rd-party/libucontext-xpack) | the user context switching library, used by the POSIX port |
| `raspberrypi/pico-sdk` | [raspberrypi-pico-sdk-xpack](https://github.com/xpack-3rd-party/raspberrypi-pico-sdk-xpack) | the Raspberry Pi Pico SDK; its header files are used by `targets/devices/raspberrypi`, and its libraries by the `raspberry-pi-pico-sdk` and `raspberry-pi-pico-2-arm-sdk` platforms of `rtos/tests` |
| `segger/segger-rtt` | [segger-rtt-xpack](https://github.com/xpack-3rd-party/segger-rtt-xpack) | the SEGGER RTT library, used by the tests |
| `segger/segger-system-view` | [segger-system-view-xpack](https://github.com/xpack-3rd-party/segger-system-view-xpack) | the SEGGER SystemView library, used by the tests |
