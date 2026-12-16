# The µOS++ IIIe Suite

This repository provides the **µOS++ IIIe Suite**, a set of projects that
together form the **third edition** of µOS++.

The suite contains no library code of its own. Each project is maintained in
its own Git repository, with its own issues and releases, and is included
here as a submodule, so that all the projects can be inspected, searched, and
tested together.

## Getting the sources

The project is open source and is available on GitHub at
[micro-os-plus/micro-os-plus-iii-suite](https://github.com/micro-os-plus/micro-os-plus-iii-suite).

To obtain a local copy, including all the submodules, execute:

```sh
git clone --recurse-submodules \
  https://github.com/micro-os-plus/micro-os-plus-iii-suite.git
```

If the repository was cloned without `--recurse-submodules`, bring in the
submodules with:

```sh
cd micro-os-plus-iii-suite

git submodule update --init --recursive
```

This checks out each submodule at the commit recorded by the suite, on a
detached head. The command is also available as the npm script
`git-submodule-update`, which can be executed in Visual Studio Code with a
single mouse click from the **xpm actions & npm scripts** tree.

To bring all the submodules to the latest commit of their
`xpack-development` branch, preview the changes with
`npm run update-submodules-check`, then run `npm run update-submodules`.
Submodules with uncommitted changes or local commits are left untouched.

## Navigating the sources

The projects are grouped by role in a few top-level folders; the leaf
folders listed below are Git submodules, each pointing to the repository of
a separate project. All submodules track the `xpack-development` branch.

- `rtos/` - the µOS++ IIIe real-time operating system (RTOS), which is
  independent of the architecture
  ([micro-os-plus-iii-rtos-xpack](https://github.com/micro-os-plus/micro-os-plus-iii-rtos-xpack))
- `targets/` - the code specific to the hardware:
  - `architectures/` - the architecture ports; an application uses exactly
    one of them:
    - `cortexm` - Arm Cortex-M, functional
      ([micro-os-plus-iii-architecture-cortexm-xpack](https://github.com/micro-os-plus/micro-os-plus-iii-architecture-cortexm-xpack))
    - `synthetic-posix` - synthetic POSIX port, to run on the development
      host (macOS and GNU/Linux), functional
      ([micro-os-plus-iii-architecture-synthetic-posix-xpack](https://github.com/micro-os-plus/micro-os-plus-iii-architecture-synthetic-posix-xpack))
    - `aarch32` - placeholder, not yet implemented
      ([micro-os-plus-iii-architecture-aarch32-xpack](https://github.com/micro-os-plus/micro-os-plus-iii-architecture-aarch32-xpack))
    - `aarch64` - placeholder, not yet implemented
      ([micro-os-plus-iii-architecture-aarch64-xpack](https://github.com/micro-os-plus/micro-os-plus-iii-architecture-aarch64-xpack))
    - `riscv` - placeholder, not yet implemented
      ([micro-os-plus-iii-architecture-riscv-xpack](https://github.com/micro-os-plus/micro-os-plus-iii-architecture-riscv-xpack))
  - `devices/` - the MCU and SoC definitions:
    - `qemu-cortexm` - the Cortex-M devices emulated by QEMU, with the
      startup code and the linker scripts
      ([micro-os-plus-iii-devices-qemu-cortexm-xpack](https://github.com/micro-os-plus/micro-os-plus-iii-devices-qemu-cortexm-xpack))
    - `stm32f411ret6-cubemx` - the STM32F411RET6 device, with the
      STM32CubeMX code and the SVD file
      ([device-stm32f411ret6-cubemx-xpack](https://github.com/micro-os-plus/device-stm32f411ret6-cubemx-xpack))
    - `stm32f767zit6-cubemx` - the STM32F767ZIT6 device, with the
      STM32CubeMX code and the SVD file
      ([device-stm32f767zit6-cubemx-xpack](https://github.com/micro-os-plus/device-stm32f767zit6-cubemx-xpack))
    - `stm32h533ret6-cubemx` - the STM32H533RET6 device, with the
      STM32CubeMX code and the SVD file
      ([device-stm32h533ret6-cubemx-xpack](https://github.com/micro-os-plus/device-stm32h533ret6-cubemx-xpack))
    - `stm32h745zit6-cubemx` - the dual-core STM32H745ZIT6 device, with
      the STM32CubeMX code and the SVD file
      ([device-stm32h745zit6-cubemx-xpack](https://github.com/micro-os-plus/device-stm32h745zit6-cubemx-xpack))
    - `raspberrypi` - the Raspberry Pi devices; the RP2040 and the
      Arm cores of the RP2350 are ported
      ([micro-os-plus-iii-devices-raspberrypi-xpack](https://github.com/micro-os-plus/micro-os-plus-iii-devices-raspberrypi-xpack))
- `tests/` - the tests of the µOS++ IIIe framework:
  - `sources` - the test sources
    ([micro-os-plus-iii-tests-xpack](https://github.com/micro-os-plus/micro-os-plus-iii-tests-xpack))
- `libraries/` - the separate µOS++ libraries:
  - `micro-test-plus` - the µTest++ testing framework
    ([micro-test-plus-xpack](https://github.com/micro-os-plus/micro-test-plus-xpack))
- `external/` - the third-party projects, packaged as xPacks, used by the
  tests and by the ports:
  - `arm/arm-cmsis-core` -
    [arm-cmsis-core-xpack](https://github.com/xpack-3rd-party/arm-cmsis-core-xpack)
  - `arm/arm-cmsis-rtos-validator` -
    [arm-cmsis-rtos-validator-xpack](https://github.com/xpack-3rd-party/arm-cmsis-rtos-validator-xpack)
  - `chan/chan-fatfs` -
    [chan-fatfs-xpack](https://github.com/xpack-3rd-party/chan-fatfs-xpack)
  - `libucontext/libucontext` -
    [libucontext-xpack](https://github.com/xpack-3rd-party/libucontext-xpack)
  - `raspberrypi/pico-sdk` -
    [raspberrypi-pico-sdk-xpack](https://github.com/xpack-3rd-party/raspberrypi-pico-sdk-xpack)
  - `segger/segger-rtt` -
    [segger-rtt-xpack](https://github.com/xpack-3rd-party/segger-rtt-xpack)
  - `segger/segger-system-view` -
    [segger-system-view-xpack](https://github.com/xpack-3rd-party/segger-system-view-xpack)
- `maintenance/` - the resources used to format and maintain the suite,
  which are not part of the µOS++ runtime

The `targets` folder has three levels. `architectures` holds the CPU and
ISA support. `devices` holds the MCU and SoC definitions, each for one
architecture. `platforms` holds the environments where a device runs (a
board, an emulator, or a synthetic host), each for one device. A build uses
one platform. The `platforms` folder is not yet populated.

## Making the development packages available for other applications

To inform xpm that these packages are available for development, create links
from the xpm global store to each of these submodules:

```sh
cd micro-os-plus-iii-suite

xpm run xpm-link-submodules
```

This is a shortcut for running `xpm link` in each submodule folder:

```sh
xpm link -C rtos
xpm link -C targets/architectures/cortexm
xpm link -C targets/architectures/synthetic-posix
xpm link -C targets/architectures/aarch32
xpm link -C targets/architectures/aarch64
xpm link -C targets/architectures/riscv
xpm link -C targets/devices/qemu-cortexm
xpm link -C targets/devices/stm32f411ret6-cubemx
xpm link -C targets/devices/stm32f767zit6-cubemx
xpm link -C targets/devices/stm32h533ret6-cubemx
xpm link -C targets/devices/stm32h745zit6-cubemx
xpm link -C targets/devices/raspberrypi
xpm link -C tests/sources
xpm link -C libraries/micro-test-plus
xpm link -C external/arm/arm-cmsis-core
xpm link -C external/arm/arm-cmsis-rtos-validator
xpm link -C external/chan/chan-fatfs
xpm link -C external/libucontext/libucontext
xpm link -C external/raspberrypi/pico-sdk
xpm link -C external/segger/segger-rtt
xpm link -C external/segger/segger-system-view
```

## Running the tests

There is no build at the top level of the suite. The tests of the whole are
the tests of the RTOS, in `rtos/tests`, which link a port and are driven with
[xpm](https://xpack.github.io/xpm-cli/) (Node.js 20 or later).

All commands that follow must be executed in the cloned project folder:

```sh
cd micro-os-plus-iii-suite
```

The first step is to install the top RTOS test dependencies:

```sh
npm --prefix rtos/tests install
```

To run the default tests, on the native platform, with the system compiler:

```sh
xpm run install -C rtos/tests
xpm run test -C rtos/tests
```

To run a minimal selection of tests, on the native platform and on the QEMU
Cortex-M0, M7F, and M33 platforms:

```sh
xpm run install-selected -C rtos/tests
xpm run test-selected -C rtos/tests
```

The tests with the latest toolchains, on all platforms:

```sh
xpm run install-latest -C rtos/tests
xpm run test-latest -C rtos/tests
```

By default, `xpm` installs the ports from the central xPacks store. To test
the RTOS with the ports from this working tree, register the submodules as
linkable packages (once):

```sh
xpm link -C targets/architectures/synthetic-posix
xpm link -C targets/architectures/cortexm
```

Then link them into the configurations of the tests that will be run,
with the action that matches the install action used above:

```sh
xpm run link-dependencies -C rtos/tests
xpm run link-dependencies-selected -C rtos/tests
xpm run link-dependencies-latest -C rtos/tests
```

## Using the µOS++ III in projects

The suite is useful to get all the projects in a single place, for inspection
or for global searches. It is not distributed as a package, and applications
do not depend on it.

For actual use in a project, install only the required packages with `xpm`,
which brings in only the sources and the CMake and Meson build
configurations: the RTOS package and **exactly one** architecture package.
The architecture packages are alternatives, not components to combine in one
project.

For example, for a Cortex-M application:

```sh
mkdir my-project && cd my-project
xpm init
xpm install --verbose --save \
  github:micro-os-plus/micro-os-plus-iii-rtos-xpack \
  github:micro-os-plus/micro-os-plus-iii-architecture-cortexm-xpack
```

The packages are installed below the `xpacks` folder:

```console
$ tree -L 3
.
├── package.json
└── xpacks
    └── @micro-os-plus
        ├── micro-os-plus-iii-rtos -> <xpm cache>/@micro-os-plus/micro-os-plus-iii-rtos/<version>
        └── micro-os-plus-iii-architecture-cortexm -> <xpm cache>/@micro-os-plus/micro-os-plus-iii-architecture-cortexm/<version>
```

By default, `xpm` links packages from its local cache into the `xpacks`
folder. To install copies in the project instead, use the `--copy` option.

For a native application, use `micro-os-plus-iii-architecture-synthetic-posix` instead of
`micro-os-plus-iii-architecture-cortexm`. The `aarch32`, `aarch64`, and `riscv` packages
are placeholders and should not be installed yet.

(To be continued)
