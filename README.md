# The µOS++ IIIe Suite

This repository provides the **µOS++ IIIe Suite**, a set of projects that
together form the **third edition** of µOS++.

The suite contains no library code of its own. Each project is maintained in its
own Git repository, with its own issues and releases, and is included here as a
submodule, so that all the projects can be inspected, searched, and tested
together.

## Getting the sources

The project is **open source** and is available on GitHub at
[micro-os-plus/micro-os-plus-iii-suite](https://github.com/micro-os-plus/micro-os-plus-iii-suite).

There are two ways to use a local copy: a minimal one, to only run the tests,
and a complete one, with the writable sources of all the projects.

### Prerequisites

The prerequisites to install the dependencies of the tests are:

- git
- curl
- node >= 22.12
- npm
- xpm >= 0.23.2
- a system C++ compiler, for the native tests (the Xcode Command Line Tools on
  macOS, or GCC on GNU/Linux)

For those new to Node.js, it is recommended to read the instructions on the
[xPack Prerequisites](https://xpack.github.io/docs/getting-started/prerequisites/)
page.

### Minimal clone

To only run the tests, the submodules are not needed:

```sh
rm -rf micro-os-plus-iii-suite
git clone https://github.com/micro-os-plus/micro-os-plus-iii-suite.git

cd micro-os-plus-iii-suite
```

This clones the stable version. To use the latest development version, use:

```sh
rm -rf micro-os-plus-iii-suite
git clone --branch development \
  https://github.com/micro-os-plus/micro-os-plus-iii-suite.git

cd micro-os-plus-iii-suite
```

#### Install the dependencies

The dependencies are defined in the project configurations and can be installed
with `npm` and `xpm`:

```sh
npm install
xpm install

npm --prefix tests install
xpm run install -C tests
```

#### Run the native tests

The project has extensive tests that can run on multiple platforms, including
the native development platform (macOS and GNU/Linux).

To run the default tests, on the synthetic POSIX platform, with the system
compiler, use:

```sh
xpm run install-test -C tests
xpm run test -C tests
```

#### Folder hierarchy

The individual projects (the RTOS, the ports, the devices, the test sources, and
the third-party packages) are downloaded by `xpm` into the global xPacks store,
and are linked below `tests/xpacks`, one folder for each package:

```console
tests/xpacks
├── @micro-os-plus
│   ├── device-stm32f411ret6-cubemx
│   ├── device-stm32f767zit6-cubemx
│   ├── device-stm32h533ret6-cubemx
│   ├── device-stm32h745zit6-cubemx
│   ├── micro-os-plus-iii-architecture-cortexm
│   ├── micro-os-plus-iii-architecture-synthetic-posix
│   ├── micro-os-plus-iii-devices-qemu-cortexm
│   ├── micro-os-plus-iii-devices-raspberrypi
│   ├── micro-os-plus-iii-rtos
│   └── micro-os-plus-iii-tests-sources
├── @xpack-3rd-party
│   ├── arm-cmsis-core
│   ├── arm-cmsis-rtos-validator
│   ├── chan-fatfs
│   ├── libucontext
│   └── raspberrypi-pico-sdk
├── @xpack-dev-tools
│   └── ... (CMake, Ninja, QEMU, OpenOCD)
└── @xpack-segger
    ├── rtt
    └── system-view
```

These folders are links to the packages in the global store, which are
**read-only**: they are good for reading and building, but not for making
changes.

The packages installed by `xpm` are the production versions, published for
applications: they contain only the files needed to build with them, that is the
sources and the headers. The tests, the maintenance files, and the documentation
of the projects are not included; they are available only in the full
repositories, which are the Git submodules described below.

### Writable sources

To change the projects of the suite, get them as **Git submodules**.

In the folder cloned above, execute:

```sh
git submodule update --init --recursive
```

Alternatively, clone everything in one step:

```sh
git clone --recurse-submodules \
  https://github.com/micro-os-plus/micro-os-plus-iii-suite.git

cd micro-os-plus-iii-suite
```

Either way, each submodule is checked out at the commit recorded by the suite,
on a detached head.

#### Install the dependencies

As before, install the npm and xpm dependencies, at the top level and in the
tests folder:

```sh
npm install
xpm install

npm --prefix tests install
xpm run install -C tests
```

#### Linking the writable sources

To use the writable sources instead of the read-only packages, first register
the submodules in the global xPacks store (once):

```sh
xpm run xpm-link-submodules
```

This is a shortcut for running `xpm link` in the folders of the submodules that
define the `xpm-link` action (the placeholder architectures and the helpers,
which are not xPacks, are skipped):

```sh
xpm link -C rtos
xpm link -C targets/architectures/cortexm
xpm link -C targets/architectures/synthetic-posix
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

#### Run the tests with the writable sources

Link the submodules into the tests, then install the test configurations and run
the tests:

```sh
xpm run link-dependencies -C tests

xpm run install-test -C tests
xpm run test -C tests
```

The library folders below `tests/xpacks` now point to the submodules, and the
tests are built from the writable sources.

## Navigating the sources

The projects are grouped by role in a few top-level folders; the leaf folders
listed below are Git submodules, each pointing to the repository of a separate
project. All submodules track the `xpack-development` branch, except those in
`helpers/`, which track `master`.

- `rtos/` - the µOS++ IIIe real-time operating system (RTOS), which is
  independent of the architecture
  ([micro-os-plus-iii-rtos-xpack](https://github.com/micro-os-plus/micro-os-plus-iii-rtos-xpack))
- `targets/` - the code specific to the hardware:
  - `architectures/` - the architecture ports; an application uses exactly one
    of them:
    - `cortexm` - Arm Cortex-M, functional
      ([micro-os-plus-iii-architecture-cortexm-xpack](https://github.com/micro-os-plus/micro-os-plus-iii-architecture-cortexm-xpack))
    - `synthetic-posix` - synthetic POSIX port, to run on the development host
      (macOS and GNU/Linux), functional
      ([micro-os-plus-iii-architecture-synthetic-posix-xpack](https://github.com/micro-os-plus/micro-os-plus-iii-architecture-synthetic-posix-xpack))
    - `aarch32` - placeholder, not yet implemented
      ([micro-os-plus-iii-architecture-aarch32-xpack](https://github.com/micro-os-plus/micro-os-plus-iii-architecture-aarch32-xpack))
    - `aarch64` - placeholder, not yet implemented
      ([micro-os-plus-iii-architecture-aarch64-xpack](https://github.com/micro-os-plus/micro-os-plus-iii-architecture-aarch64-xpack))
    - `riscv` - placeholder, not yet implemented
      ([micro-os-plus-iii-architecture-riscv-xpack](https://github.com/micro-os-plus/micro-os-plus-iii-architecture-riscv-xpack))
  - `devices/` - the MCU and SoC definitions:
    - `qemu-cortexm` - the Cortex-M devices emulated by QEMU, with the startup
      code and the linker scripts
      ([micro-os-plus-iii-devices-qemu-cortexm-xpack](https://github.com/micro-os-plus/micro-os-plus-iii-devices-qemu-cortexm-xpack))
    - `stm32f411ret6-cubemx` - the STM32F411RET6 device, with the STM32CubeMX
      code and the SVD file
      ([device-stm32f411ret6-cubemx-xpack](https://github.com/micro-os-plus/device-stm32f411ret6-cubemx-xpack))
    - `stm32f767zit6-cubemx` - the STM32F767ZIT6 device, with the STM32CubeMX
      code and the SVD file
      ([device-stm32f767zit6-cubemx-xpack](https://github.com/micro-os-plus/device-stm32f767zit6-cubemx-xpack))
    - `stm32h533ret6-cubemx` - the STM32H533RET6 device, with the STM32CubeMX
      code and the SVD file
      ([device-stm32h533ret6-cubemx-xpack](https://github.com/micro-os-plus/device-stm32h533ret6-cubemx-xpack))
    - `stm32h745zit6-cubemx` - the dual-core STM32H745ZIT6 device, with the
      STM32CubeMX code and the SVD file
      ([device-stm32h745zit6-cubemx-xpack](https://github.com/micro-os-plus/device-stm32h745zit6-cubemx-xpack))
    - `raspberrypi` - the Raspberry Pi devices; the RP2040 and the Arm cores of
      the RP2350 are ported
      ([micro-os-plus-iii-devices-raspberrypi-xpack](https://github.com/micro-os-plus/micro-os-plus-iii-devices-raspberrypi-xpack))
- `tests/` - the tests of the µOS++ IIIe Suite, a test project with its
  platforms, part of the suite:
  - `sources` - the test sources, a submodule
    ([micro-os-plus-iii-tests-sources-xpack](https://github.com/micro-os-plus/micro-os-plus-iii-tests-sources-xpack))
- `libraries/` - the separate µOS++ libraries:
  - `micro-test-plus` - the µTest++ testing framework
    ([micro-test-plus-xpack](https://github.com/micro-os-plus/micro-test-plus-xpack))
- `external/` - the third-party projects, packaged as xPacks, used by the tests
  and by the ports:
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
- `helpers/` - the helpers used to maintain the projects:
  - `top` - the common files of the projects
    ([npm-packages-helper](https://github.com/xpack/npm-packages-helper))
  - `tests` - the generator of the test projects
    ([build-helper-xpack](https://github.com/micro-os-plus/build-helper-xpack))
  - `website` - the website templates
    ([docusaurus-template-liquid](https://github.com/xpack/docusaurus-template-liquid))
- `maintenance/` - the resources used to format and maintain the suite, which
  are not part of the µOS++ runtime

The `targets` folder has three levels:

- `architectures` - the CPU and ISA support
- `devices` - the MCU and SoC definitions, each for one architecture
- `platforms` - the environments where a device runs (a board, an emulator, or a
  synthetic host), each for one device; the folder is not yet populated

A build uses one platform.

## Running the tests

There is no build at the top level of the suite. The tests of the whole are in
`tests/`; they link a port and are driven with `xpm`. The tests in `rtos/tests`,
and those to be added to other projects, are intended to be used by CI.

The default tests are described in
[Run the native tests](#run-the-native-tests). To run a minimal selection of
tests, on the synthetic POSIX platform and on selected QEMU Cortex-M platforms:

```sh
xpm run install-selected -C tests
xpm run test-selected -C tests
```

To run the tests with the latest toolchains:

```sh
xpm run install-latest -C tests
xpm run test-latest -C tests
```

To run the tests with all toolchain versions:

```sh
xpm run install-all -C tests
xpm run test-all -C tests
```

To build the binaries for the physical boards:

```sh
xpm run install-boards -C tests
xpm run build-boards -C tests
```

To test the writable sources, link them as described in
[Linking the writable sources](#linking-the-writable-sources).

## Updating the submodules

The suite records a commit of each submodule, and the submodules evolve
separately, so newer commits are usually available on their branches.

To check which submodules can be updated:

```sh
npm run update-submodules-check
```

To update all of them, run:

```sh
npm run update-submodules
```

Submodules with uncommitted changes or local commits are left untouched. The
script does not commit the suite; review the new pointers and commit them
separately.

## Using µOS++ IIIe in applications

The suite is useful to get all the projects in a single place, for inspection or
for global searches. It is not distributed as a package, and applications do not
depend on it.

For actual use in a project, install only the required packages with `xpm`,
which brings in only the sources and the CMake and Meson build configurations:
the RTOS package and **exactly one** architecture package. The architecture
packages are alternatives, not components to combine in one project.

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
        ├── micro-os-plus-iii-architecture-cortexm -> <xPacks store>/@micro-os-plus/micro-os-plus-iii-architecture-cortexm/<version>
        └── micro-os-plus-iii-rtos -> <xPacks store>/@micro-os-plus/micro-os-plus-iii-rtos/<version>
```

By default, `xpm` links the packages from the global xPacks store into the
`xpacks` folder. To install copies in the project instead, use the `--copy`
option.

For a native application, use `micro-os-plus-iii-architecture-synthetic-posix`
instead of `micro-os-plus-iii-architecture-cortexm`. The `aarch32`, `aarch64`,
and `riscv` packages are placeholders and should not be installed yet.

## License

Unless otherwise stated, the content is released under the terms of the
[MIT License](https://opensource.org/licenses/mit), with all rights reserved to
[Liviu Ionescu](https://github.com/ilg-ul).
