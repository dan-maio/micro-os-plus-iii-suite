# Configuration, build, and test of the µOS++ IIIe Suite

This document explains, in plain English, the complete chain that turns the
submodules of the **µOS++ IIIe Suite** into built executables and executed
tests: Git, npm, `xpm`, xCDL, CMake, Ninja, CTest, and QEMU.

It is a user and maintainer manual, not a specification. Every step is shown
with the commands to run, the files involved, and the output to expect.

**Verified on:** 2026-11-29, GNU/Linux x86_64, Node.js 24.22.2, npm 11.19.1,
`xpm` 0.23.3, CMake 3.26.5 (from an xPack), Ninja 1.11.1 (from an xPack), system
GCC 16.2.1. The native run of this session passed (4 tests, debug and release),
and so did the Cortex-M0 QEMU build with its unit test under QEMU; see Appendix
A.

---

## Contents

1. [The system in one page](#1-the-system-in-one-page)
2. [Vocabulary](#2-vocabulary)
3. [Prerequisites](#3-prerequisites)
4. [Step 1 — Getting the sources](#4-step-1--getting-the-sources)
5. [Step 2 — Installing the JavaScript tooling](#5-step-2--installing-the-javascript-tooling)
6. [Step 3 — Installing the xPacks](#6-step-3--installing-the-xpacks)
7. [Step 4 — Links between the working tree and the test builds](#7-step-4--links-between-the-working-tree-and-the-test-builds)
8. [Step 5 — Build configurations](#8-step-5--build-configurations)
9. [Step 6 — From the xCDL manifests to the CMake files](#9-step-6--from-the-xcdl-manifests-to-the-cmake-files)
10. [Step 7 — How the CMake tree is wired](#10-step-7--how-the-cmake-tree-is-wired)
11. [Step 8 — Building](#11-step-8--building)
12. [Step 9 — Running the tests](#12-step-9--running-the-tests)
13. [Step 10 — Continuous integration](#13-step-10--continuous-integration)
14. [Cheat sheet](#14-cheat-sheet)
15. [Troubleshooting](#15-troubleshooting)
16. [Known inconsistencies](#16-known-inconsistencies)
17. [Appendix A — Captured sessions](#17-appendix-a--captured-sessions)
18. [Appendix B — Helper scripts](#18-appendix-b--helper-scripts)
19. [Appendix C — `package.json` reference](#19-appendix-c--packagejson-reference)
20. [Appendix D — `xcdl-*.jsonc` reference](#20-appendix-d--xcdl-jsonc-reference)
21. [Appendix E — `CMakeLists.txt` reference](#21-appendix-e--cmakeliststxt-reference)
22. [Where to read further](#22-where-to-read-further)
23. [Review: is this document, and the project it describes, correct?](#23-review-is-this-document-and-the-project-it-describes-correct)
24. [Plan: configure, build, and test `~/Work_SMP` the way the suite does](#24-plan-configure-build-and-test-work_smp-the-way-the-suite-does)
25. [Results and lessons learned](#25-results-and-lessons-learned)

---

## 1. The system in one page

The suite is a **superproject**: it holds no library code of its own. It
gathers, as Git submodules, the repositories that together form the third
edition of µOS++, so that they can be inspected, searched, and tested together.

There is **no build at the top level**. The only build in the whole tree is the
build of the tests of the RTOS, in `rtos/tests`, and that build pulls in one
architecture port.

Six layers cooperate, and each layer has exactly one job:

| Layer              | Tool                   | Job                                                                                                                  | Where it is configured                                                    |
| ------------------ | ---------------------- | -------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------- |
| Sources            | Git                    | fetch the submodules at the recorded commits                                                                         | `.gitmodules`, `.git`                                                     |
| JavaScript tooling | npm                    | install the helper scripts that generate files                                                                       | `package.json` (`devDependencies`)                                        |
| Packages and tools | `xpm`                  | download the C/C++ toolchains, CMake, Ninja, QEMU, OpenOCD, and the xPacks; run named actions                        | `package.json` (`xpack` section)                                          |
| Metadata           | xCDL                   | declare the source files and include folders of a package, and generate `CMakeLists.txt` and `meson.build` from them | `xcdl-package.jsonc`, `xcdl-test.jsonc`                                   |
| Build              | CMake + Ninja          | compile and link the test executables                                                                                | `rtos/tests/CMakeLists.txt`, `rtos/tests/cmake/`, `rtos/tests/platforms/` |
| Test               | CTest + QEMU + OpenOCD | execute the test executables, natively or on emulated and physical boards                                            | `add_test()` / `add_qemu_test()` in the platform `artefacts.cmake` files  |

In one sentence:

> Git brings the sources; npm brings the generator scripts; `xpm install` brings
> the tools and the packages; xCDL generates the CMake files; CMake and Ninja
> build; CTest, QEMU, and OpenOCD run the tests; `xpm run` orchestrates all of
> them through named actions.

### 1.1 Who calls whom

```text
                     developer
                         │
                         │  npm install        JavaScript helpers
                         │  xpm install        tools and xPacks
                         │  xpm run <action>   orchestration
                         ▼
        ┌────────────────────────────────────────────┐
        │ package.json                               │
        │   xpack.actions                            │
        │   xpack.buildConfigurations                │
        │   xpack.properties                         │
        └────────────────────┬───────────────────────┘
                             │ expanded into shell commands
              ┌──────────────┴───────────────┐
              ▼                              ▼
      xcdl-export.mjs                cmake -S . -B build/<cfg>
              │                              │
              ▼                              ▼
   xcdl-*.jsonc ──▶ CMakeLists.txt        Ninja ──▶ test executables
                                                        │
                                                        ▼
                                                ctest ──▶ QEMU / board
```

### 1.2 The folder map

```text
micro-os-plus-iii-suite/          ← the superproject (this repository)
├── BUILD-AND-TEST.md             ← this document
├── README.md
├── package.json                  ← suite level: npm scripts, and the
│                                   `xpm-link-submodules` action
├── .gitmodules                   ← the 12 submodules
├── maintenance/                  ← suite maintenance scripts and configs
│   ├── config/
│   └── scripts/                  ← update-submodules.mjs, xcdl-export.mjs, …
├── rtos/                         ← submodule: micro-os-plus-iii
│   ├── include/  src/            ← the portable RTOS sources
│   ├── xcdl-package.jsonc        ← metadata: which files belong to the package
│   ├── CMakeLists.txt            ← GENERATED from xcdl-package.jsonc
│   ├── meson.build               ← GENERATED from xcdl-package.jsonc
│   ├── maintenance/scripts/      ← xcdl-export.mjs, clang-format.mjs, …
│   └── tests/                    ← THE build: see below
├── targets/architectures/
│   ├── cortexm/                  ← submodule: the Arm Cortex-M port
│   ├── synthetic-posix/          ← submodule: the native POSIX port
│   └── aarch32/ aarch64/ riscv/  ← placeholder submodules
└── 3rd-party/                    ← submodules: third-party xPacks
    ├── arm/arm-cmsis-core/
    ├── arm/arm-cmsis-rtos-validator/
    ├── chan/chan-fatfs/
    ├── libucontext/libucontext/
    ├── segger/segger-rtt/
    └── segger/segger-system-view/
```

The test project itself:

```text
rtos/tests/
├── package.json                  ← the heart: actions, configurations, properties
├── CMakeLists.txt                ← the CMake entry point (generated by the build-helper)
├── cmake/                        ← generic CMake machinery
│   ├── micro-os-plus-build-helper.cmake    ← xpack_* helper functions
│   ├── common-functions.cmake              ← add_native_test_executable(), add_qemu_test(), …
│   ├── common-options-library.cmake        ← micro-os-plus::common-options
│   ├── project-definitions.cmake           ← which tests are enabled
│   ├── project-functions.cmake             ← target_link_*_test_libraries()
│   ├── tests-main.cmake                    ← the include order of everything else
│   └── toolchains/                         ← gcc.cmake, clang.cmake, arm-none-eabi-gcc.cmake, …
├── platforms/                    ← one folder per platform
│   ├── synthetic-posix/
│   ├── qemu-cortex-m0/ m3/ m4f/ m7f/ m33/
│   ├── nucleo-f411re/ f767zi/ h745zi/
│   └── raspberrypi-pico/
├── sources/                      ← one folder per test application
│   ├── rtos-apis/  unit/  mutex-stress/  cmsis-os-validator/
│   ├── blinky/  instrumentation/           ← not built by default
│   └── each has xcdl-test.jsonc, CMakeLists.txt, meson.build, src/, include/
├── device-qemu-cortexm/          ← the emulated device: vectors, linker scripts
└── scripts/                      ← clear-build-folder.mjs, get-libraries-paths.mjs, xcdl-export.mjs
```

### 1.3 The components and their names

The same component has three names, which is a frequent source of confusion:

| Folder in the suite                      | npm package                                   | CMake target                      |
| ---------------------------------------- | --------------------------------------------- | --------------------------------- |
| `rtos`                                   | `@micro-os-plus/micro-os-plus-iii`            | `micro-os-plus::iii`              |
| `targets/architectures/cortexm`          | `@micro-os-plus/micro-os-plus-iii-cortexm`    | `micro-os-plus::iii-cortexm`      |
| `targets/architectures/synthetic-posix`  | `@micro-os-plus/micro-os-plus-iii-posix-arch` | `micro-os-plus::iii-posix-arch`   |
| `3rd-party/arm/arm-cmsis-core`           | `@xpack-3rd-party/arm-cmsis-core`             | `xpack-3rd-party::arm-cmsis-core` |
| `3rd-party/arm/arm-cmsis-rtos-validator` | `@xpack-3rd-party/arm-cmsis-rtos-validator`   | `xpacks::arm-cmsis-os-validator`  |
| `3rd-party/chan/chan-fatfs`              | `@xpack-3rd-party/chan-fatfs`                 | `xpacks::chan-fatfs`              |
| `3rd-party/libucontext/libucontext`      | `@xpack-3rd-party/libucontext`                | `xpack-3rd-party::libucontext`    |
| `3rd-party/segger/segger-rtt`            | `@xpack-segger/rtt`                           | `segger::rtt`                     |
| `3rd-party/segger/segger-system-view`    | `@xpack-segger/system-view`                   | `segger::system-view`             |

Three names are not the same string, and the CMake target of the CMSIS validator
(`xpacks::arm-cmsis-os-validator`) does not even resemble the package name
(`arm-cmsis-rtos-validator`). Read the table, do not guess.

---

## 2. Vocabulary

| Term                    | Meaning in this project                                                                                                                                                                                        |
| ----------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **xPack**               | A source package that follows the xPack conventions: a `package.json` with an `xpack` section, an optional `xcdl-package.jsonc`, and build files. µOS++ itself is distributed as xPacks.                       |
| **`xpm`**               | The _xPack project manager_: a Node.js command line tool that installs packages and tools, records links, and runs named actions. It is the only entry point a user needs.                                     |
| **xPacks store**        | The per-user cache where `xpm` keeps installed packages, for example `~/.local/xPacks` on GNU/Linux. Projects do not contain copies, they contain links into the store.                                        |
| **Action**              | A named command (or list of commands) declared in the `xpack.actions` section of a `package.json`, executed with `xpm run <action>`. Actions can contain Liquid templates that are expanded at run time.       |
| **Build configuration** | A named combination of platform, builder, toolchain, toolchain version, and build type, for example `qemu-cortex-m7f-cmake-gcc15-debug`. Each configuration has its own build folder and its own dependencies. |
| **Property**            | A string defined in `xpack.properties` and referenced as `{{ properties.name }}` inside actions and configurations.                                                                                            |
| **Matrix**              | A construct that multiplies a configuration or an action over lists of values, generating one variant per combination.                                                                                         |
| **xCDL**                | The JSONC metadata format of the xPack ecosystem (the name echoes the eCos _Component Definition Language_), used here to declare the files, include folders, definitions, and dependencies of a package.      |
| **Generated file**      | A file produced by a script from a template, marked with a `DO NOT EDIT!` header. `CMakeLists.txt` and `meson.build` at the root of `rtos` are generated from `xcdl-package.jsonc`.                            |
| **Platform**            | A folder under `rtos/tests/platforms/` that describes how to build and run the tests for one target: the `synthetic-posix` host, a QEMU machine, or a physical board.                                          |
| **Test application**    | A folder under `rtos/tests/sources/` that contains one test program (`rtos-apis`, `unit`, `mutex-stress`, `cmsis-os-validator`).                                                                               |
| **Interface library**   | A CMake target with no compiled objects of its own; it carries include folders, definitions, options, and source files, and passes them to whatever links against it. Almost every µOS++ target is one.        |
| **Link (xpm)**          | A registration that makes a package name resolve to a **writable working tree** instead of an installed release, so that the tests use the code that is being edited.                                          |

---

## 3. Prerequisites

### 3.1 What must already be on the machine

Only two things: **Node.js** and **`xpm`**. Everything else (CMake, Ninja, the
cross compilers, QEMU, OpenOCD) is installed by `xpm` as an xPack, in a version
recorded in `package.json`, so that all machines build with the same tools.

Check the versions:

```sh
node --version       # must be >= 22.12  (package.json "engines")
npm --version
xpm --version        # must be >= 0.23.2 ("minimumXpmRequired")
```

Expected output on the verified machine:

```console
$ node --version
v24.22.2
$ xpm --version
0.23.3
```

The minimum versions are declared twice, and both matter:

| Declaration                | File                      | Value       |
| -------------------------- | ------------------------- | ----------- |
| `engines.node`             | `package.json` (suite)    | `">=22.12"` |
| `xpack.minimumXpmRequired` | `package.json` (suite)    | `"0.23.2"`  |
| `xpack.minimumXpmRequired` | `rtos/tests/package.json` | `"0.23.2"`  |

### 3.2 Installing `xpm`

```sh
npm install --global xpm@0.23.2
```

Use a Node.js version manager (nvm, fnm, or similar) rather than the system
Node.js: `xpm` is installed per Node.js version.

### 3.3 What `xpm` will bring later

| Tool                | Version    | Declared in                                        | Installed for                  |
| ------------------- | ---------- | -------------------------------------------------- | ------------------------------ |
| `cmake`             | 3.26.5-1.1 | `rtos/tests/package.json`, `xpack.devDependencies` | every configuration            |
| `ninja`             | 1.11.1-3.1 | same                                               | every configuration            |
| `arm-none-eabi-gcc` | 11…15      | configuration `devDependencies`                    | `qemu-cortex-*`, boards        |
| `gcc` (native)      | 11…15      | configuration `devDependencies`                    | `synthetic-posix-cmake-gcc*`   |
| `clang` (native)    | 17…21      | configuration `devDependencies`                    | `synthetic-posix-cmake-clang*` |
| `qemu-arm`          | 9.2.4-1.1  | configuration `devDependencies`                    | `qemu-cortex-*`                |
| `openocd`           | 0.12.0-7.1 | configuration `devDependencies`                    | `nucleo-*`, `raspberrypi-pico` |

The `synthetic-posix-cmake-sys-*` configurations are the exception: they use the
**system** compiler (`/usr/bin/cc`, `/usr/bin/c++`) and install no toolchain at
all, which makes them the fastest way to get a first result.

### 3.4 Optional: the formatters

Only needed when files are regenerated or edited, never for building:

| Tool                                   | Installed by                               | Used by                |
| -------------------------------------- | ------------------------------------------ | ---------------------- |
| `cmake-format` (`cmakelang`, `pyyaml`) | `pip3 install --user cmakelang pyyaml`     | `xpm run cmake-format` |
| `clang-format`                         | the `@xpack-dev-tools/clang` devDependency | `xpm run clang-format` |
| `prettier`                             | `npm install` in the suite root            | `npm run format-md`    |
| `jsonc-format`                         | the maintenance scripts                    | `xpm run jsonc-format` |

`cmake-format` is the one that bites: the committed `CMakeLists.txt` files are
formatted, the raw `xcdl-export` output is not, so the two actions must always
be run as a pair (Section 9.3).

---

## 4. Step 1 — Getting the sources

### 4.1 Clone with the submodules

```sh
git clone --recurse-submodules \
  https://github.com/micro-os-plus/micro-os-plus-iii-suite.git
cd micro-os-plus-iii-suite
```

If the repository was cloned without `--recurse-submodules`, the submodule
folders exist but are empty. Fill them in with:

```sh
# Same as `npm run git-submodule-update`
git submodule update --init --recursive
```

### 4.2 Understand what you got

```sh
git submodule status
```

```console
$ git submodule status
 6a223ca24139026d1b8cebb5a75a11612cdf17f0 3rd-party/arm/arm-cmsis-core (v5.4.0-7)
 d4ab7bd28140dbe4236c85c44dc31b8dcf0f6dd3 3rd-party/arm/arm-cmsis-rtos-validator (v1.0.0-5)
 0a46a4a5de465fd82cddf1d0a5bf6a4adb2e7ed7 3rd-party/chan/chan-fatfs (v0.13.1-6)
 a3c603c9aafc7f00c660365c232a35924883b850 3rd-party/libucontext/libucontext (v1.2.0-7)
 39cc5c8956a3192d02618ee3d887299c9122a251 3rd-party/segger/segger-rtt (v8.56.1-2-5-g39cc5c8)
 f35a1fc936672a249995bccc1a54a1a652dde5ea 3rd-party/segger/segger-system-view (v3.60.5-2-5-gf35a1fc)
 efefcc375453d278f921405d7ace8efd47213cc3 rtos (v7.1.0-160-gefefcc37)
 307c62fd0f607bf672dd38e40bbb859f0b709e3d targets/architectures/aarch32 (heads/xpack)
 fe904c0072b48e33064b4323ed1f80198fd6a41b targets/architectures/aarch64 (remotes/origin/xpack-development)
 e8cf8bb15874e77892a97630b74864751bb09303 targets/architectures/cortexm (v1.2.0)
 e84b2b76e6dd76e69517067adfaec7892ffb91dc targets/architectures/riscv (heads/xpack)
 e75b638697441d1a6d6943d0a2aa50783c5f0f6d targets/architectures/synthetic-posix (v1.1.0)
```

Read the leading character of each line:

| Mark  | Meaning                                                     |
| ----- | ----------------------------------------------------------- |
| space | checked out at the commit recorded by the suite             |
| `+`   | checked out at a **different** commit than the recorded one |
| `-`   | not initialised (the folder is empty)                       |
| `U`   | merge conflicts in the submodule                            |

A `git submodule update --init --recursive` leaves the submodules on a
**detached head**: they are not on a branch. This is normal, but it means that
`git -C rtos branch --show-current` prints nothing, and that a commit made in
that state must be attached to a branch deliberately.

### 4.3 Moving the submodules to the latest development commits

The suite records commits. To bring every submodule to the latest commit of its
branch (the `xpack-development` branch, from `.gitmodules`), the suite has a
script. Preview first, then apply:

```sh
npm run update-submodules-check    # dry run: fetch and report only
npm run update-submodules          # switch and fast-forward
```

```console
$ npm run update-submodules-check

> @micro-os-plus/iii-suite@7.2.0-pre update-submodules-check
> node maintenance/scripts/update-submodules.mjs --dry-run

...
```

The script (`maintenance/scripts/update-submodules.mjs`) accepts options:

```sh
node maintenance/scripts/update-submodules.mjs \
  [--branch <name>] [--jobs <n>] [--dry-run] [--help] [path...]
```

| Option                  | Effect                                                                                                                 |
| ----------------------- | ---------------------------------------------------------------------------------------------------------------------- |
| `-b`, `--branch <name>` | Branch to follow for all submodules (default `xpack`); a `branch = …` line in `.gitmodules` overrides it per submodule |
| `-j`, `--jobs <n>`      | Number of parallel `git fetch` operations (default 8)                                                                  |
| `-n`, `--dry-run`       | Fetch and report, change nothing                                                                                       |
| `path...`               | Restrict to the submodules whose path starts with the argument, for example `targets`                                  |

The script **never commits the suite** and **never touches** a submodule that
has uncommitted changes or local commits that are not on the remote: it reports
them and moves on. That behaviour is deliberate, and it is the reason the script
is safe to run at any time.

After the update, the suite shows modified submodule pointers:

```sh
git status
git add rtos targets/architectures/synthetic-posix
git commit -m "update submodules"
```

Rules that come from the project, and that matter for the build:

- a change is committed **inside the submodule**, then the pointer is committed
  **in the suite**, as a separate commit;
- the suite is never released; each component is released from its own
  repository;
- the submodules follow `xpack-development`; the stable versions are on their
  `xpack` branch and are what `xpm install` downloads by default.

### 4.4 Verify the checkout with a script

Save this as `verify-submodules.sh` in the suite root and run it after every
clone or update. It prints, for each submodule, the recorded commit, the
checked-out commit, the branch, and whether the tree is dirty.

```bash
#!/usr/bin/env bash
# Verify the state of every submodule of the µOS++ IIIe Suite.
set -u
suite_path="$(cd "$(dirname "$0")" && pwd)"
cd "${suite_path}" || exit 1

git submodule status --recursive | while IFS= read -r line; do
  flag="${line:0:1}"
  sha="${line:1:41}"
  path="${line:42}"
  path="${path%% (*}"

  branch="$(git -C "${path}" branch --show-current 2>/dev/null)"
  branch="${branch:-(detached)}"

  if [[ -n "$(git -C "${path}" status --porcelain 2>/dev/null)" ]]; then
    dirty='dirty'
  else
    dirty='clean'
  fi

  printf '%-10s %-45s %-28s %s\n' \
    "${flag/ /ok}" "${path}" "${branch}" "${dirty}"
  printf '           recorded=%s\n' "${sha:0:12}"
  printf '           checkedout=%s\n' \
    "$(git -C "${path}" rev-parse --short=12 HEAD 2>/dev/null)"
done
```

---

## 5. Step 2 — Installing the JavaScript tooling

Two `package.json` files matter: the one of the suite, and the one of the tests.
They serve different purposes and both must be installed.

### 5.1 The suite level

```sh
npm install                    # in the suite root
```

This installs the suite maintenance tools:

| Package                      | Used for                                                                                     |
| ---------------------------- | -------------------------------------------------------------------------------------------- |
| `@xpack/npm-packages-helper` | the generator that produces the common files (`CLAUDE.md`, skills, workflows) from templates |
| `prettier`                   | `npm run format-md`                                                                          |
| `glob`                       | file discovery in `maintenance/scripts/*.mjs`                                                |
| `json5`, `liquidjs`          | `maintenance/scripts/xcdl-export.mjs`                                                        |
| `jsonc-parser`               | `maintenance/scripts/jsonc-format.mjs`                                                       |
| `del-cli`                    | `npm run deep-clean`                                                                         |
| `json`                       | declared, but no script imports it                                                           |

Nothing here is needed to build the tests; it is needed to **maintain** the
suite.

### 5.2 The test project

```sh
npm --prefix rtos/tests install
```

or, equivalently:

```sh
cd rtos/tests && npm install
```

This installs the generators and the helper libraries that the CMake files and
the scripts need:

| Package                       | Used for                                                                   |
| ----------------------------- | -------------------------------------------------------------------------- |
| `@micro-os-plus/build-helper` | provides `generate-tests-commons` and the templates of `rtos/tests/cmake/` |
| `@xpack/npm-packages-helper`  | the same generator family                                                  |
| `glob`                        | file discovery in `rtos/tests/scripts/*.mjs`                               |
| `liquidjs`                    | the Liquid engine used by `scripts/xcdl-export.mjs`                        |
| `json5`                       | parsing of the JSONC manifests in `scripts/xcdl-export.mjs`                |
| `del-cli`                     | `npm run deep-clean`                                                       |
| `json`                        | declared, but no script imports it                                         |
| `tap-parser`                  | declared for TAP output parsing, but no script uses it yet                 |

For a reproducible installation (as the CI does), use the lock file:

```sh
npm --prefix rtos/tests ci
```

`npm ci` deletes `node_modules` and installs exactly the versions recorded in
`package-lock.json`.

### 5.3 Why `node_modules` is needed at all

Because parts of the build are JavaScript:

- `rtos/tests/scripts/get-libraries-paths.mjs` is executed **by CMake** during
  the configuration step, to compute the run-time library path (`-rpath`);
- `rtos/tests/scripts/clear-build-folder.mjs` is executed by the `clear` action;
- `rtos/tests/scripts/xcdl-export.mjs` regenerates `CMakeLists.txt` and
  `meson.build` from `xcdl-*.jsonc`.

If `node_modules` is missing, the CMake configuration step fails with an error
about the missing `glob` module, or about a missing
`micro-os-plus-build-helper.cmake`. That is the symptom to remember.

---

## 6. Step 3 — Installing the xPacks

`xpm install` downloads packages and tools into the **xPacks store**, and
creates **links** to them in the folder that asked for them. Two levels exist,
and they are independent.

### 6.1 Level 1: the test project (shared by all configurations)

```sh
xpm run install -C rtos/tests
```

That action expands to three commands (`xpm run --dry-run` shows the expansion
without executing anything):

```console
$ xpm run --dry-run install -C rtos/tests
> xpm install
> xpm install --config synthetic-posix-cmake-sys-debug
> xpm install --config synthetic-posix-cmake-sys-release
```

- `xpm install` (no `--config`) installs the package level
  `xpack.devDependencies` into `rtos/tests/xpacks/`: CMake, Ninja,
  `arm-cmsis-rtos-validator`, `chan-fatfs`.
- `xpm install --config <name>` installs the **configuration** level
  dependencies into `rtos/tests/build/<name>/xpacks/`: the port, the CMSIS core,
  `libucontext`, the toolchain, QEMU, or OpenOCD.

Real output of the first command on the verified machine:

```console
$ xpm run install -C rtos/tests

> xpm install
tests...
+ @xpack-dev-tools/cmake@3.26.5-1.1
+ @xpack-dev-tools/ninja-build@1.11.1-3.1
+ github:xpack-3rd-party/arm-cmsis-rtos-validator-xpack#v1.0.0-5: @xpack-3rd-party/arm-cmsis-rtos-validator@1.0.0-5
+ github:xpack-3rd-party/chan-fatfs-xpack#v0.13.1-6: @xpack-3rd-party/chan-fatfs@0.13.1-6
'xpacks/@xpack-dev-tools/cmake' -> '/home/dan/.local/xPacks/@xpack-dev-tools/cmake/3.26.5-1.1'
'xpacks/@xpack-dev-tools/ninja-build' -> '/home/dan/.local/xPacks/@xpack-dev-tools/ninja-build/1.11.1-3.1'
'xpacks/.bin/ccmake' -> '../@xpack-dev-tools/cmake/.content/bin/ccmake'
'xpacks/.bin/cmake'  -> '../@xpack-dev-tools/cmake/.content/bin/cmake'
'xpacks/.bin/ninja'  -> '../@xpack-dev-tools/ninja-build/.content/bin/ninja'
'xpacks/.bin/cpack'  -> '../@xpack-dev-tools/cmake/.content/bin/cpack'
'xpacks/.bin/ctest'  -> '../@xpack-dev-tools/cmake/.content/bin/ctest'
> xpm install --config synthetic-posix-cmake-sys-debug
tests --config synthetic-posix-cmake-sys-debug...
+ github:xpack-3rd-party/libucontext-xpack#v1.2.0-7: @xpack-3rd-party/libucontext@1.2.0-7
+ github:micro-os-plus/micro-os-plus-iii-posix-arch#v1.1.0: @micro-os-plus/micro-os-plus-iii-posix-arch@1.1.0
'xpacks/@micro-os-plus/micro-os-plus-iii-posix-arch' -> '/home/dan/.local/xPacks/@micro-os-plus/micro-os-plus-iii-posix-arch/1.1.0'
'xpacks/@xpack-3rd-party/libucontext' -> '/home/dan/.local/xPacks/@xpack-3rd-party/libucontext/1.2.0-7'
> xpm install --config synthetic-posix-cmake-sys-release
...
```

Two things to notice:

1. `xpacks/.bin/` receives wrappers for `cmake`, `ctest`, and `ninja`. When an
   action runs `cmake`, `xpm` puts that folder in `PATH` first, so the action
   uses the xPack CMake, not the system CMake. That is why the build is
   reproducible across machines.
2. Packages are **linked**, not copied: `xpacks/@micro-os-plus/…` is a symbolic
   link into the store.

### 6.2 The declaration in `package.json`

The package level dependencies:

```jsonc
"xpack": {
  "minimumXpmRequired": "0.23.2",
  "dependencies": {},
  "devDependencies": {
    "@xpack-dev-tools/cmake": "3.26.5-1.1",
    "@xpack-dev-tools/ninja-build": "1.11.1-3.1",
    "@xpack-3rd-party/arm-cmsis-rtos-validator": "github:xpack-3rd-party/arm-cmsis-rtos-validator-xpack#v1.0.0-5",
    "@xpack-3rd-party/chan-fatfs": "github:xpack-3rd-party/chan-fatfs-xpack#v0.13.1-6"
  },
```

The configuration level dependencies are attached to hidden configurations that
the visible ones inherit:

```jsonc
"buildConfigurations": {
  "synthetic-posix-dependencies": {
    "hidden": true,
    "devDependencies": {
      "@micro-os-plus/posix-arch": "{{ properties.dependencies-releases['@micro-os-plus/posix-arch'] }}",
      "@xpack-3rd-party/libucontext": "{{ properties.dependencies-releases['@xpack-3rd-party/libucontext'] }}"
    },
    "actions": {
      "link-dependencies": [
        "xpm link @micro-os-plus/micro-os-plus-iii-posix-arch --config {{ configuration.name }}",
        "xpm link @xpack-3rd-party/libucontext --config {{ configuration.name }}"
      ]
    }
  },

  "cortexm-dependencies": {
    "hidden": true,
    "devDependencies": {
      "@micro-os-plus/micro-os-plus-iii-cortexm": "{{ properties.dependencies-releases['@micro-os-plus/micro-os-plus-iii-cortexm'] }}",
      "@xpack-3rd-party/arm-cmsis-core": "{{ properties.dependencies-releases['@xpack-3rd-party/arm-cmsis-core'] }}"
    }
  },

  "qemu-arm-dependencies": {
    "hidden": true,
    "devDependencies": {
      "@xpack-dev-tools/qemu-arm": "{{ properties.dependencies-releases['@xpack-dev-tools/qemu-arm'] }}"
    }
  }
}
```

The versions live in one place, so that a platform change updates every
configuration that uses it:

```jsonc
"properties": {
  "dependencies-releases": {
    "@micro-os-plus/posix-arch": "github:micro-os-plus/micro-os-plus-iii-posix-arch#v1.1.0",
    "@micro-os-plus/micro-os-plus-iii-cortexm": "github:micro-os-plus/micro-os-plus-iii-cortexm#v1.2.0",
    "@xpack-3rd-party/libucontext": "github:xpack-3rd-party/libucontext-xpack#v1.2.0-7",
    "@xpack-3rd-party/arm-cmsis-core": "5.4.0-7",
    "@xpack-dev-tools/qemu-arm": "9.2.4-1.1",
    "@xpack-dev-tools/openocd": "0.12.0-7.1"
  }
}
```

### 6.3 Installing the other groups of configurations

`xpm run install` covers only the default configurations. The other action
groups install their own set:

| Action                        | Configurations covered                                                                                                                                                                                                              |
| ----------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `install`                     | `synthetic-posix-cmake-sys-debug`, `-release` (GNU/Linux, macOS); `synthetic-posix-cmake-gcc-*` on Windows                                                                                                                          |
| `install-selected`            | ten configurations, without the two `sys` ones (verified, Appendix A.8): `synthetic-posix-cmake-gcc-*`, `synthetic-posix-cmake-clang-*`, `qemu-cortex-m0-cmake-gcc-*`, `qemu-cortex-m7f-cmake-gcc-*`, `qemu-cortex-m33-cmake-gcc-*` |
| `install-ci`                  | `synthetic-posix-cmake-gcc-*`, `synthetic-posix-cmake-clang-*`, `qemu-cortex-m0-cmake-gcc-*`, `qemu-cortex-m33-cmake-gcc-*`, `qemu-cortex-m7f-cmake-gcc-*`                                                                          |
| `install-latest`              | the latest gcc and clang, and every QEMU variant with the latest `arm-none-eabi-gcc`                                                                                                                                                |
| `install-all`                 | every version of every toolchain and every QEMU variant (72 configurations)                                                                                                                                                         |
| `install-boards`              | the physical boards                                                                                                                                                                                                                 |
| `xpm install --config <name>` | exactly one configuration                                                                                                                                                                                                           |

Because `xpm` records everything in the build folder, installing one
configuration does not disturb the others, and installing a newer gcc does not
replace an older one.

### 6.4 Verify what is installed

```bash
#!/usr/bin/env bash
# List the packages installed for the test project and for each build folder.
# The tool wrappers in xpacks/.bin are left out; see which-tools.sh for them.
set -u
tests_path="${1:-rtos/tests}"

echo "== package level: ${tests_path}/xpacks"
find "${tests_path}/xpacks" -mindepth 2 -maxdepth 2 -not -path '*/.bin/*' |
  sort | while read -r pkg; do
    printf '   %-45s -> %s\n' "${pkg#"${tests_path}/xpacks/"}" "$(readlink -f "${pkg}")"
  done

for build in "${tests_path}"/build/*/; do
  [[ -d "${build}xpacks" ]] || continue
  echo
  echo "== $(basename "${build}")"
  find "${build}xpacks" -mindepth 2 -maxdepth 2 -not -path '*/.bin/*' |
    sort | while read -r pkg; do
      printf '   %-45s -> %s\n' "${pkg#"${build}xpacks/"}" "$(readlink -f "${pkg}")"
    done
done
```

On the verified machine, after `xpm run install`, the debug configuration
contains:

```console
$ ls -l rtos/tests/build/synthetic-posix-cmake-sys-debug/xpacks/@micro-os-plus/
micro-os-plus-iii-posix-arch -> /home/dan/.local/xPacks/@micro-os-plus/micro-os-plus-iii-posix-arch/1.1.0
```

---

## 7. Step 4 — Links between the working tree and the test builds

This is the step that most often confuses newcomers, and the one that decides
whether an edit in `rtos/` or in `targets/` has any effect on the tests.

### 7.1 The problem

`xpm install` installs **released** packages: the port is a read-only copy of
`v1.1.0` in the store. The submodule in `targets/architectures/synthetic-posix`
contains entirely different (newer, possibly modified) code. If nothing else is
done, the tests compile the released port and the edits are invisible.

The RTOS itself is not affected, because it is **not** taken from the xPacks:
`tests-main.cmake` calls

```cmake
add_subdirectory (".." "top-bin")
```

so the RTOS is always built from the parent folder, which is the submodule in
the suite. Only the **ports and the third-party libraries** come from the store.

### 7.2 Register the submodules as linkable packages (once)

```sh
xpm link -C targets/architectures/synthetic-posix
xpm link -C targets/architectures/cortexm
```

Or all the submodules at once, from the suite root:

```sh
xpm run xpm-link-submodules
```

which expands to:

```console
$ xpm run --dry-run xpm-link-submodules
> xpm link -C rtos
> xpm link -C targets/architectures/cortexm
> xpm link -C targets/architectures/synthetic-posix
> xpm link -C targets/architectures/aarch32
> xpm link -C targets/architectures/aarch64
> xpm link -C targets/architectures/riscv
> xpm link -C 3rd-party/arm/arm-cmsis-core
> xpm link -C 3rd-party/arm/arm-cmsis-rtos-validator
> xpm link -C 3rd-party/chan/chan-fatfs
> xpm link -C 3rd-party/libucontext/libucontext
> xpm link -C 3rd-party/segger/segger-rtt
> xpm link -C 3rd-party/segger/segger-system-view
```

Real output:

```console
$ xpm link -C targets/architectures/synthetic-posix
@micro-os-plus/micro-os-plus-iii-posix-arch -> '/home/dan/TMP/micro-os-plus-iii-suite/targets/architectures/synthetic-posix'
```

What actually happened on disk: the store now holds a `.link` entry in the
package folder, which is a symbolic link to the working tree.

```console
$ ls -la ~/.local/xPacks/@micro-os-plus/micro-os-plus-iii-posix-arch/
dr-xr-xr-x 1.0.1
dr-xr-xr-x 1.1.0
lrwxrwxrwx .link -> /home/dan/TMP/micro-os-plus-iii-suite/targets/architectures/synthetic-posix
```

Note that the released versions are still there: linking does not destroy
anything, and it is global (it applies to every project on the machine until it
is removed).

### 7.3 Link the packages into each build configuration

Registering the package is not enough: each **build folder** has its own
`xpacks` folder, and each one must be pointed at the link. That is what the
`link-dependencies` action does, configuration by configuration:

```sh
xpm run link-dependencies -C rtos/tests                      # default configs
xpm run link-dependencies-selected -C rtos/tests             # selected set
xpm run link-dependencies-latest -C rtos/tests               # latest set
xpm run link-dependencies --config synthetic-posix-cmake-sys-debug -C rtos/tests
```

Expansion and output for one configuration:

```console
$ xpm run link-dependencies --config synthetic-posix-cmake-sys-debug -C rtos/tests
> xpm link @micro-os-plus/micro-os-plus-iii-posix-arch --config synthetic-posix-cmake-sys-debug
@micro-os-plus/micro-os-plus-iii-posix-arch -> '/home/dan/TMP/micro-os-plus-iii-suite/targets/architectures/synthetic-posix'
> xpm link @xpack-3rd-party/libucontext --config synthetic-posix-cmake-sys-debug
@xpack-3rd-party/libucontext -> '/home/dan/TMP/micro-os-plus-iii-suite/3rd-party/libucontext/libucontext'
```

After that, the build folder points into the store, and the store points into
the working tree; `readlink -f` follows the whole chain:

```console
$ readlink -f rtos/tests/build/synthetic-posix-cmake-sys-debug/xpacks/@micro-os-plus/micro-os-plus-iii-posix-arch
/home/dan/TMP/micro-os-plus-iii-suite/targets/architectures/synthetic-posix

$ readlink -f rtos/tests/build/synthetic-posix-cmake-sys-debug/xpacks/@xpack-3rd-party/libucontext
/home/dan/TMP/micro-os-plus-iii-suite/3rd-party/libucontext/libucontext
```

The CMake file names stay the same (they are always `xpacks/@micro-os-plus/…`),
so **nothing is rebuilt** when the link is changed; only the contents behind the
link change. Ninja recompiles on the next build only if the file timestamps
differ.

Full sequence, from a fresh clone to tests running against the working tree:

```sh
# once
npm --prefix rtos/tests install
xpm run install -C rtos/tests
xpm link -C targets/architectures/synthetic-posix
xpm link -C targets/architectures/cortexm

# per configuration
xpm run link-dependencies --config synthetic-posix-cmake-sys-debug -C rtos/tests
xpm run test --config synthetic-posix-cmake-sys-debug -C rtos/tests
```

### 7.4 Verify the links, and undo them

```bash
#!/usr/bin/env bash
# Show, for every build folder, where each dependency really resolves, and
# mark the ones that resolve into the xPacks store (released) or into the
# working tree (linked).
set -u
tests_path="${1:-rtos/tests}"
store="${XPACKS_STORE:-${HOME}/.local/xPacks}"

for build in "${tests_path}"/build/*/; do
  [[ -d "${build}xpacks" ]] || continue
  echo "== $(basename "${build}")"
  find "${build}xpacks" -mindepth 2 -maxdepth 2 -type l -not -path '*/.bin/*' |
    sort | while read -r link; do
      target="$(readlink -f "${link}")"
      case "${target}" in
        "${store}"/*) kind='store ' ;;
        *) kind='linked' ;;
      esac
      printf '   %s %-50s -> %s\n' "${kind}" "${link#"${build}xpacks/"}" "${target}"
    done
done
```

Run it when a build fails in CMake before compiling for no apparent reason: a
link pointing into the xPacks store, instead of into the suite, is the most
common cause.

To go back to the released packages, remove the global link and reinstall the
configuration. Both steps are needed: the first removes the redirection, the
second re-points the build folder at the released version.

```sh
rm ~/.local/xPacks/@micro-os-plus/micro-os-plus-iii-posix-arch/.link
xpm install --force --config synthetic-posix-cmake-sys-debug -C rtos/tests
```

Verified output:

```console
$ rm ~/.local/xPacks/@micro-os-plus/micro-os-plus-iii-posix-arch/.link
$ xpm install --force --config synthetic-posix-cmake-sys-debug -C rtos/tests
'xpacks/@micro-os-plus/micro-os-plus-iii-posix-arch' -> '/home/dan/.local/xPacks/@micro-os-plus/micro-os-plus-iii-posix-arch/1.1.0'
'xpacks/@xpack-3rd-party/libucontext' -> '/home/dan/.local/xPacks/@xpack-3rd-party/libucontext/1.2.0-7'

$ readlink -f rtos/tests/build/synthetic-posix-cmake-sys-debug/xpacks/@micro-os-plus/micro-os-plus-iii-posix-arch
/home/dan/.local/xPacks/@micro-os-plus/micro-os-plus-iii-posix-arch/1.1.0
```

Notice that `--force` reinstalls **every** dependency of that configuration, not
only the port, so all the links of that configuration return to the store at
once.

### 7.5 What not to do

`rtos/.claude/skills/project.md` mentions an action named `link-deps`. It does
**not** exist in the current `rtos/tests/package.json`; the action is
`link-dependencies`. The same file also mentions cloning the dependencies with
`git-clone-deps`, which would create fresh copies under `~/Work/…` that are
unrelated to the submodules of the suite. Do not use it in the suite.

---

## 8. Step 5 — Build configurations

A configuration is a name that selects a platform, a builder, a toolchain, a
toolchain version, and a build type. Everything else (build folder, compiler
flags, toolchain file, dependencies, test commands) is derived from that name.

### 8.1 The shape of a name

```text
<platform>-<builder>-<toolchain><version>-<build-type>

synthetic-posix-cmake-sys-debug        platform  = synthetic-posix
                                       builder   = cmake
                                       toolchain = sys  (the system compiler)
                                       version   = — (none)
                                       type      = debug

synthetic-posix-cmake-gcc15-release    toolchain = gcc, version 15
synthetic-posix-cmake-clang21-debug    toolchain = clang, version 21
qemu-cortex-m7f-cmake-gcc-debug        platform  = qemu-cortex-m7f
nucleo-f411re-cmake-gcc-debug          platform  = nucleo-f411re
```

Build types and their CMake names:

| Name in the configuration | `CMAKE_BUILD_TYPE` | Used by                 |
| ------------------------- | ------------------ | ----------------------- |
| `debug`                   | `Debug`            | every configuration     |
| `release`                 | `Release`          | `synthetic-posix-*`     |
| `release`                 | `MinSizeRel`       | `qemu-cortex-*`, boards |

### 8.2 The complete set of configurations

Discover the set without running anything: every `install-*` action prints one
`xpm install --config <name>` line per configuration.

```sh
cd rtos/tests
xpm run --dry-run install-all | grep -- '--config' | sort -u
```

On the verified machine that is **72 configurations**:

| Family                                 | Count      | Examples                                                  |
| -------------------------------------- | ---------- | --------------------------------------------------------- |
| `synthetic-posix-cmake-sys-*`          | 2          | `synthetic-posix-cmake-sys-debug`                         |
| `synthetic-posix-cmake-gcc<v>-*`       | 10         | `synthetic-posix-cmake-gcc11-debug` … `gcc15-release`     |
| `synthetic-posix-cmake-clang<v>-*`     | 10         | `synthetic-posix-cmake-clang17-debug` … `clang21-release` |
| `qemu-cortex-<variant>-cmake-gcc<v>-*` | 50         | 5 variants × 5 gcc versions × 2 types                     |
| `nucleo-*-cmake-gcc-*`                 | 6          | `nucleo-f411re-cmake-gcc-debug`                           |
| `raspberrypi-pico-cmake-gcc-*`         | 2 (hidden) | not selected by any task list                             |

The QEMU variants are `m0`, `m3`, `m4f`, `m7f`, `m33`.

The sets that the actions group:

| Action group                                  | Configurations                                                                                                                                                            |
| --------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| (default) `install`, `test`, `clean`, `clear` | `synthetic-posix-cmake-sys-debug`, `-release`                                                                                                                             |
| `-selected`                                   | `synthetic-posix-cmake-gcc-*` (not on macOS), `synthetic-posix-cmake-clang-*`, `qemu-cortex-m0-cmake-gcc-*`, `qemu-cortex-m7f-cmake-gcc-*`, `qemu-cortex-m33-cmake-gcc-*` |
| `-ci`                                         | `synthetic-posix-cmake-gcc-*` (not on macOS), `synthetic-posix-cmake-clang-*`, `qemu-cortex-m0-cmake-gcc-*`, `qemu-cortex-m33-cmake-gcc-*`, `qemu-cortex-m7f-cmake-gcc-*` |
| `-latest`                                     | the latest versions of gcc and clang, and all QEMU variants with the latest `arm-none-eabi-gcc`                                                                           |
| `-all`                                        | everything above, every version                                                                                                                                           |
| `-boards`                                     | the physical boards (6 configurations, of which the 2 for `nucleo-h533re` do not exist; see Section 16)                                                                   |

Note that `-selected` and `-ci` do **not** include the default `sys`
configuration: they are meant for the CI machines, which install their own
toolchains.

### 8.3 How the names are produced

The names are not listed one by one; they are generated with **inherit**,
**matrix**, and **properties**, using the Liquid template engine on the JSON
itself.

Inheritance combines hidden fragments:

```jsonc
"cmake-synthetic-posix-actions": {
  "hidden": true,
  "actions": {
    "setup": "{{ properties.commandCMakeGenerateNativePosixWithToolchain }}",
    "build": [
      "{{ properties.commandCMakeRefresh }}",
      "{{ properties.commandCMakeBuild }}"
    ],
    "test": "{{ properties.commandCMakePerformTests }}",
    "clean": "{{ properties.commandCMakeClean }}"
  }
},

"synthetic-posix-cmake-gcc": {
  "hidden": true,
  "inherit": [
    "cmake-synthetic-posix-actions",
    "synthetic-posix-actions",
    "synthetic-posix-dependencies"
  ],
  "properties": {
    "buildType": "Debug",
    "platformName": "synthetic-posix",
    "toolchainFileName": "gcc.cmake"
  }
}
```

A matrix multiplies a template over the values (the arrays are shown on one
line; in the file they are broken at the commas):

```jsonc
"synthetic-posix-{{ matrix.builder }}-gcc{{ matrix.native-gcc-version }}-debug": {
  "matrix": {
    "builder": ["{{ properties.builders | join_lines }}"],
    "native-gcc-version": ["", "{{ properties.native-gcc-versions | join_lines }}"]
  },
  "template": {
    "inherits": [
      "synthetic-posix-{{ matrix.builder }}-gcc",
      "synthetic-posix-gcc{{ matrix.native-gcc-version }}-dependencies"
    ],
    "properties": {
      "shortConfigurationName": "sp{{ matrix.builder | slice:0 | downcase }}g{{ matrix.native-gcc-version | slice:0 | downcase }}d"
    }
  }
}
```

with the version list built from a map, in reverse order:

```jsonc
"native-gcc-releases": {
  "11": { "specifier": "11.5.0-2.1", "platforms": "linux-x64,linux-arm64,win32-x64" },
  "12": { "specifier": "12.5.0-1.1", "platforms": "linux-x64,linux-arm64,win32-x64" },
  "13": { "specifier": "13.4.0-1.1", "platforms": "linux-x64,linux-arm64,win32-x64" },
  "14": { "specifier": "14.3.0-1.1", "platforms": "linux-x64,linux-arm64,win32-x64" },
  "15": { "specifier": "15.2.0-1.1", "platforms": "linux-x64,linux-arm64,win32-x64" }
},
"native-gcc-versions": ["{{ properties.native-gcc-releases | keys | reverse | join_lines }}"]
```

The empty string in the version list is what produces the unversioned
configuration (`synthetic-posix-cmake-gcc-debug`): the empty matrix value yields
the plain name, and the non-empty values yield `gcc11`, `gcc12`, and so on.

Properties carry the commands, so that a change is made once:

```jsonc
"properties": {
  "buildFolderRelativePathPosix": "{{ 'build' | path_posix_join: configuration.name | downcase }}",
  "commandCMakeRefresh": "cmake -S . -B {{ properties.buildFolderRelativePathPosix }} -G Ninja{% if os.platform == 'win32' %} -D CMAKE_MAKE_PROGRAM=ninja.cmd{% endif %} -D CMAKE_BUILD_TYPE={{ properties.buildType }} -D PLATFORM_NAME={{ properties.platformName }} -D CMAKE_EXPORT_COMPILE_COMMANDS=ON",
  "commandCMakeGenerateNativePosixWithToolchain": "{{ properties.commandCMakeGenerateNativePosix }} -D CMAKE_TOOLCHAIN_FILE=cmake/toolchains/{{ properties.toolchainFileName }}",
  "commandCMakeGenerateCross": "{{ properties.commandCMakeRefresh }} --log-level=VERBOSE -D CMAKE_TOOLCHAIN_FILE={% if os.platform == 'win32' %}%CD%/cmake/toolchains/{{ properties.toolchainFileName }}{% else %}$(pwd)/cmake/toolchains/{{ properties.toolchainFileName }}{% endif %}",
  "commandCMakeBuild": "cmake --build {{ properties.buildFolderRelativePathPosix }}{% if properties.buildVerbose == 'true' %} --verbose{% endif %}",
  "commandCMakePerformTests": "ctest -V --test-dir {{ properties.buildFolderRelativePath }}",
  "commandClearBuildFolder": "node scripts/clear-build-folder.mjs {{ properties.buildFolderRelativePathPosix }}"
}
```

Because `buildFolderRelativePathPosix` is derived from `configuration.name`,
every configuration gets its own folder automatically:
`build/<configuration-name>/`.

### 8.4 Inspect a configuration without running it

`--dry-run` prints the shell commands that an action would execute. All the
examples below are run from the suite root, with `-C` naming the project:

```console
$ xpm run --dry-run setup --config synthetic-posix-cmake-sys-debug -C rtos/tests
> cmake -S . -B build/synthetic-posix-cmake-sys-debug -G Ninja \
    -D CMAKE_BUILD_TYPE=Debug -D PLATFORM_NAME=synthetic-posix \
    -D CMAKE_EXPORT_COMPILE_COMMANDS=ON --log-level=VERBOSE

$ xpm run --dry-run setup --config qemu-cortex-m0-cmake-gcc-debug -C rtos/tests
> cmake -S . -B build/qemu-cortex-m0-cmake-gcc-debug -G Ninja \
    -D CMAKE_BUILD_TYPE=Debug -D PLATFORM_NAME=qemu-cortex-m0 \
    -D CMAKE_EXPORT_COMPILE_COMMANDS=ON --log-level=VERBOSE \
    -D CMAKE_TOOLCHAIN_FILE=$(pwd)/cmake/toolchains/arm-none-eabi-gcc.cmake

$ xpm run --dry-run test --config qemu-cortex-m0-cmake-gcc-debug -C rtos/tests
> ctest -V --test-dir build/qemu-cortex-m0-cmake-gcc-debug
```

`xpm run` with no action lists every action of the project.

### 8.5 Add a configuration

To test, for example, the RTOS with `clang` 21 and `Debug` only, add a
matrix-free configuration next to its siblings in `rtos/tests/package.json`:

```jsonc
"synthetic-posix-cmake-clang21-only-debug": {
  "inherits": [
    "synthetic-posix-cmake-clang",
    "synthetic-posix-clang21-dependencies"
  ],
  "properties": {
    "buildType": "Debug",
    "shortConfigurationName": "spc21d"
  }
}
```

Then install and run it:

```sh
xpm install --config synthetic-posix-cmake-clang21-only-debug -C rtos/tests
xpm run setup --config synthetic-posix-cmake-clang21-only-debug -C rtos/tests
xpm run build --config synthetic-posix-cmake-clang21-only-debug -C rtos/tests
xpm run test  --config synthetic-posix-cmake-clang21-only-debug -C rtos/tests
```

The only trap is `shortConfigurationName`: on Windows the build folder name uses
it, because long paths break the toolchain. Give it a unique, short value.

---

## 9. Step 6 — From the xCDL manifests to the CMake files

### 9.1 Why the indirection exists

The list of source files of the RTOS appears in four places if it is maintained
by hand: `CMakeLists.txt`, `meson.build`, the npm package file list, and the
documentation. xCDL exists to have **one** list:

```text
xcdl-package.jsonc  ──xcdl-export.mjs──▶  CMakeLists.txt
                    └───────────────────▶  meson.build
```

The generated files carry a warning, and the warning is real:

```cmake
# -----------------------------------------------------------------------------
# DO NOT EDIT! Automatically generated from template file:
# xcdl-package.jsonc
```

Editing the generated `CMakeLists.txt` works until the next export, then the
edit is lost.

### 9.2 The content of `xcdl-package.jsonc`

The file has a single component, whose identifier becomes the CMake target name:

```json
{
  "$schema": "https://xpack.github.io/xcdl/schemas/xcdl-2.0.0.json",
  "minimumXcdlRequired": "2.0.0",
  "license": "MIT",
  "copyright": "Copyright (c) 2022-2026 Liviu Ionescu. All rights reserved.",
  "cdlComponents": [
    {
      "id": "micro-os-plus.iii",
      "display": "µOS++ III",
      "description": "µOS++ III, a modern C++ framework for embedded platforms",
      "publicIncludeFolders": ["include", "include/cmsis-plus/legacy"],
      "sourceFiles": [
        "src/diag/trace-itm.cpp",
        "src/diag/trace-segger-rtt.cpp",
        "..."
      ],
      "sourceFiles2": [
        "src/driver/usart-wrapper.cpp",
        "src/driver/usb-device.cpp",
        "src/driver/usb-host.cpp",
        "..."
      ]
    }
  ]
}
```

The properties that the export uses:

| Property                                                                             | Effect on the generated files                                                                             |
| ------------------------------------------------------------------------------------ | --------------------------------------------------------------------------------------------------------- |
| `id`                                                                                 | becomes the target stem: `micro-os-plus.iii` → `micro-os-plus-iii-interface` → alias `micro-os-plus::iii` |
| `publicIncludeFolders`                                                               | becomes `target_include_directories(… INTERFACE …)`                                                       |
| `sourceFiles`                                                                        | becomes `target_sources(… INTERFACE …)`, always compiled                                                  |
| `sourceFiles2`                                                                       | a second list, kept separate; it does not appear in the current `CMakeLists.txt`                          |
| `dependencies`                                                                       | becomes `target_link_libraries(… INTERFACE …)`                                                            |
| `publicDefines`, `privateDefines`, `publicCompilerOptions`, `privateCompilerOptions` | definitions and options; the `linker` category goes to the link options                                   |
| `alias`                                                                              | overrides the generated alias                                                                             |

Everything else in the schema (`generatedFile`, `activeIf`, `defaultValue`,
`implements`, the commented-out `defaultDefine` entries) is metadata for the
future `xcdl` tool and has no effect today. In particular, **a commented-out
`defaultDefine` does not mean that the macro is disabled**: the macros are set
by the application configuration header or by the platform.

The result in `rtos/CMakeLists.txt`:

```cmake
add_library (micro-os-plus-iii-interface INTERFACE EXCLUDE_FROM_ALL)

target_include_directories (
  micro-os-plus-iii-interface INTERFACE "include" "include/cmsis-plus/legacy"
)

target_sources (micro-os-plus-iii-interface INTERFACE "src/diag/trace-itm.cpp" …)
# … 60 more sources, and two headers

add_library (micro-os-plus::iii ALIAS micro-os-plus-iii-interface)
```

### 9.3 Run the export

In the RTOS:

```sh
xpm run xcdl-export -C rtos
```

which is:

```sh
node maintenance/scripts/xcdl-export.mjs xcdl-package.json*
```

In the tests, one manifest per test application:

```sh
xpm run xcdl-export -C rtos/tests
```

which is:

```sh
node scripts/xcdl-export.mjs "sources/**/xcdl-*.jsonc"
```

The script parses the JSONC (comments allowed), flattens the component
hierarchy, topologically sorts the components so that a dependency is emitted
before its dependents (Kahn's algorithm; a cycle stops the script with an
error), renders the Liquid templates in `scripts/templates/`, and writes
`CMakeLists.txt` and `meson.build` next to the manifest. The RTOS export
(`rtos/maintenance/scripts/xcdl-export.mjs`) also accepts `--skip-meson`, which
writes only the CMake file; the tests export
(`rtos/tests/scripts/xcdl-export.mjs`) is a different script, takes glob
patterns, and rejects that option (Appendix D.7).

**The output is not formatted.** The committed `CMakeLists.txt` files have been
passed through `cmake-format`, so a bare `xcdl-export` produces a file that is
semantically identical and textually different. The regeneration procedure is
therefore two steps:

```sh
xpm run xcdl-export -C rtos        # and/or: xpm run xcdl-export -C rtos/tests
xpm run cmake-format -C rtos       # formats every CMakeLists.txt under rtos/
```

`cmake-format` comes from the Python package `cmakelang`, which is not installed
by `npm` or by `xpm`:

```sh
pip3 install --user cmakelang pyyaml
```

The action runs the script at `rtos/maintenance/scripts/cmake-format.mjs`, which
finds `cmake-format` in the Python user base and applies it to every
`CMakeLists.txt` and `*.cmake` file under `rtos/`, including the tests,
excluding `build/`, `xpacks/`, `node_modules/`, and `stm32cubemx/`. If the tool
is missing, the action fails with a `Node.js` stack trace and the generated
files stay unformatted.

A test manifest is smaller and adds the dependency on the RTOS:

```json
{
  "$schema": "https://xpack.github.io/xcdl/schemas/xcdl-2.0.0.json",
  "minimumXcdlRequired": "2.0.0",
  "license": "MIT",
  "copyright": "Copyright (c) 2026 Liviu Ionescu. All rights reserved.",
  "cdlComponents": [
    {
      "id": "test.rtos-apis",
      "display": "RTOS APIs Test",
      "description": "The source code for the RTOS APIs test",
      "publicIncludeFolders": ["include"],
      "sourceFiles": [
        "src/main.cpp",
        "src/test-c-api.c",
        "src/test-chan-fatfs.cpp",
        "src/test-cmsis-os1.cpp",
        "src/test-cpp-api.cpp",
        "src/test-cpp-mem.cpp",
        "src/test-iso-api.cpp",
        "src/test-posix-io-api.cpp",
        "src/instrumentation-config.cpp"
      ],
      "dependencies": ["micro-os-plus.iii"]
    }
  ]
}
```

### 9.4 Worked example: add a source file to the RTOS

1. Create the file, for example `rtos/src/rtos/os-mqueue-protocol.cpp`.
2. Add it to the manifest, in alphabetical position:

   ```jsonc
   "sourceFiles": [
     "...",
     "src/rtos/os-mqueue-protocol.cpp",
     "..."
   ]
   ```

3. Regenerate and format:

   ```sh
   xpm run xcdl-export -C rtos
   xpm run cmake-format -C rtos
   ```

4. Confirm that only generated files changed:

   ```sh
   git -C rtos status --porcelain
   #  M CMakeLists.txt
   #  M meson.build
   ```

   If a large formatting diff appears instead, `cmake-format` did not run, or
   `cmakelang` is not installed (see above).

5. Build and test one configuration to prove that the file compiles:

   ```sh
   xpm run setup --config synthetic-posix-cmake-sys-debug -C rtos/tests
   xpm run build --config synthetic-posix-cmake-sys-debug -C rtos/tests
   xpm run test  --config synthetic-posix-cmake-sys-debug -C rtos/tests
   ```

6. Commit `xcdl-package.jsonc` **together with** the two generated files, in the
   same commit of the `rtos` repository.

The same procedure applies to a new folder of public headers, with
`publicIncludeFolders`. A new include folder that is not added there will still
compile inside the project that links the target with a relative path, but will
not be visible to external consumers.

### 9.5 Verify that the generated files are up to date

The export is deterministic, and so is the formatter, so the pipeline
`xcdl-export` + `cmake-format` must reproduce the committed files byte for byte.
A good check before committing, and a good CI step, is:

```bash
#!/usr/bin/env bash
# Fail if the committed generated files are not what the manifests produce.
set -eu
project_path="${1:-rtos}"
cd "${project_path}"

git diff --quiet || {
  echo "error: the working tree is dirty, commit or stash first"
  exit 1
}

xpm run xcdl-export > /dev/null
xpm run cmake-format > /dev/null

if ! git diff --quiet; then
  echo "error: generated or formatted files are stale"
  echo "       run 'xpm run xcdl-export' and 'xpm run cmake-format'"
  git --no-pager diff --stat
  exit 1
fi
echo "generated files are up to date"
```

The same check, by hand, from a clean tree:

```console
$ cd rtos
$ xpm run xcdl-export && xpm run cmake-format
$ git status --porcelain
$
```

An empty `git status` output is the success condition. Note that this check
**requires** `cmakelang`; without it, the second command fails and the check
cannot pass.

---

## 10. Step 7 — How the CMake tree is wired

### 10.1 The entry point

`rtos/tests/CMakeLists.txt` is generated by the build-helper, and it is short:
preamble, standards, and three includes.

```cmake
cmake_minimum_required (VERSION 3.20)

project (
  micro-os-plus-micro-os-plus-iii-tests
  DESCRIPTION "µOS++ IIIe tests"
  LANGUAGES CXX
)

enable_language (C)
enable_language (CXX)
enable_language (ASM)

set (CMAKE_C_STANDARD 11)
set (CMAKE_C_STANDARD_REQUIRED ON)
set (CMAKE_C_EXTENSIONS OFF)
set (CMAKE_CXX_STANDARD 20)
set (CMAKE_CXX_STANDARD_REQUIRED ON)
set (CMAKE_CXX_EXTENSIONS OFF)

set (CMAKE_EXPORT_COMPILE_COMMANDS ON)

enable_testing ()

if (CMAKE_BINARY_DIR STREQUAL CMAKE_SOURCE_DIR)
  message (
    FATAL_ERROR
      "In-source builds are not supported. Please use a separate folder for build."
  )
endif ()

list (APPEND CMAKE_MODULE_PATH "${CMAKE_CURRENT_SOURCE_DIR}/cmake")
include ("micro-os-plus-build-helper")
xpack_display_greetings ("${CMAKE_CURRENT_SOURCE_DIR}/../package.json")

include ("cmake/project-definitions.cmake")
include ("cmake/project-functions.cmake")
include ("cmake/tests-main.cmake")
```

The comments of the original file are omitted, and the order is unchanged.

### 10.2 The include order of `tests-main.cmake`

The order is not decorative; each step depends on the previous one.

```text
tests-main.cmake
├── include (cmake/common-functions.cmake)
│     defines add_native_test_executable(), add_cross_test_executable(),
│             add_qemu_test(), add_compare_files_test()
├── include (cmake/common-options-library.cmake)
│     defines micro-os-plus::common-options  (warnings, -ffunction-sections, …)
├── include (platforms/<PLATFORM>/cmake/definitions.cmake)   [optional]
│     sets xpack_device_compile_definition, xpack_device_linker_script_file_name
├── include (platforms/<PLATFORM>/cmake/dependencies-folders.cmake)
│     sets xpack_dependencies_folders
├── xpack_add_dependencies_subdirectories (<folders> "dependencies-bin")
│     add_subdirectory() for each dependency package
├── include (platforms/<PLATFORM>/cmake/architecture-alias.cmake)
│     defines micro-os-plus::architecture -> the port target
├── include (platforms/<PLATFORM>/cmake/dependencies-libraries.cmake)
│     sets xpack_dependencies_libraries (for example micro-os-plus::iii)
├── add_subdirectory (platforms/<PLATFORM> "platform-bin")
│     defines micro-os-plus::platform
├── add_subdirectory (".." "top-bin")
│     defines micro-os-plus::iii  ← THE RTOS, from the submodule
├── xpack_add_dependencies_subdirectories (<test folders> "tests-bin")
│     defines test::rtos-apis, test::unit, test::mutex-stress,
│             test::cmsis-os-validator
└── include (platforms/<PLATFORM>/cmake/artefacts.cmake)
      creates the executables, links them, and registers the tests
```

The critical line is `add_subdirectory (".." "top-bin")`: the RTOS is **always**
built from `rtos/`, never from an installed package. This is why
`xpm link -C rtos` is harmless but useless, and why `xpm run link-dependencies`
only links the ports and the third-party libraries.

### 10.3 Targets and aliases

| Target                                                                                 | Kind       | Created in                                     | Contains                                                                       |
| -------------------------------------------------------------------------------------- | ---------- | ---------------------------------------------- | ------------------------------------------------------------------------------ |
| `micro-os-plus::common-options`                                                        | interface  | `cmake/common-options-library.cmake`           | common warnings and compile options                                            |
| `micro-os-plus::architecture`                                                          | alias      | `platforms/<p>/cmake/architecture-alias.cmake` | the port (`micro-os-plus-iii-posix-arch-interface` or the Cortex-M equivalent) |
| `micro-os-plus::device`                                                                | alias      | `platforms/<p>` or `device-qemu-cortexm`       | the emulated device: vectors, linker script                                    |
| `micro-os-plus::platform`                                                              | alias      | `platforms/<p>/CMakeLists.txt`                 | platform definitions, options, `-rpath`, standard libraries                    |
| `micro-os-plus::iii`                                                                   | alias      | `rtos/CMakeLists.txt` (generated)              | the RTOS sources and headers                                                   |
| `test::rtos-apis`, `test::unit`, `test::mutex-stress`, `test::cmsis-os-validator`      | aliases    | `sources/<t>/CMakeLists.txt` (generated)       | the test sources                                                               |
| `xpacks::chan-fatfs`, `xpacks::arm-cmsis-os-validator`, `xpack-3rd-party::libucontext` | interface  | the third-party packages                       | their sources                                                                  |
| `rtos-apis-test`, `unit-test`, `mutex-stress-test`, `cmsis-os-validator-test`          | executable | `platforms/<p>/cmake/artefacts.cmake`          | the final programs                                                             |

Every one of these, except the four executables, is an **interface** library.
Interface libraries have no objects: their sources are compiled **inside each
executable** that links them. That is why each of the four test executables
recompiles the 61 RTOS sources, and why a full build of the native configuration
compiles 313 objects from 106 distinct sources, whereas a library-based layout
would compile each source once, that is 106 objects. It is the price of the
CMake interface pattern, paid in exchange for zero configuration in the consumer
project.

A convenience function hides the detail:

```cmake
function (target_link_native_test_libraries name)
  target_link_libraries (
    ${name}
    PRIVATE # The compile & link options common to all platforms.
            micro-os-plus::common-options
            # Library with the current test.
            ${ARGN}
            ${xpack_dependencies_libraries}
            # Platform dependency.
            micro-os-plus::platform # bring device & architecture too
  )
  …
endfunction ()
```

`${ARGN}` is `test::<name>` and `${xpack_dependencies_libraries}` is
`micro-os-plus::iii` plus the port-specific libraries. The function is used in
`artefacts.cmake`:

```cmake
if (XPACK_ENABLE_RTOS_APIS_TEST)
  add_native_test_executable (rtos-apis-test)
  target_link_native_test_libraries (rtos-apis-test test::rtos-apis)

  # Portable dependencies.
  target_link_libraries (rtos-apis-test PRIVATE xpacks::chan-fatfs)

  target_compile_definitions (
    rtos-apis-test
    PRIVATE # Use buffered write with caution, it occasionally hangs.
            # OS_USE_TRACE_POSIX_FWRITE_STDOUT
            OS_USE_TRACE_POSIX_STDOUT
  )
  …
  add_test (NAME "rtos-apis-test" COMMAND rtos-apis-test)
endif ()
```

### 10.4 The platform contract

A platform folder must provide the following files. Nothing checks their
presence, so a missing file fails later, with a less obvious message.

| File                                 | Must define                                                                                                                                                                                                              |
| ------------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `CMakeLists.txt`                     | the `micro-os-plus-platform-interface` target and the alias `micro-os-plus::platform`; the platform compile definitions (`MICRO_OS_PLUS_PLATFORM_*`, `OS_USE_OS_APP_CONFIG_H`, `_POSIX_C_SOURCE`), options, link options |
| `cmake/dependencies-folders.cmake`   | `xpack_dependencies_folders`, the folders passed to `add_subdirectory()`, expressed with `CMAKE_SOURCE_DIR` (package level) or `CMAKE_BINARY_DIR` (configuration level)                                                  |
| `cmake/dependencies-libraries.cmake` | `xpack_dependencies_libraries`, the libraries linked into every test (`micro-os-plus::iii`, plus the port-specific ones)                                                                                                 |
| `cmake/architecture-alias.cmake`     | `micro-os-plus::architecture` as an alias of the port interface target                                                                                                                                                   |
| `cmake/artefacts.cmake`              | one executable per enabled test, plus `add_test()` or `add_qemu_test()`                                                                                                                                                  |
| `cmake/definitions.cmake`            | optional: `xpack_device_compile_definition` and `xpack_device_linker_script_file_name`, required by `device-qemu-cortexm`                                                                                                |
| `include/`                           | optional platform headers, for example `include/cmsis-plus/platform.h`                                                                                                                                                   |

An example of the smallest possible platform, from
`platforms/qemu-cortex-m0/cmake/dependencies-folders.cmake`:

```cmake
set (
  xpack_dependencies_folders
  "${CMAKE_SOURCE_DIR}/xpacks/@xpack-3rd-party/arm-cmsis-rtos-validator"
  "${CMAKE_SOURCE_DIR}/xpacks/@xpack-3rd-party/chan-fatfs"
  "${CMAKE_BINARY_DIR}/xpacks/@xpack-3rd-party/arm-cmsis-core"
  "${CMAKE_BINARY_DIR}/xpacks/@micro-os-plus/micro-os-plus-iii-cortexm"
  "${CMAKE_SOURCE_DIR}/device-qemu-cortexm"
)
```

### 10.5 The toolchain files

The toolchain files in `rtos/tests/cmake/toolchains/` are selected by the
`setup` action through `-D CMAKE_TOOLCHAIN_FILE=…`. They do two things: name the
compiler binaries explicitly, and set the per-build-type flags.

```cmake
# arm-none-eabi-gcc.cmake (extract, blank lines removed)
set (CMAKE_SYSTEM_NAME Generic)
set (CMAKE_SYSTEM_PROCESSOR arm)

set (CMAKE_TRY_COMPILE_TARGET_TYPE "STATIC_LIBRARY")
…
set (CMAKE_C_COMPILER "${triple}gcc${extension}")
set (CMAKE_CXX_COMPILER "${triple}g++${extension}")
…
# Must be explicit, not set by CMake.
set (CMAKE_SIZE "${triple}size${extension}")

set (CMAKE_OBJCOPY "${triple}objcopy${extension}")
…

set (
  CMAKE_C_FLAGS_DEBUG
  "-O0 -g3"
  CACHE STRING "Flags used by the C compiler during DEBUG builds."
)
set (
  CMAKE_C_FLAGS_RELEASE
  "-O3 -DNDEBUG"
  CACHE STRING "Flags used by the C compiler during RELEASE builds."
)
…
```

`CMAKE_SYSTEM_NAME Generic` is what makes CMake produce a bare-metal build with
the `.elf` suffix (`tests-main.cmake` sets the suffix explicitly) and run no
linker tests. `CMAKE_TRY_COMPILE_TARGET_TYPE STATIC_LIBRARY` avoids the usual
"cannot link a bare-metal program during configuration" failure.

There are five toolchain files, all generated by the build-helper:

| File                         | Used by                        |
| ---------------------------- | ------------------------------ |
| `gcc.cmake`                  | `synthetic-posix-cmake-gcc*`   |
| `clang.cmake`                | `synthetic-posix-cmake-clang*` |
| `arm-none-eabi-gcc.cmake`    | `qemu-cortex-*`, boards        |
| `aarch64-none-elf-gcc.cmake` | reserved                       |
| `riscv-none-elf-gcc.cmake`   | reserved                       |

The `synthetic-posix-cmake-sys-*` configurations use **no** toolchain file: they
build with whatever `cc`/`c++` is first in `PATH`.

### 10.6 The build folder layout

`build/<configuration-name>/` is the CMake binary folder. The sub-folders come
from the second argument of `add_subdirectory()` in `tests-main.cmake`:

```text
rtos/tests/build/synthetic-posix-cmake-sys-debug/
├── build.ninja                  ← the Ninja file generated by CMake
├── CMakeCache.txt               ← cached variables (PLATFORM_NAME, compiler, …)
├── compile_commands.json        ← for clangd and IDEs
├── CTestTestfile.cmake          ← the registered tests
├── xpacks/                      ← configuration level packages (links)
│   ├── @micro-os-plus/micro-os-plus-iii-posix-arch
│   └── @xpack-3rd-party/libucontext
├── dependencies-bin/            ← binaries of the dependency packages
│   ├── arm-cmsis-rtos-validator/
│   ├── chan-fatfs/
│   ├── libucontext/
│   └── micro-os-plus-iii-posix-arch/
├── platform-bin/                ← the platform interface library
├── top-bin/                     ← the RTOS interface library
├── tests-bin/                   ← the test interface libraries
│   ├── cmsis-os-validator/ mutex-stress/ rtos-apis/ unit/
├── rtos-apis-test               ← the executables
├── unit-test
├── mutex-stress-test
├── cmsis-os-validator-test
└── Testing/                     ← CTest logs
```

---

## 11. Step 8 — Building

### 11.1 The five build verbs

The `install` and `link-dependencies` actions were covered in Sections 6 and 7.
The build itself has five verbs, identical for every configuration:

| Action  | Command executed                                                        | Effect                                                                      |
| ------- | ----------------------------------------------------------------------- | --------------------------------------------------------------------------- |
| `setup` | `cmake -S . -B build/<cfg> …` with `--log-level=VERBOSE`                | configure: reads the CMake files, checks the packages, writes `build.ninja` |
| `build` | `cmake -S . -B …` (without `VERBOSE`), then `cmake --build build/<cfg>` | re-configure if needed, then compile and link with Ninja                    |
| `test`  | `ctest -V --test-dir build/<cfg>`                                       | run all registered tests                                                    |
| `clean` | `cmake --build build/<cfg> --target clean`                              | delete the objects, keep the configuration                                  |
| `clear` | `node scripts/clear-build-folder.mjs build/<cfg>`                       | delete the whole content of the folder **except** `xpacks`                  |

`clear` keeps `xpacks` on purpose: reinstalling a toolchain is expensive, and a
stale configuration is repaired by re-running `setup`.

### 11.2 Build the default configuration

```sh
xpm run setup --config synthetic-posix-cmake-sys-debug -C rtos/tests
xpm run build --config synthetic-posix-cmake-sys-debug -C rtos/tests
```

The first part of the real output:

```console
$ xpm run setup --config synthetic-posix-cmake-sys-debug -C rtos/tests
> cmake -S . -B build/synthetic-posix-cmake-sys-debug -G Ninja \
    -D CMAKE_BUILD_TYPE=Debug -D PLATFORM_NAME=synthetic-posix \
    -D CMAKE_EXPORT_COMPILE_COMMANDS=ON --log-level=VERBOSE
-- The CXX compiler identification is GNU 16.2.1
-- Detecting CXX compiler ABI info - done
-- Check for working CXX compiler: /usr/bin/c++ - skipped
-- The C compiler identification is GNU 16.2.1
-- The ASM compiler identification is GNU
-- Found assembler: /usr/bin/cc
-- Including 'micro-os-plus-build-helper.cmake'...
-- CMake version: 3.26.5
-- Compiler: GNU 16.2.1
-- package.name: @micro-os-plus/micro-os-plus-iii
-- package.version: 7.2.0-pre
-- Platform name: synthetic-posix
-- Build type: Debug
-- Project path: /…/rtos/tests
-- Build path: /…/rtos/tests/build/synthetic-posix-cmake-sys-debug
-- Module path: /…/rtos/tests/cmake
...
-- > cmsis-os-validator-test
-- +d -D OS_USE_TRACE_POSIX_STDOUT
-- +L micro-os-plus::common-options
-- +L test::cmsis-os-validator
-- +L micro-os-plus::iii
-- +L xpack-3rd-party::libucontext
-- +L micro-os-plus::platform
-- +L xpacks::arm-cmsis-os-validator
-- +l $<$<PLATFORM_ID:Linux,Windows>:-Wl,-Map,cmsis-os-validator-test-map.txt>
-- A> cmsis-os-validator-test
-- T> cmsis-os-validator-test
-- Configuring done (0.4s)
-- Generating done (0.0s)
-- Build files have been written to: /…/rtos/tests/build/synthetic-posix-cmake-sys-debug
```

The `-- log` lines are the `xpack_display_target_lists()` output: for each
target, the include folders (`+h`, `+ih`), the sources (`+s`, `+is`), the
definitions (`+d`, `+id`), the options (`+c`, `+ic`), the libraries (`+L`,
`+iL`), and the link options (`+l`, `+il`). This is the fastest way to
understand why a given flag reached the compiler.

### 11.3 Build the tree of one configuration

```sh
xpm run build --config synthetic-posix-cmake-sys-debug -C rtos/tests
```

```console
$ xpm run build --config synthetic-posix-cmake-sys-debug -C rtos/tests
> cmake --build build/synthetic-posix-cmake-sys-debug
[1/317] Building CXX object CMakeFiles/rtos-apis-test.dir/…/rtos/src/diag/trace-segger-rtt.cpp.o
[2/317] Building CXX object CMakeFiles/rtos-apis-test.dir/…/rtos/src/rtos/os-core.cpp.o
…
[315/317] Linking CXX executable mutex-stress-test
[316/317] Linking CXX executable rtos-apis-test
[317/317] Linking CXX executable cmsis-os-validator-test
```

`317` is the number of Ninja **build steps**: 313 objects and 4 links. The
objects are the 61 RTOS sources, the port, the test sources, and the third-party
sources, compiled once **per executable**; a library-based layout would
need 106. An incremental build after touching one `.cpp` recompiles that file
four times. The Cortex-M configurations compile fewer objects (301 on
`qemu-cortex-m0`) because they do not use `libucontext`.

### 11.4 Build verbosely, or through Ninja directly

The `build` action is an **array of two commands** (re-configure, then build),
and `xpm` refuses extra arguments for an array:

```console
$ xpm run --dry-run build --config synthetic-posix-cmake-sys-debug -C rtos/tests \
  -- --verbose
error: optional arguments not supported for array of commands
```

Two ways remain. The first is to set the property once:

```jsonc
"properties": {
  "buildVerbose": "true"
}
```

which makes the action expand to `cmake --build build/<cfg> --verbose`. The
second, usually better, is to call the tools directly in the build folder:

```sh
cd rtos/tests/build/synthetic-posix-cmake-sys-debug
../../xpacks/.bin/cmake --build . --verbose
../../xpacks/.bin/ninja -v
../../xpacks/.bin/ninja -t targets all | head
```

Use `-t targets` when a target seems to be missing: it lists everything Ninja
knows, which is authoritative. `cmake --build . --verbose` prints the complete
compiler command lines, which is what is needed to check a flag.

Extra arguments are accepted only by actions that are a **single** command. The
`test` action is one, so a filter can be passed through:

```sh
# the whole configuration, verbose
xpm run test --config qemu-cortex-m0-cmake-gcc-debug -C rtos/tests

# the same, filtered to one test
xpm run test --config qemu-cortex-m0-cmake-gcc-debug -C rtos/tests -- -R unit-test
```

Verified: the second form runs `ctest -V --test-dir … -R unit-test`.

### 11.5 Use the build from an editor

`compile_commands.json` in the build folder is a complete compilation database.
For `clangd`, for example:

```sh
ln -sfn build/synthetic-posix-cmake-sys-debug/compile_commands.json \
  rtos/tests/compile_commands.json
```

and point the editor at `rtos/tests`. The file contains the exact flags,
including `-I` paths through `xpacks/`, so an edit in a submodule is indexed
with the same flags the build uses.

### 11.6 Rebuild from scratch

```sh
xpm run clean --config <cfg> -C rtos/tests     # objects only
xpm run clear --config <cfg> -C rtos/tests     # everything except xpacks
```

A `clear` followed by `setup` is the reliable way out of a corrupted cache:

```sh
xpm run clear --config synthetic-posix-cmake-sys-debug -C rtos/tests
xpm run setup --config synthetic-posix-cmake-sys-debug -C rtos/tests
xpm run build --config synthetic-posix-cmake-sys-debug -C rtos/tests
```

To remove everything at once, including `node_modules`:

```sh
npm --prefix rtos/tests run deep-clean
# equivalent to: del-cli build node_modules xpacks package-json.json
```

---

## 12. Step 9 — Running the tests

### 12.1 CTest is the runner

Every platform registers its tests with CTest during the configuration step,
through `add_test()` (native) or `add_qemu_test()` (emulated). The action is the
same for all configurations:

```sh
xpm run test --config <cfg> -C rtos/tests
```

which is simply:

```sh
ctest -V --test-dir build/<cfg>
```

`ctest` finds `CTestTestfile.cmake` in the build folder, runs the executables in
their own working folder, and reports a summary.

### 12.2 The four test applications

| Test                      | Sources                      | What it proves                                                                                 |
| ------------------------- | ---------------------------- | ---------------------------------------------------------------------------------------------- |
| `rtos-apis-test`          | `sources/rtos-apis`          | that the RTOS APIs, C and C++, are present and work in simple cases; also exercises Chan FATFS |
| `unit-test`               | `sources/unit`               | the functional unit tests: threads, memory, C API                                              |
| `mutex-stress-test`       | `sources/mutex-stress`       | mutex behaviour under stress                                                                   |
| `cmsis-os-validator-test` | `sources/cmsis-os-validator` | the Arm CMSIS-RTOS validation suite (60 cases)                                                 |

They are enabled or disabled in `rtos/tests/cmake/project-definitions.cmake`:

```cmake
set (XPACK_ENABLE_RTOS_APIS_TEST true)
set (XPACK_ENABLE_UNIT_TEST true)
set (XPACK_ENABLE_MUTEX_STRESS_TEST true)
set (XPACK_ENABLE_CMSIS_OS_VALIDATOR_TEST true)
```

Disabling one removes its library, its executable, and its `add_test()`
registration in all platforms at once, because `artefacts.cmake` guards each
block with the same variable.

Each test application also provides its own configuration header,
`include/cmsis-plus/os-app-config.h`, which the platform selects with
`OS_USE_OS_APP_CONFIG_H`. This is how the same sources are built with different
feature sets on different platforms.

### 12.3 Run everything, or one thing

```sh
# the whole configuration, verbose, through the action
xpm run test --config synthetic-posix-cmake-sys-debug -C rtos/tests

# the same, filtered to one test (the test action is a single command)
xpm run test --config synthetic-posix-cmake-sys-debug -C rtos/tests \
  -- -R unit-test

# or work in the build folder and call CTest directly
cd rtos/tests/build/synthetic-posix-cmake-sys-debug
../../xpacks/.bin/ctest -V -R unit-test

# stop at the first failure
../../xpacks/.bin/ctest --stop-on-failure

# show the output only for the failures
../../xpacks/.bin/ctest --output-on-failure

# repeat until it fails (useful for race conditions)
../../xpacks/.bin/ctest --repeat until-fail:20 -R mutex-stress-test

# list the tests without running them
../../xpacks/.bin/ctest -N
```

Prefer the `xpm run` form when the test needs a tool from the configuration
(QEMU, OpenOCD, the cross compiler): `xpm` puts `build/<cfg>/xpacks/.bin` first
in `PATH`, and a bare `ctest` does not (Section 12.5).

### 12.4 What the native test actually does

`synthetic-posix` builds ordinary executables and runs them as processes.
Nothing is emulated, the RTOS threads are user-space contexts provided by
`libucontext`, and the trace output goes to `stdout`
(`OS_USE_TRACE_POSIX_STDOUT`). A native run is therefore fast (about 2 to 40
seconds per executable) and debuggable with the normal tools.

```console
$ ctest -V --test-dir build/synthetic-posix-cmake-sys-debug
test 1
    Start 1: rtos-apis-test
1: Test command: /…/build/synthetic-posix-cmake-sys-debug/rtos-apis-test
1: Working Directory: /…/build/synthetic-posix-cmake-sys-debug
1: Test timeout computed to be: 10000000
1: Device '/dev/mc' linked
...
1/4 Test #1: rtos-apis-test ...................   Passed    7.10 sec
2/4 Test #2: unit-test ........................   Passed    2.21 sec
3/4 Test #3: mutex-stress-test ................   Passed   35.01 sec
4/4 Test #4: cmsis-os-validator-test ..........   Passed    3.37 sec

100% tests passed, 0 tests failed out of 4

Total Test time (real) =  47.69 sec
```

Run an executable by hand when a test fails:

```sh
cd rtos/tests/build/synthetic-posix-cmake-sys-debug
./unit-test
echo "exit status: $?"
```

The exit status of the test is the exit status of `os_main()`, which is set by
the test itself, so `echo $?` after a manual run is meaningful.

### 12.5 What a QEMU test does

For a cross platform, `add_qemu_test()` assembles the whole QEMU command line
during configuration:

```cmake
function (add_qemu_test)
  cmake_parse_arguments (PARSE_ARGV 0 arg "" "NAME" "COMMAND")
  list (GET arg_COMMAND 0 elf_name)

  set (semihosting_config "enable=on,target=native")
  foreach (a IN LISTS arg_COMMAND)
    string (APPEND semihosting_config ",arg=${a}")
  endforeach ()

  add_test (
    NAME "${arg_NAME}"
    COMMAND
      ${XPACK_QEMU_BINARY}${extension} ${XPACK_QEMU_MACHINE_ARGS} --kernel
      "${elf_name}.elf" ${XPACK_QEMU_EXTRA_ARGS} --semihosting-config
      "${semihosting_config}" -D ${arg_NAME}-qemu.log
  )
endfunction ()
```

with the platform specific variables, for example
`platforms/qemu-cortex-m7f/cmake/artefacts.cmake`:

```cmake
set (XPACK_QEMU_BINARY "qemu-system-arm")
set (XPACK_QEMU_MACHINE_ARGS --machine mps2-an500 --cpu cortex-m7)
set (XPACK_QEMU_EXTRA_ARGS --nographic -d unimp,guest_errors)
```

The resulting command, for `unit-test` on the M7F platform, is:

```sh
qemu-system-arm --machine mps2-an500 --cpu cortex-m7 --nographic \
  -d unimp,guest_errors --kernel unit-test.elf \
  --semihosting-config enable=on,target=native,arg=unit-test \
  -D unit-test-qemu.log
```

Semihosting is what makes this work: the guest code calls into the debugger
interface for `write`, for `exit`, and for the heap information, and QEMU serves
those calls on the host. The test output therefore appears on the host terminal,
and the exit status reaches CTest. The `-D` option writes the QEMU log
(unimplemented accesses and guest errors) to `unit-test-qemu.log` in the build
folder.

The platforms:

| Platform          | QEMU machine | `-cpu`       | Compile flags                                     | Linker script       |
| ----------------- | ------------ | ------------ | ------------------------------------------------- | ------------------- |
| `qemu-cortex-m0`  | `mps2-an385` | `cortex-m3`  | `-mcpu=cortex-m0 -mthumb -mfloat-abi=soft`        | `mem-mps2-an385.ld` |
| `qemu-cortex-m3`  | `mps2-an385` | `cortex-m3`  | `-mcpu=cortex-m3 -mthumb -mfloat-abi=soft`        | `mem-mps2-an385.ld` |
| `qemu-cortex-m4f` | `mps2-an386` | `cortex-m4`  | `-mcpu=cortex-m4 -mthumb -mfloat-abi=hard`        | `mem-mps2-an386.ld` |
| `qemu-cortex-m7f` | `mps2-an500` | `cortex-m7`  | `-mcpu=cortex-m7 -mthumb -mfloat-abi=hard`        | `mem-mps2-an500.ld` |
| `qemu-cortex-m33` | `mps2-an505` | `cortex-m33` | `-mcpu=cortex-m33+nodsp -mthumb -mfloat-abi=soft` | `mem-mps2-an505.ld` |

Note the deliberate quirk of `qemu-cortex-m0`: the code is compiled for
Cortex-M0 (Armv6-M) but executed on the `mps2-an385` machine, whose CPU is a
Cortex-M3. QEMU runs the Armv6-M instructions without complaint, which is
exactly what is wanted: the M0 code path is exercised on the only ARMv6-M
capable machine available.

### 12.5.1 Which QEMU runs: the `PATH` trap

`add_test()` registers the command as the **unqualified** name
`qemu-system-arm`. CTest resolves it through `PATH` at run time, so the binary
that executes depends on how the test is launched.

Through the action, `xpm` puts `build/<cfg>/xpacks/.bin` first in `PATH`, and
the xPack QEMU of that configuration is used:

```console
$ xpm run test --config qemu-cortex-m0-cmake-gcc-debug -C rtos/tests -- -R unit-test
2: Test command: /…/build/qemu-cortex-m0-cmake-gcc-debug/xpacks/.bin/qemu-system-arm "--machine" "mps2-an385" "--cpu" "cortex-m3" …
1/1 Test #2: unit-test ........................   Passed    1.52 sec
100% tests passed, 0 tests failed out of 1
```

From a plain shell in the build folder, the **system** QEMU is used instead:

```console
$ cd rtos/tests/build/qemu-cortex-m0-cmake-gcc-debug
$ ../../xpacks/.bin/ctest -V -R unit-test
2: Test command: /usr/bin/qemu-system-arm "--machine" "mps2-an385" …
1/1 Test #2: unit-test ........................   Passed    1.57 sec
```

Both runs passed (unit-test, 1.5 seconds, on xPack QEMU 9.2.4 and on system QEMU
11.1.3). The difference matters when a test fails: always say which QEMU was
used.

To run one test by hand and see the guest output without the CTest prefix:

```sh
cd rtos/tests/build/qemu-cortex-m0-cmake-gcc-debug
./xpacks/.bin/qemu-system-arm --machine mps2-an385 --cpu cortex-m3 \
  --nographic -d unimp,guest_errors --kernel unit-test.elf \
  --semihosting-config enable=on,target=native,arg=unit-test
```

The declared QEMU is a configuration-level dependency, so
`build/<cfg>/xpacks/.bin/qemu-system-arm` exists as soon as
`xpm install --config <cfg>` has run;
`build/<cfg>/xpacks/@xpack-dev-tools/qemu-arm` is the package it comes from.

### 12.6 Debug a QEMU test under GDB

Start QEMU as a GDB server and connect with the cross GDB, both from the build
folder:

```sh
# terminal 1
cd rtos/tests/build/qemu-cortex-m7f-cmake-gcc-debug
./xpacks/.bin/qemu-system-arm --machine mps2-an500 --cpu cortex-m7 \
  --nographic --kernel unit-test.elf -s -S

# terminal 2
cd rtos/tests/build/qemu-cortex-m7f-cmake-gcc-debug
./xpacks/.bin/arm-none-eabi-gdb unit-test.elf
(gdb) target remote :1234
(gdb) break os_main
(gdb) continue
```

The `-s` and `-S` options open the GDB stub and stop before the first
instruction. The same recipe works for a physical board with OpenOCD in place of
QEMU; the OpenOCD binary is likewise in `xpacks/.bin/` of a board configuration.

### 12.7 Physical boards

The `nucleo-*` and `raspberrypi-pico` platforms build real firmware and run it
through OpenOCD and semihosting, on hardware that must be connected and powered.
The build is identical to the QEMU build; only the runner differs.

For a board, `add_test()` registers an OpenOCD command instead of QEMU. This is
the whole registration of `rtos-apis-test` on the NUCLEO-F411RE:

```cmake
add_test (
  NAME "rtos-apis-test"
  COMMAND
    openocd${extension}
    -c "gdb port disabled" -c "tcl port disabled" -c "telnet port disabled"
    -f interface/stlink-dap.cfg -f target/stm32f4x.cfg -c
    "program rtos-apis-test.elf verify" -c "arm semihosting enable" -c
    "arm semihosting_cmdline rtos-apis-test" -c "reset"
)
```

In words: disable the debug, TCL, and telnet ports; use the ST-LINK interface
and the STM32F4 target description; flash the ELF and verify it; enable
semihosting; pass the test name as the semihosting command line, which becomes
`argv[0]`; reset the board and let it run. The test output comes back over
semihosting, exactly as it does with QEMU, and the exit status reaches CTest.

```sh
xpm run install-boards -C rtos/tests
xpm run build-boards   -C rtos/tests
xpm run test-nucleo-f411re-cmake-gcc -C rtos/tests
```

Before running these, confirm that the board is connected and powered. Nothing
in the toolchain can verify that, and the failure mode (a timeout or a "target
not found" from OpenOCD) is not self-explanatory.

Board configurations defined in `rtos/tests/package.json`:

| Configuration                  | Board             | Vector file   | Short name     |
| ------------------------------ | ----------------- | ------------- | -------------- |
| `nucleo-f411re-cmake-gcc-*`    | NUCLEO-F411RE     | `stm32f411xe` | `nf4d`, `nf4r` |
| `nucleo-f767zi-cmake-gcc-*`    | NUCLEO-F767ZI     | `stm32f767xx` | `nf7d`, `nf7r` |
| `nucleo-h745zi-cmake-gcc-*`    | NUCLEO-H745ZI     | —             | `nh7d`, `nh7r` |
| `raspberrypi-pico-cmake-gcc-*` | Raspberry Pi Pico | —             | `rpd`, `rpr`   |

The `nucleo-*` debug configurations also install `@xpack-segger/rtt` and
`@xpack-segger/system-view`, and link them, so that the trace can be captured
with the J-Link tools.

### 12.8 Choose which tests to run

The RTOS project defines the policy (see `rtos/.claude/skills/project.md`):

| Change                                                                   | Test to run                                              |
| ------------------------------------------------------------------------ | -------------------------------------------------------- |
| a comment or a local fix                                                 | `xpm run test -C rtos/tests` (native, system compiler)   |
| a routine change to the portable code                                    | `xpm run test-synthetic-posix-cmake-clang -C rtos/tests` |
| scheduler, synchronisation, clocks, startup, C API, or the port contract | `xpm run test-selected -C rtos/tests`                    |
| a wide change                                                            | `xpm run test-latest -C rtos/tests`                      |
| only the Cortex-M port                                                   | the `qemu-cortex-*` tests                                |
| only the POSIX port                                                      | the `synthetic-posix-*` tests                            |

The actions behind them:

```console
$ xpm run --dry-run test-selected -C rtos/tests
> xpm run test-synthetic-posix-cmake-gcc
> xpm run test-synthetic-posix-cmake-clang
> xpm run test-qemu-cortex-m0-cmake-gcc
> xpm run test-qemu-cortex-m7f-cmake-gcc
> xpm run test-qemu-cortex-m33-cmake-gcc
```

Each of these runs **both** the debug and the release configuration of the
platform, and each configuration needs its `install` to have run first (the
`install-selected` action does that for the whole set).

### 12.9 A script that runs one configuration end to end

```bash
#!/usr/bin/env bash
# Configure, build, and test one configuration, from a clean folder.
set -euo pipefail

config="${1:?usage: run-one-config.sh <configuration> [tests-folder]}"
tests_path="${2:-rtos/tests}"

cd "${tests_path}"

echo "== install: ${config}"
xpm install --config "${config}"

echo "== clear: ${config}"
xpm run clear --config "${config}" --ignore-errors || true

echo "== setup: ${config}"
xpm run setup --config "${config}"

echo "== build: ${config}"
xpm run build --config "${config}"

echo "== test: ${config}"
xpm run test --config "${config}"
```

Usage:

```sh
./run-one-config.sh synthetic-posix-cmake-sys-debug
./run-one-config.sh qemu-cortex-m33-cmake-gcc-debug
```

---

## 13. Step 10 — Continuous integration

Each submodule has its own workflows; the suite has none. The RTOS workflows are
the ones that exercise this whole chain.

| Workflow  | File                                  | Trigger      | What it runs                                                     |
| --------- | ------------------------------------- | ------------ | ---------------------------------------------------------------- |
| PR tests  | `rtos/.github/workflows/test-pr.yml`  | pull request | `xpm run install-all -C tests`, then `xpm run test-all -C tests` |
| CI tests  | `rtos/.github/workflows/test-ci.yml`  | push         | `xpm run install-ci -C tests`, then `xpm run test-ci -C tests`   |
| All tests | `rtos/.github/workflows/test-all.yml` | manual       | `xpm run install-all -C tests`, then `xpm run test-all -C tests` |

The steps of the PR workflow, reduced to their essence:

```yaml
- name: Satisfy project dependencies
  run: |
    npm ci
    npm --prefix tests ci
    xpm install -C tests

- name: Satisfy platforms dependencies
  run: xpm run install-all -C tests

- name: Run platforms tests
  run: xpm run test-all -C tests
  env:
    CI: true
```

The runners are chosen per workflow: the PR and CI workflows use five
(`ubuntu-26.04`, `ubuntu-26.04-arm`, `macos-26-intel`, `macos-26`, and
`windows-2025`), and the manual "all tests" workflow uses twelve (six Ubuntu,
four macOS, two Windows). All of them pin Node.js 24 and `xpm` 0.23.2.

In the SMP fork, the suite has its own workflows (`.github/workflows/`), which
run on GNU/Linux (x64 and Arm) and on macOS (Intel and Arm). The macOS jobs are
non-blocking (`continue-on-error`), because the native SMP tests still fail on
macOS (see `MACOS-NATIVE-TESTS.md`).

Two details are worth copying into local practice:

- the workflows **delete the download cache** before installing
  (`~/.cache/xPacks` on GNU/Linux, `~/Library/Caches/xPacks` on macOS,
  `%LOCALAPPDATA%\Caches\xPacks` on Windows), so that a broken or partial cache
  cannot mask a packaging problem;
- they use `npm ci`, not `npm install`, so the JavaScript helpers are exactly
  the locked versions.

Running the same sequence locally, before pushing. The exact CI equivalent is
`install-all` followed by `test-all`, which takes hours; the `selected` set is
the usual compromise:

```sh
npm ci
npm --prefix rtos/tests ci
xpm install -C rtos/tests
xpm run install-selected -C rtos/tests
xpm run test-selected -C rtos/tests
```

`xpm run test-selected` takes tens of minutes; run it in the background when the
tool timeout is shorter than the run.

---

## 14. Cheat sheet

### 14.1 One-time setup

```sh
git clone --recurse-submodules https://github.com/micro-os-plus/micro-os-plus-iii-suite.git
cd micro-os-plus-iii-suite
npm install
npm --prefix rtos/tests install
xpm run install -C rtos/tests
xpm link -C targets/architectures/synthetic-posix
xpm link -C targets/architectures/cortexm
```

### 14.2 Daily work

| Goal                                            | Command                                                           |
| ----------------------------------------------- | ----------------------------------------------------------------- |
| native tests, system compiler                   | `xpm run test -C rtos/tests`                                      |
| native tests, clang                             | `xpm run test-synthetic-posix-cmake-clang -C rtos/tests`          |
| selected set (native clang + QEMU M0, M7F, M33) | `xpm run test-selected -C rtos/tests`                             |
| every platform, latest toolchains               | `xpm run test-latest -C rtos/tests`                               |
| everything, all versions                        | `xpm run test-all -C rtos/tests`                                  |
| one configuration                               | `xpm run test --config <cfg> -C rtos/tests`                       |
| one test                                        | `ctest -V -R unit-test` (in the build folder)                     |
| rebuild one configuration                       | `xpm run build --config <cfg> -C rtos/tests`                      |
| regenerate the CMake files                      | `xpm run xcdl-export -C rtos` then `xpm run cmake-format -C rtos` |
| see what an action would do                     | `xpm run --dry-run <action> -C rtos/tests`                        |
| list actions                                    | `xpm run -C rtos/tests`                                           |
| list configurations                             | `xpm run --dry-run install-all -C rtos/tests`                     |

### 14.3 Files that must not be edited by hand

| File                                  | Generated from                  | Regenerate with                                                          |
| ------------------------------------- | ------------------------------- | ------------------------------------------------------------------------ |
| `rtos/CMakeLists.txt`                 | `rtos/xcdl-package.jsonc`       | `xpm run xcdl-export -C rtos`, then `xpm run cmake-format -C rtos`       |
| `rtos/meson.build`                    | `rtos/xcdl-package.jsonc`       | same                                                                     |
| `rtos/tests/sources/*/CMakeLists.txt` | `xcdl-test.jsonc`               | `xpm run xcdl-export -C rtos/tests`, then `xpm run cmake-format -C rtos` |
| `rtos/tests/sources/*/meson.build`    | `xcdl-test.jsonc`               | same                                                                     |
| `rtos/tests/CMakeLists.txt`           | build-helper templates          | `npm run generate-tests-commons`                                         |
| `rtos/tests/cmake/*.cmake`            | build-helper templates          | same                                                                     |
| `CLAUDE.md`, `.github/skills/**`      | `npm-packages-helper` templates | `npm run generate-top-commons`                                           |

---

## 15. Troubleshooting

| Symptom                                                     | Cause                                                         | Fix                                                                                   |
| ----------------------------------------------------------- | ------------------------------------------------------------- | ------------------------------------------------------------------------------------- |
| `CMake Error: … micro-os-plus-build-helper.cmake` not found | `node_modules` missing in `rtos/tests`                        | `npm --prefix rtos/tests install`                                                     |
| `Cannot find module 'glob'` during `setup`                  | same                                                          | same                                                                                  |
| `Missing …/xpacks/@micro-os-plus/…/CMakeLists.txt`          | the configuration was never installed                         | `xpm install --config <cfg> -C rtos/tests`                                            |
| The build compiles an old version of the port               | the configuration points at the store, not the working tree   | `xpm link -C targets/…` then `xpm run link-dependencies --config <cfg> -C rtos/tests` |
| `xpm link` worked, but nothing changed                      | the link was registered globally but not in that build folder | run `link-dependencies` for that configuration                                        |
| `ninja: no work to do` after editing a port file            | the link points into a different tree than the edited one     | check with `readlink -f` (Appendix B)                                                 |
| `qemu-system-arm: command not found`                        | QEMU was not installed for that configuration                 | `xpm install --config <cfg> -C rtos/tests`                                            |
| `qemu-system-arm: … could not load kernel`                  | the configuration was not built                               | `xpm run build --config <cfg> -C rtos/tests`                                          |
| A QEMU test hangs                                           | semihosting output blocked, or an infinite loop in the test   | inspect `<test>-qemu.log`, run the same command by hand                               |
| `arm-none-eabi-gcc: not found`                              | the toolchain was not installed for that configuration        | `xpm install --config <cfg> -C rtos/tests`                                            |
| CMake reports two different compilers for one build folder  | a toolchain file was added to an existing folder              | `xpm run clear --config <cfg> -C rtos/tests`, then `setup`                            |
| `xpm run` says the action does not exist                    | the action name is generated (matrix) or misspelt             | `xpm run` lists the real names                                                        |
| The generated `CMakeLists.txt` lost an edit                 | it is generated                                               | edit `xcdl-package.jsonc` and re-export                                               |
| `xpm run cmake-format` fails with a Node.js stack trace     | `cmakelang` is not installed                                  | `pip3 install --user cmakelang pyyaml`                                                |
| A formatting-only diff after `xcdl-export`                  | `cmake-format` did not run                                    | run `xpm run cmake-format -C rtos`                                                    |
| `xpm install --dry-run --config` says "not an xpm package"  | quirk of the dry-run path with the CMSIS core                 | run the same command without `--dry-run` (Section 16, item 9)                         |
| A QEMU test uses a different QEMU than the xPack one        | `ctest` was started from a plain shell, not through `xpm`     | use `xpm run test`, or put `build/<cfg>/xpacks/.bin` first in `PATH`                  |
| The submodule is on a detached head                         | that is what `git submodule update` does                      | `git -C rtos switch xpack-development` before committing                              |
| Build folder paths are too long on Windows                  | `shortConfigurationName` missing                              | set a short value in the configuration                                                |

---

## 16. Known inconsistencies

Facts found in the tree at the date of this document, which a reader will
otherwise discover the hard way:

1. `rtos/tests/package.json` declares `configs-boards` as `nucleo-f411re`,
   `nucleo-f767zi`, and `nucleo-h533re`, but the build configurations defined
   below are for `nucleo-f411re`, `nucleo-f767zi`, and **`nucleo-h745zi`**, and
   `platforms/` contains `nucleo-h745zi`. The `install-boards`, `build-boards`,
   and `clear-boards` actions therefore reference `nucleo-h533re-cmake-gcc-*`,
   which does not exist. The explicit per-board actions
   (`test-nucleo-h745zi-cmake-gcc`, and so on) do work. **Fixed locally on
   2026-12-02** (not committed in `rtos`): `configs-boards` names
   `nucleo-h745zi`, and `check-groups.sh` (Appendix B.9) reports
   `install-boards 6 configurations, 0 undefined`.
2. The `convert-vectors` action refers to
   `platforms/nucleo-f411re-cubemx/device-stm32f411re/…` and similar paths under
   `*-cubemx` folders that do not exist; the CubeMX files live inside
   `platforms/nucleo-f411re/stm32f411cubemx/`. The action is stale.
3. `rtos/.claude/skills/project.md` names the action `link-deps`; the action in
   `package.json` is `link-dependencies`.
4. `rtos/.claude/skills/project.md` mentions `test-nucleo-h743zi-cmake`; the
   defined action and configuration are `nucleo-h745zi`.
5. `rtos/tests/README.md` lists `nucleo-f767zi`, `nucleo-f743zi`, and
   `raspberrypi-pico` as platforms; the folder contains `nucleo-f411re`,
   `nucleo-f767zi`, `nucleo-h745zi`, and `raspberrypi-pico`.
6. The `meson` builder appears in the generated action names
   (`test-latest-meson`, `test-all-meson`), but `properties.builders` contains
   only `cmake`; the Meson configurations are not generated, and the header of
   `rtos/meson.build` describes Meson as a proof of concept.
7. The POSIX port is declared under the nickname `@micro-os-plus/posix-arch` in
   `dependencies-releases` and in the `synthetic-posix-dependencies`
   configuration, while the real package name, used by the `link-dependencies`
   action, is `@micro-os-plus/micro-os-plus-iii-posix-arch`. `xpm` resolves the
   GitHub repository and installs the real name, so both spellings work, but a
   search for one string will not find the other.
8. The QEMU matrix template inherits the **unversioned**
   `cross-arm-none-eabi-gcc-dependencies`, so every
   `qemu-cortex-<variant>-cmake-gcc<NN>-*` configuration installs the latest
   `arm-none-eabi-gcc`, whatever the name says. Verified:
   `xpm install --dry-run --config qemu-cortex-m0-cmake-gcc11-debug` resolves
   `@xpack-dev-tools/arm-none-eabi-gcc@15.2.1-1.1.1`. The native matrix is
   correct, and `synthetic-posix-cmake-gcc11-debug` really resolves to
   `gcc@11.5.0-2.1`. Consequence: the 50 QEMU configurations exercise one ARM
   compiler, not five.
9. `xpm install --dry-run --config <cfg>` fails with exit code 3 and
   `error: @xpack-3rd-party/arm-cmsis-core@5.4.0-7 is not an xpm package, use npm to install it`
   for the configurations that depend on the CMSIS core (both `xpm` 0.23.2 and
   0.23.3), while the **real** install of the same configuration succeeds. Use
   `--dry-run` for planning, and do not treat this error as a blocker: run the
   command without `--dry-run`.
10. `rtos/tests/cmake/global-definitions.cmake` and
    `rtos/tests/cmake/common-options.cmake` are included by nothing; they are
    superseded by `project-definitions.cmake` and `common-options-library.cmake`
    and should be removed.
11. Three dependencies and two CMake helpers are declared but never used: `json`
    (suite and tests), `tap-parser` (tests), `xpack_display_relative_paths()`
    and `_xpack_parse_package_json_semver()` (build-helper). They are harmless,
    but they make a dependency review harder than it needs to be.

---

## 17. Appendix A — Captured sessions

Two sessions are recorded here. The first, on 2026-11-29, produced the results
quoted in the body of this document. The second, on 2026-11-30, re-ran the same
tests on the same machine and the same build folders, to check that the results
are reproducible, and collected the additional facts of A.7 to A.9. Output is
abridged where it is long and repetitive.

### A.1 Versions

```console
$ node --version
v24.22.2
$ npm --version
11.19.1
$ xpm --version
0.23.3
$ c++ --version | head -1
c++ (GCC) 16.2.1 20260810

# the CMake used by the builds is the xPack one, not the system one
$ rtos/tests/xpacks/.bin/cmake --version | head -1
cmake version 3.26.5

$ cmake --version | head -1          # the system one, not used
cmake version 4.5.0

$ rtos/tests/xpacks/.bin/ninja --version
1.11.1

# the formatter needed by Sections 9.3 to 9.5 is NOT installed here
$ command -v cmake-format || echo missing
missing
$ python3 -m pip --version
/usr/bin/python3: No module named pip
```

The last two lines matter: on this machine neither `cmake-format` nor `pip` is
installed, so the regeneration checks of Section 9.5 and Appendix B.5 cannot be
run as written. See Chapter 24, Step 0.

### A.2 JavaScript tooling

```console
$ npm --prefix rtos/tests install
added 49 packages, and audited 50 packages in 1s
19 packages are looking for funding
found 0 vulnerabilities
```

### A.3 Install

```console
$ xpm run install -C rtos/tests
> xpm install
tests...
+ @xpack-dev-tools/cmake@3.26.5-1.1
+ @xpack-dev-tools/ninja-build@1.11.1-3.1
+ github:xpack-3rd-party/arm-cmsis-rtos-validator-xpack#v1.0.0-5: @xpack-3rd-party/arm-cmsis-rtos-validator@1.0.0-5
+ github:xpack-3rd-party/chan-fatfs-xpack#v0.13.1-6: @xpack-3rd-party/chan-fatfs@0.13.1-6
> xpm install --config synthetic-posix-cmake-sys-debug
> xpm install --config synthetic-posix-cmake-sys-release
```

### A.4 Test, debug and release

```console
$ xpm run test -C rtos/tests
> xpm run test-synthetic-posix-cmake-sys
> xpm run setup --config synthetic-posix-cmake-sys-debug
> cmake -S . -B build/synthetic-posix-cmake-sys-debug -G Ninja …
> xpm run build --config synthetic-posix-cmake-sys-debug
> cmake --build build/synthetic-posix-cmake-sys-debug
[1/317] Building CXX object CMakeFiles/rtos-apis-test.dir/…/rtos/src/diag/trace-segger-rtt.cpp.o
…
> xpm run test --config synthetic-posix-cmake-sys-debug
> ctest -V --test-dir build/synthetic-posix-cmake-sys-debug
1/4 Test #1: rtos-apis-test ...................   Passed    7.10 sec
2/4 Test #2: unit-test ........................   Passed    2.21 sec
3/4 Test #3: mutex-stress-test ................   Passed   35.01 sec
4/4 Test #4: cmsis-os-validator-test ..........   Passed    3.37 sec
100% tests passed, 0 tests failed out of 4
Total Test time (real) =  47.69 sec
> xpm run setup --config synthetic-posix-cmake-sys-release
…
100% tests passed, 0 tests failed out of 4
Total Test time (real) =  55.67 sec
$ echo $?
0
```

The re-run of 2026-11-30 (`xpm run test --config <cfg>` for each, without
rebuilding) gave the same results:

| Test                      | debug, 11-29 | debug, 11-30 | release, 11-30 |
| ------------------------- | ------------ | ------------ | -------------- |
| `rtos-apis-test`          | 7.10 s       | 7.09 s       | 7.08 s         |
| `unit-test`               | 2.21 s       | 2.20 s       | 2.21 s         |
| `mutex-stress-test`       | 35.01 s      | 35.01 s      | 35.01 s        |
| `cmsis-os-validator-test` | 3.37 s       | 3.38 s       | 11.37 s        |
| total                     | 47.69 s      | 47.69 s      | 55.68 s        |

The times are almost constant because the tests are paced by the RTOS clock, not
by the CPU. The release `cmsis-os-validator-test` is the only test that is
noticeably slower; it was slower on 11-29 too (total 55.67 s).

### A.5 Link the working tree and re-run

```console
$ xpm link -C targets/architectures/synthetic-posix
@micro-os-plus/micro-os-plus-iii-posix-arch -> '/home/dan/TMP/micro-os-plus-iii-suite/targets/architectures/synthetic-posix'

$ xpm run link-dependencies --config synthetic-posix-cmake-sys-debug -C rtos/tests
> xpm link @micro-os-plus/micro-os-plus-iii-posix-arch --config synthetic-posix-cmake-sys-debug
@micro-os-plus/micro-os-plus-iii-posix-arch -> '/home/dan/TMP/micro-os-plus-iii-suite/targets/architectures/synthetic-posix'
> xpm link @xpack-3rd-party/libucontext --config synthetic-posix-cmake-sys-debug
@xpack-3rd-party/libucontext -> '/home/dan/TMP/micro-os-plus-iii-suite/3rd-party/libucontext/libucontext'

$ readlink -f rtos/tests/build/synthetic-posix-cmake-sys-debug/xpacks/@micro-os-plus/micro-os-plus-iii-posix-arch
/home/dan/TMP/micro-os-plus-iii-suite/targets/architectures/synthetic-posix

$ xpm run build --config synthetic-posix-cmake-sys-debug -C rtos/tests
> cmake --build build/synthetic-posix-cmake-sys-debug
ninja: no work to do.

$ xpm run test --config synthetic-posix-cmake-sys-debug -C rtos/tests
1/4 Test #1: rtos-apis-test ...................   Passed    7.09 sec
2/4 Test #2: unit-test ........................   Passed    2.21 sec
3/4 Test #3: mutex-stress-test ................   Passed   35.01 sec
4/4 Test #4: cmsis-os-validator-test ..........   Passed    3.37 sec
100% tests passed, 0 tests failed out of 4
Total Test time (real) =  47.69 sec
```

The `ninja: no work to do` line is the expected and correct result: the source
file names are unchanged (they still go through `xpacks/`), only the content
behind the symbolic link changed, and Ninja found identical timestamps. The
second run is the same four tests, now compiled from the working-tree port, and
it passes.

Only the debug configuration was linked. On 2026-11-30, `list-links.sh`
(Appendix B.3) still shows the release configuration on the released packages:

```console
== synthetic-posix-cmake-sys-debug
   linked @micro-os-plus/micro-os-plus-iii-posix-arch  -> …/micro-os-plus-iii-suite/targets/architectures/synthetic-posix
   linked @xpack-3rd-party/libucontext                 -> …/micro-os-plus-iii-suite/3rd-party/libucontext/libucontext
== synthetic-posix-cmake-sys-release
   store  @micro-os-plus/micro-os-plus-iii-posix-arch  -> ~/.local/xPacks/@micro-os-plus/micro-os-plus-iii-posix-arch/1.1.0
   store  @xpack-3rd-party/libucontext                 -> ~/.local/xPacks/@xpack-3rd-party/libucontext/1.2.0-7
```

So the debug and release runs of A.4 do **not** test the same port: one tests
the working tree, the other `v1.1.0`. This is the situation that Section 7.3
warns about, captured on a real machine.

### A.6 Cortex-M0 on QEMU

```console
$ xpm install --config qemu-cortex-m0-cmake-gcc-debug -C rtos/tests
+ @xpack-dev-tools/arm-none-eabi-gcc@15.2.1-1.1.1
+ @xpack-dev-tools/qemu-arm@9.2.4-1.1
+ github:micro-os-plus/micro-os-plus-iii-cortexm#v1.2.0
+ @xpack-3rd-party/arm-cmsis-core@5.4.0-7

$ xpm run setup --config qemu-cortex-m0-cmake-gcc-debug -C rtos/tests
> cmake -S . -B build/qemu-cortex-m0-cmake-gcc-debug -G Ninja … \
    -D CMAKE_TOOLCHAIN_FILE=$(pwd)/cmake/toolchains/arm-none-eabi-gcc.cmake

$ xpm run build --config qemu-cortex-m0-cmake-gcc-debug -C rtos/tests
> cmake --build build/qemu-cortex-m0-cmake-gcc-debug
…
   text    data     bss     dec     hex filename
 175172    2084   17492  194748   2f8bc …/cmsis-os-validator-test.elf

$ xpm run test --config qemu-cortex-m0-cmake-gcc-debug -C rtos/tests -- -R unit-test
> ctest -V --test-dir build/qemu-cortex-m0-cmake-gcc-debug -R unit-test
2: Test command: …/build/qemu-cortex-m0-cmake-gcc-debug/xpacks/.bin/qemu-system-arm "--machine" "mps2-an385" "--cpu" "cortex-m3" "--kernel" "unit-test.elf" "--nographic" "-d" "unimp,guest_errors" "--semihosting-config" "enable=on,target=native,arg=unit-test" "-D" "unit-test-qemu.log"
2: Hardware initialised
2: Main stack 0x207ff400-0x20800000
2: os_startup_initialize_free_store(0x2000140c,8380404)
…
2: Main thread stack: 2312/3996 bytes used
2: Interrupts stack: 1120/3072 bytes used
2: Hasta la Vista!
1/1 Test #2: unit-test ........................   Passed    1.52 sec
100% tests passed, 0 tests failed out of 1
```

The same test, launched with a plain `ctest` from the build folder, resolved
`qemu-system-arm` to `/usr/bin/qemu-system-arm` (version 11.1.3) instead of the
xPack one (9.2.4), and also passed in 1.57 seconds. The re-run of 2026-11-30,
through `xpm run`, used the xPack QEMU again and passed in 1.70 seconds.
`which-tools.sh` (Appendix B.10) shows the two resolutions side by side:

```console
$ which-tools.sh qemu-cortex-m0-cmake-gcc-debug rtos/tests
tool               under xpm run                                                  in a plain shell
cmake              rtos/tests/xpacks/.bin/cmake                                   /usr/bin/cmake
ctest              rtos/tests/xpacks/.bin/ctest                                   /usr/bin/ctest
ninja              rtos/tests/xpacks/.bin/ninja                                   /usr/bin/ninja
arm-none-eabi-gcc  rtos/tests/build/qemu-cortex-m0-cmake-gcc-debug/xpacks/.bin/…  ~/.local/xPacks/@xpack-dev-tools/arm-none-eabi-gcc/15.2.1-1.1.1/…
qemu-system-arm    rtos/tests/build/qemu-cortex-m0-cmake-gcc-debug/xpacks/.bin/…  /usr/bin/qemu-system-arm
```

Three of the five tools differ between the two ways of starting a test.

### A.7 What one build compiles

The numbers of Section 10.3, measured in the debug build folder:

```console
$ cd rtos/tests/build/synthetic-posix-cmake-sys-debug
$ python3 -c "import json; c = json.load(open('compile_commands.json')); \
    print(len(c), len({e['file'] for e in c}))"
313 106
```

| Quantity                                                           | Value | Where it comes from                                        |
| ------------------------------------------------------------------ | ----- | ---------------------------------------------------------- |
| compile commands                                                   | 313   | `compile_commands.json`                                    |
| distinct source files                                              | 106   | the same file, unique `file` entries                       |
| Ninja steps of a full build                                        | 317   | 313 objects plus 4 links (`[1/317]` in A.4)                |
| entries in the RTOS `sourceFiles`                                  | 63    | `rtos/xcdl-package.jsonc`: 61 compiled files and 2 headers |
| source entries of `micro-os-plus-iii-interface` in the `setup` log | 63    | `target-lists.sh` (Appendix B.11)                          |

The RTOS sources are compiled once per test executable, which is where most of
the difference between 313 and 106 comes from (Section 10.3).

### A.8 The groups of configurations, as `xpm` expands them

`check-groups.sh` (Appendix B.9) expands each `install-*` action and asks `xpm`
whether each configuration it names exists:

```console
$ check-groups.sh rtos/tests
install              2 configurations, 0 undefined
install-selected    10 configurations, 0 undefined
install-ci          10 configurations, 0 undefined
install-latest      14 configurations, 0 undefined
install-all         72 configurations, 0 undefined
error: install-boards: 'nucleo-h533re-cmake-gcc-debug' is not a defined configuration
error: install-boards: 'nucleo-h533re-cmake-gcc-release' is not a defined configuration
install-boards       6 configurations, 2 undefined
```

This is Chapter 16, item 1, found by a script instead of by reading. After the
local fix of 2026-12-02 (`configs-boards` names `nucleo-h745zi`) the same run
ends with `install-boards 6 configurations, 0 undefined`. It also shows that
`install-selected` and `install-ci` contain exactly ten configurations each,
without the two `sys` ones (Section 8.2). The run takes about 13 seconds.

### A.9 The machine-wide links

`list-global-links.sh` (Appendix B.7) lists the `.link` entries of the xPacks
store, which `xpm link` creates and which apply to every project on the machine
(Section 7.2):

```console
$ list-global-links.sh
@micro-os-plus/micro-os-plus-iii                  -> ~/TMP/micro-os-plus-iii-suite/rtos
@micro-os-plus/micro-os-plus-iii-aarch32          -> ~/TMP/micro-os-plus-iii-suite/targets/architectures/aarch32
@micro-os-plus/micro-os-plus-iii-aarch64          -> ~/TMP/micro-os-plus-iii-suite/targets/architectures/aarch64
@micro-os-plus/micro-os-plus-iii-cortexm          -> ~/TMP/micro-os-plus-iii-suite/targets/architectures/cortexm
@micro-os-plus/micro-os-plus-iii-posix-arch       -> ~/TMP/micro-os-plus-iii-suite/targets/architectures/synthetic-posix
@micro-os-plus/micro-os-plus-iii-riscv            -> ~/TMP/micro-os-plus-iii-suite/targets/architectures/riscv
@micro-os-plus/micro-os-plus-iii-devices-bcm283x  -> ~/Desktop/…/common/micro-os-plus-iii-devices-bcm283x
@micro-os-plus/micro-os-plus-iii-devices-rk3506   -> ~/Desktop/…/aarch32/micro-os-plus-iii-devices-rk3506
@micro-os-plus/micro-os-plus-iii-devices-rp2xxx   -> ~/Desktop/…/cortexm/micro-os-plus-iii-devices-rp2xxx
@micro-os-plus/micro-os-plus-iii-devices-stm32f4  -> ~/Desktop/…/cortexm/micro-os-plus-iii-devices-stm32f4
@micro-os-plus/micro-os-plus-iii-devices-storage  -> ~/Desktop/…/common/micro-os-plus-iii-devices-storage
@xpack-3rd-party/arm-cmsis-core                   -> ~/TMP/micro-os-plus-iii-suite/3rd-party/arm/arm-cmsis-core
@xpack-3rd-party/arm-cmsis-rtos-validator         -> ~/TMP/micro-os-plus-iii-suite/3rd-party/arm/arm-cmsis-rtos-validator
@xpack-3rd-party/chan-fatfs                       -> ~/TMP/micro-os-plus-iii-suite/3rd-party/chan/chan-fatfs
@xpack-3rd-party/libucontext                      -> ~/TMP/micro-os-plus-iii-suite/3rd-party/libucontext/libucontext
@xpack-segger/rtt                                 -> ~/TMP/micro-os-plus-iii-suite/3rd-party/segger/segger-rtt
@xpack-segger/system-view                         -> ~/TMP/micro-os-plus-iii-suite/3rd-party/segger/segger-system-view
```

Every package of the suite is linked machine-wide to this checkout (the result
of `xpm run xpm-link-submodules`), and five device packages are linked to an
unrelated checkout under `~/Desktop`. `check-links.sh` (Appendix B.8) passes in
this checkout, and fails, as it should, when one of these links is made to point
elsewhere.

### A.10 Repeating this verification

The facts of this appendix can be re-collected at any time with the scripts of
Appendix B, from the suite root, in a few minutes plus the test time:

```sh
verify-submodules.sh                                  # B.1
list-xpacks.sh rtos/tests                             # B.2
list-links.sh rtos/tests                              # B.3
list-global-links.sh                                  # B.7
check-links.sh .                                      # B.8
check-groups.sh rtos/tests                            # B.9
which-tools.sh qemu-cortex-m0-cmake-gcc-debug rtos/tests   # B.10
xpm run test --config synthetic-posix-cmake-sys-debug -C rtos/tests
xpm run test --config synthetic-posix-cmake-sys-release -C rtos/tests
xpm run test --config qemu-cortex-m0-cmake-gcc-debug -C rtos/tests -- -R unit-test
```

---

## 18. Appendix B — Helper scripts

The scripts referenced in this document, collected in one place. Save them in
any folder on the `PATH`, make them executable with `chmod +x`, and run them
from the suite root unless the table says otherwise. None of them changes a
file, except where the table says so.

| Script                   | Section | Purpose                                                   | Changes files                          | Checked on 2026-11-30                   |
| ------------------------ | ------- | --------------------------------------------------------- | -------------------------------------- | --------------------------------------- |
| `verify-submodules.sh`   | 4.4     | state of every submodule                                  | no                                     | run, correct output                     |
| `list-xpacks.sh`         | 6.4     | installed packages, per build folder                      | no                                     | run, corrected (see B.2)                |
| `list-links.sh`          | 7.4     | where each dependency resolves: store or working tree     | no                                     | run, corrected (see B.3)                |
| `check-generated.sh`     | 9.5     | generated files of one project are up to date             | yes: regenerates, then checks the diff | syntax only: needs `cmake-format` (A.1) |
| `run-one-config.sh`      | 12.9    | install, clear, configure, build, test one configuration  | yes: clears the build folder           | syntax only                             |
| `check-generated-all.sh` | B.5     | generated files of the whole `rtos` repository            | yes, as `check-generated.sh`           | syntax only: needs `cmake-format`       |
| `run-tests-in-loop.sh`   | B.6     | repeat a configuration until it fails                     | no                                     | syntax only                             |
| `list-global-links.sh`   | B.7     | the machine-wide `.link` entries of the xPacks store      | no                                     | run (A.9)                               |
| `check-links.sh`         | B.8     | fail when a link points outside this checkout             | no                                     | run, passing and failing case           |
| `check-groups.sh`        | B.9     | every configuration named by a group exists               | no                                     | run (A.8)                               |
| `which-tools.sh`         | B.10    | which tools a configuration uses, under `xpm` and without | no                                     | run (A.6)                               |
| `target-lists.sh`        | B.11    | per-target sources, include folders, definitions          | no (re-runs `setup`)                   | run twice, identical output             |

"Syntax only" means `bash -n` found no error, and the script was not executed.

### B.1 `verify-submodules.sh`

See Section 4.4. Prints, for every submodule, `ok` or the status mark, the
branch (or `(detached)`), whether the tree is clean, and the recorded and
checked-out commits. Output on 2026-11-30, first entries:

```console
ok         3rd-party/arm/arm-cmsis-core                  (detached)                   clean
           recorded=6a223ca24139
           checkedout=6a223ca24139
ok         3rd-party/arm/arm-cmsis-rtos-validator        (detached)                   clean
           recorded=d4ab7bd28140
           checkedout=d4ab7bd28140
```

### B.2 `list-xpacks.sh`

The version first printed in Section 6.4 searched with `-type l` at depth 2,
which also matches every wrapper in `xpacks/.bin/` (about fifty for a cross
toolchain), so the packages were lost among the tool names. Section 6.4 now
shows the corrected version, which leaves out `.bin`:

```bash
#!/usr/bin/env bash
# List the packages installed for the test project and for each build folder.
# The tool wrappers in xpacks/.bin are left out; see which-tools.sh for them.
set -u
tests_path="${1:-rtos/tests}"

echo "== package level: ${tests_path}/xpacks"
find "${tests_path}/xpacks" -mindepth 2 -maxdepth 2 -not -path '*/.bin/*' |
  sort | while read -r pkg; do
    printf '   %-45s -> %s\n' "${pkg#"${tests_path}/xpacks/"}" "$(readlink -f "${pkg}")"
  done

for build in "${tests_path}"/build/*/; do
  [[ -d "${build}xpacks" ]] || continue
  echo
  echo "== $(basename "${build}")"
  find "${build}xpacks" -mindepth 2 -maxdepth 2 -not -path '*/.bin/*' |
    sort | while read -r pkg; do
      printf '   %-45s -> %s\n' "${pkg#"${build}xpacks/"}" "$(readlink -f "${pkg}")"
    done
done
```

```console
$ list-xpacks.sh rtos/tests
== package level: rtos/tests/xpacks
   @xpack-3rd-party/arm-cmsis-rtos-validator     -> ~/.local/xPacks/@xpack-3rd-party/arm-cmsis-rtos-validator/1.0.0-5
   @xpack-3rd-party/chan-fatfs                   -> ~/.local/xPacks/@xpack-3rd-party/chan-fatfs/0.13.1-6
   @xpack-dev-tools/cmake                        -> ~/.local/xPacks/@xpack-dev-tools/cmake/3.26.5-1.1
   @xpack-dev-tools/ninja-build                  -> ~/.local/xPacks/@xpack-dev-tools/ninja-build/1.11.1-3.1

== qemu-cortex-m0-cmake-gcc-debug
   @micro-os-plus/micro-os-plus-iii-cortexm      -> ~/.local/xPacks/@micro-os-plus/micro-os-plus-iii-cortexm/1.2.0
   @xpack-3rd-party/arm-cmsis-core               -> ~/.local/xPacks/@xpack-3rd-party/arm-cmsis-core/5.4.0-7
   @xpack-dev-tools/arm-none-eabi-gcc            -> ~/.local/xPacks/@xpack-dev-tools/arm-none-eabi-gcc/15.2.1-1.1.1
   @xpack-dev-tools/qemu-arm                     -> ~/.local/xPacks/@xpack-dev-tools/qemu-arm/9.2.4-1.1
```

### B.3 `list-links.sh`

The same correction as B.2, plus a mark that says whether each dependency comes
from the store (a released version) or from a working tree (linked):

```bash
#!/usr/bin/env bash
# Show, for every build folder, where each dependency really resolves, and
# mark the ones that resolve into the xPacks store (released) or into the
# working tree (linked).
set -u
tests_path="${1:-rtos/tests}"
store="${XPACKS_STORE:-${HOME}/.local/xPacks}"

for build in "${tests_path}"/build/*/; do
  [[ -d "${build}xpacks" ]] || continue
  echo "== $(basename "${build}")"
  find "${build}xpacks" -mindepth 2 -maxdepth 2 -type l -not -path '*/.bin/*' |
    sort | while read -r link; do
      target="$(readlink -f "${link}")"
      case "${target}" in
        "${store}"/*) kind='store ' ;;
        *) kind='linked' ;;
      esac
      printf '   %s %-50s -> %s\n' "${kind}" "${link#"${build}xpacks/"}" "${target}"
    done
done
```

The output on 2026-11-30 is in A.5. A one-liner version, for a single
dependency:

```sh
readlink -f rtos/tests/build/*/xpacks/@micro-os-plus/micro-os-plus-iii-posix-arch
```

### B.4 `run-one-config.sh`

See Section 12.9. Installs, clears, configures, builds, and tests one
configuration. It deletes the content of the build folder (except `xpacks`), so
it was not run during the verification.

### B.5 `check-generated-all.sh`

See Section 9.5 for the single-project version. This stricter variant exports
both projects and formats the result, so that it checks the whole `rtos`
repository. It needs `cmake-format` (Section 9.3), and it **regenerates files in
place**: run it on a clean tree, and inspect the diff it reports.

```bash
#!/usr/bin/env bash
# Verify that every generated file matches its manifest and its formatter.
set -euo pipefail
suite_path="$(cd "$(dirname "$0")/.." && pwd)"
rtos_path="${suite_path}/rtos"

command -v cmake-format > /dev/null || {
  echo "error: cmake-format is not installed (see Section 9.3)"
  exit 2
}

git -C "${rtos_path}" diff --quiet || {
  echo "error: the rtos working tree is dirty; commit or stash first"
  exit 1
}

xpm run xcdl-export -C "${rtos_path}" > /dev/null
xpm run xcdl-export -C "${rtos_path}/tests" > /dev/null
xpm run cmake-format -C "${rtos_path}" > /dev/null

if ! git -C "${rtos_path}" diff --quiet; then
  echo "stale generated files:"
  git -C "${rtos_path}" --no-pager diff --stat
  exit 1
fi

echo "all generated files are up to date"
```

The `command -v cmake-format` guard is new: without it, a machine without the
formatter (such as the one of A.1) reports "stale generated files" for every
file, which is a false result.

### B.6 `run-tests-in-loop.sh`

For hunting intermittent failures, as the project itself does:

```bash
#!/usr/bin/env bash
# Run one configuration repeatedly until it fails.
set -u
config="${1:-synthetic-posix-cmake-sys-debug}"
tests_path="${2:-rtos/tests}"
iteration=0

cd "${tests_path}" || exit 1

while true; do
  iteration=$((iteration + 1))
  echo "=== iteration ${iteration}: ${config}"
  if ! xpm run test --config "${config}"; then
    echo "=== FAILED at iteration ${iteration}"
    exit 1
  fi
done
```

For a single test, `ctest --repeat until-fail:<n> -R <test>` (Section 12.3) is
simpler; this script is for a whole configuration.

### B.7 `list-global-links.sh`

The machine-wide state that `xpm link` creates is not in any repository, so it
needs its own listing (Chapter 23, Finding 3):

```bash
#!/usr/bin/env bash
# List the machine-wide links created by `xpm link`, that is the `.link`
# entries in the xPacks store, and say which checkout each one points into.
set -u
store="${XPACKS_STORE:-${HOME}/.local/xPacks}"

find "${store}" -mindepth 2 -maxdepth 3 -name .link | sort | while read -r link; do
  pkg="${link#"${store}/"}"
  pkg="${pkg%/.link}"
  target="$(readlink -f "${link}")"
  [[ -e "${target}" ]] || target="${target} (MISSING)"
  printf '%-50s -> %s\n' "${pkg}" "${target}"
done
```

The output on 2026-11-30 is in A.9. `XPACKS_STORE` overrides the store folder,
for macOS (`~/Library/xPacks`) or for a test.

### B.8 `check-links.sh`

A guard to run before building. It fails when a dependency of a build folder
resolves anywhere other than this checkout or the store, or when the
machine-wide link of a package that this checkout contains points to another
checkout:

```bash
#!/usr/bin/env bash
# Fail if a linked dependency of a build folder, or a machine-wide `.link`
# of a package that this checkout provides, points outside this checkout.
# Usage: check-links.sh [suite-root]   (run it before building)
set -u
suite_path="$(cd "${1:-.}" && pwd -P)"
tests_path="${suite_path}/rtos/tests"
store="${XPACKS_STORE:-${HOME}/.local/xPacks}"
status=0

# 1. The build folders: a link is either the store (released) or this suite.
for build in "${tests_path}"/build/*/; do
  [[ -d "${build}xpacks" ]] || continue
  while read -r link; do
    target="$(readlink -f "${link}")"
    case "${target}" in
      "${suite_path}"/* | "${store}"/*) ;;
      *)
        echo "error: $(basename "${build}"): ${link#"${build}xpacks/"} -> ${target}"
        status=1
        ;;
    esac
  done < <(find "${build}xpacks" -mindepth 2 -maxdepth 2 -type l -not -path '*/.bin/*')
done

# 2. The machine-wide links of the packages that this suite contains.
while read -r manifest; do
  name="$(node -p "require('${manifest}').name" 2>/dev/null)" || continue
  link="${store}/${name}/.link"
  [[ -L "${link}" ]] || continue
  target="$(readlink -f "${link}")"
  case "${target}" in
    "${suite_path}"/*) ;;
    *)
      echo "error: ${name}: the machine-wide link points to ${target}"
      status=1
      ;;
  esac
done < <(find "${suite_path}/rtos" "${suite_path}/targets" "${suite_path}/3rd-party" \
  -maxdepth 4 -name package.json -not -path '*/node_modules/*' \
  -not -path '*/xpacks/*' -not -path '*/build/*' -not -path '*/tests/*')

[[ ${status} -eq 0 ]] && echo "all links point into ${suite_path} or into the store"
exit ${status}
```

Both cases were exercised on 2026-11-30. In this checkout:

```console
$ check-links.sh .
all links point into /home/dan/TMP/micro-os-plus-iii-suite or into the store
```

With a test store in which the RTOS is linked to another checkout:

```console
$ XPACKS_STORE=/tmp/fakestore check-links.sh .
…
error: @micro-os-plus/micro-os-plus-iii: the machine-wide link points to /home/dan/Work_SMP/micro-os-plus-iii
$ echo $?
1
```

(In that test the build folders were also reported, because their released
packages are in the real store, not in the test one.)

### B.9 `check-groups.sh`

Expands every `install-*` group and checks each configuration it names with
`xpm run --dry-run setup --config <name>`, which fails for a name that is not
defined:

```bash
#!/usr/bin/env bash
# For every group action (install-<group>), check that each configuration it
# names is defined, by asking xpm to expand the `setup` action of that
# configuration without running it.
set -u
tests_path="${1:-rtos/tests}"
cd "${tests_path}" || exit 1
status=0

for group in install install-selected install-ci install-latest install-all install-boards; do
  configs="$(xpm run --dry-run "${group}" 2>/dev/null |
    sed -n 's/.*--config \([^ ]*\).*/\1/p' | sort -u)"
  count=0
  missing=0
  for config in ${configs}; do
    count=$((count + 1))
    if ! xpm run --dry-run setup --config "${config}" > /dev/null 2>&1; then
      echo "error: ${group}: '${config}' is not a defined configuration"
      missing=$((missing + 1))
      status=1
    fi
  done
  printf '%-18s %3d configurations, %d undefined\n' "${group}" "${count}" "${missing}"
done
exit ${status}
```

The output on 2026-11-30 is in A.8. It is the check that would have caught
Chapter 16, item 1, and a good CI step.

### B.10 `which-tools.sh`

Shows, for one configuration, the tool that each name resolves to under
`xpm run` (with the configuration's `xpacks/.bin` and the project's
`xpacks/.bin` first in `PATH`) and in a plain shell (Section 12.5.1):

```bash
#!/usr/bin/env bash
# Show which tools a configuration uses: as `xpm run` sees them (the
# configuration's xpacks/.bin first in PATH), and as a plain shell sees them.
set -u
config="${1:-synthetic-posix-cmake-sys-debug}"
tests_path="${2:-rtos/tests}"
cd "${tests_path}" || exit 1
build="build/${config}"

xpm_path="${PWD}/${build}/xpacks/.bin:${PWD}/xpacks/.bin:${PATH}"
printf '%-24s %-60s %s\n' 'tool' 'under xpm run' 'in a plain shell'
for tool in cmake ctest ninja cc c++ gcc clang arm-none-eabi-gcc \
  aarch64-none-elf-gcc riscv-none-elf-gcc qemu-system-arm qemu-system-riscv64 openocd; do
  under_xpm="$(PATH="${xpm_path}" command -v "${tool}" 2>/dev/null || echo '-')"
  plain="$(command -v "${tool}" 2>/dev/null || echo '-')"
  [[ "${under_xpm}" == '-' && "${plain}" == '-' ]] && continue
  printf '%-24s %-60s %s\n' "${tool}" "${under_xpm}" "${plain}"
done
```

The output on 2026-11-30 is in A.6. The script reproduces the `PATH` order that
`xpm` uses; it does not start `xpm`.

### B.11 `target-lists.sh`

Configures one configuration and saves, per target, the sorted lists of sources,
include folders, and definitions that the build-helper prints in the `setup` log
(Section 11.2). Two runs, one before and one after a change to a
`CMakeLists.txt`, compared with `diff`, prove that the change kept the build
inputs the same. Chapter 24 uses it when a hand-written `CMakeLists.txt` is
replaced by a generated one.

```bash
#!/usr/bin/env bash
# Configure one configuration and save, per target, the sorted lists of
# sources (+s, +is), include folders (+h, +ih), and definitions (+d, +id)
# that the build-helper prints. Two runs, before and after a change to a
# CMakeLists.txt, are then compared with `diff`.
# Usage: target-lists.sh <configuration> <output-file> [tests-path]
set -euo pipefail
config="${1:?configuration}"
output="${2:?output file}"
tests_path="${3:-rtos/tests}"

(cd "${tests_path}" && xpm run setup --config "${config}") 2>&1 |
  awk '
    /^-- > /            { target = $3; next }
    /^-- \+i?[shd] /    {
                          kind = $2
                          $1 = ""; $2 = ""
                          sub(/^ +/, "")
                          print target, kind, $0
                        }
  ' | sort -u > "${output}"
echo "$(wc -l < "${output}") lines written to ${output}"
```

```console
$ target-lists.sh synthetic-posix-cmake-sys-debug before.txt rtos/tests
132 lines written to before.txt
$ grep -m3 '+d\|+ih' before.txt
cmsis-os-validator-test +d -D OS_USE_TRACE_POSIX_STDOUT
micro-os-plus-iii-interface +ih -I ../include
micro-os-plus-iii-interface +ih -I ../include/cmsis-plus/legacy
$ grep -c 'micro-os-plus-iii-interface +is' before.txt
63
```

Two consecutive runs on an unchanged tree produced identical files, which is the
precondition for using it as an equivalence check.

---

## 19. Appendix C — `package.json` reference

This appendix explains every key that the suite actually uses. Keys are shown
with the value they have in `rtos/tests/package.json` unless stated otherwise.

### C.1 The five kinds of `package.json` and their roles

| File                                   | Published | Purpose                                                                                   |
| -------------------------------------- | --------- | ----------------------------------------------------------------------------------------- |
| `package.json` (suite root)            | no        | maintenance of the superproject: the generator, the formatters, and the submodule scripts |
| `rtos/package.json`                    | yes       | the RTOS source package; carries the `xcdl-export` and formatter actions                  |
| `rtos/tests/package.json`              | no        | the test project: 34 configuration objects (16 hidden), 62 actions, the property set      |
| `targets/architectures/*/package.json` | yes       | the ports; only `xpack.actions.install`                                                   |
| `3rd-party/*/package.json`             | yes       | the third-party xPacks                                                                    |

There are fourteen such files in the tree, in these five categories. The
published packages are what `xpm install` downloads; `rtos/tests` never leaves
the machine.

The counts of this section were re-checked on 2026-11-30 by parsing
`rtos/tests/package.json`: 34 configuration objects, of which 16 are hidden; 62
actions; 106 properties; 6 npm `scripts`. A search for `package.json` outside
`node_modules`, `xpacks`, and `build` finds the fourteen files:

| Folder                   | Files                                                                                                         |
| ------------------------ | ------------------------------------------------------------------------------------------------------------- |
| suite root               | `package.json`                                                                                                |
| `rtos`                   | `rtos/package.json`, `rtos/tests/package.json`                                                                |
| `targets/architectures/` | `aarch32`, `aarch64`, `cortexm`, `riscv`, `synthetic-posix`                                                   |
| `3rd-party/`             | `arm-cmsis-core`, `arm-cmsis-rtos-validator`, `chan-fatfs`, `libucontext`, `segger-rtt`, `segger-system-view` |

The npm side of `rtos/tests/package.json`, which
`npm --prefix rtos/tests install` reads:

| `scripts` entry          | Command                                                                                                        |
| ------------------------ | -------------------------------------------------------------------------------------------------------------- |
| `generate-tests-commons` | `node node_modules/@micro-os-plus/build-helper/maintenance/scripts/generate-tests-commons.mjs --micro-os-plus` |
| `npm-ci`                 | `npm ci`                                                                                                       |
| `npm-install`            | `npm install`                                                                                                  |
| `npm-link-helpers`       | `npm link @micro-os-plus/build-helper @xpack/npm-packages-helper`                                              |
| `npm-outdated`           | `npm outdated`                                                                                                 |
| `deep-clean`             | `del-cli build node_modules xpacks package-json.json`                                                          |

| npm `devDependencies`         | Specifier                                 |
| ----------------------------- | ----------------------------------------- |
| `@micro-os-plus/build-helper` | `github:micro-os-plus/build-helper-xpack` |
| `@xpack/npm-packages-helper`  | `github:xpack/npm-packages-helper`        |
| `del-cli`                     | `^8.0.1`                                  |
| `glob`                        | `^14.0.4`                                 |
| `json`                        | `^11.0.0`                                 |
| `json5`                       | `^2.2.3`                                  |
| `liquidjs`                    | `^10.28.0`                                |
| `tap-parser`                  | `^18.3.4`                                 |

Two details: the build-helper is taken from the default branch of its GitHub
repository, not from a tag, so two `npm install` runs on different days can
bring different generators; and the `deep-clean` script deletes
`package-json.json`, which is probably meant to be `package-lock.json`.

### C.2 The npm level keys

| Key                              | Example                               | Meaning                                                                                    |
| -------------------------------- | ------------------------------------- | ------------------------------------------------------------------------------------------ |
| `name`                           | `"@micro-os-plus/micro-os-plus-iii"`  | package identity; the folder created under `xpacks/` is derived from it                    |
| `version`                        | `"7.2.0-pre"`                         | semver; read by CMake for the banner, and by the release tags                              |
| `description`                    | `"A source code library with…"`       | npm metadata, and the CMake `project(DESCRIPTION …)` text                                  |
| `keywords`                       | `["xpack", "c++", "micro-os-plus"]`   | npm search metadata only                                                                   |
| `license`                        | `"MIT"`                               | SPDX identifier                                                                            |
| `author`                         | `{ "name": …, "email": …, "url": … }` | metadata                                                                                   |
| `repository`, `homepage`, `bugs` | objects and URLs                      | metadata                                                                                   |
| `dependencies`                   | `{}`                                  | runtime dependencies; empty, because these are source packages                             |
| `devDependencies`                | `{ "glob": "^14.0.4", … }`            | **npm** tooling, installed by `npm install` into `node_modules`                            |
| `engines`                        | `{ "node": ">=22.12" }`               | Node.js constraint, enforced by npm                                                        |
| `scripts`                        | `{ "npm-ci": "npm ci", … }`           | npm scripts; `xpm run` executes them too                                                   |
| `$dependenciesUrls`              | `{ "glob": "https://…" }`             | annotation for the maintainer: canonical URL of each dependency; ignored by npm and by xpm |
| `xpack`                          | `{ … }`                               | the xpm section, described in C.3                                                          |

The `$` prefix is a convention of this project for **documentation keys**: a key
starting with `$` is never interpreted by a tool. It appears in the suite, in
the packages, and in the `properties` of the test project (`$configs-boards`,
`$native-gcc-url`, `$dependencies-urls`, and so on), where it documents the
companion real key.

### C.3 The `xpack` object

| Key                    | Example                                         | Meaning                                                                          |
| ---------------------- | ----------------------------------------------- | -------------------------------------------------------------------------------- |
| `minimumXpmRequired`   | `"0.23.2"`                                      | oldest `xpm` the project supports; an older `xpm` reports an error               |
| `dependencies`         | `{}`                                            | packages needed at run time                                                      |
| `devDependencies`      | `{ "@xpack-dev-tools/cmake": "3.26.5-1.1", … }` | packages and tools installed by `xpm install` (package level)                    |
| `$devDependenciesUrls` | `["https://github.com/micro-os-plus", …]`       | annotation                                                                       |
| `properties`           | `{ … }`                                         | named strings, expanded as `{{ properties.name }}` in actions and configurations |
| `actions`              | `{ "test": [ … ] }`                             | named command lists, run with `xpm run <name>`                                   |
| `buildConfigurations`  | `{ "synthetic-posix-cmake-sys-debug": { … } }`  | named configurations, each with its own actions, properties, and dependencies    |

The difference between `dependencies` (npm) and `xpack.devDependencies` is the
installer: npm installs into `node_modules` and cannot fetch GitHub tags; `xpm`
installs into `xpacks` from npm, from GitHub, or from a URL.

### C.4 A build configuration object

| Key                   | Example                                                                                         | Meaning                                                                                                                                   |
| --------------------- | ----------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------- |
| `hidden`              | `true`                                                                                          | the object is not a configuration; it exists only to be inherited (16 of the 34 objects are hidden)                                       |
| `inherit`             | `["cmake-synthetic-posix-actions", "synthetic-posix-actions"]`                                  | merge those fragments into this configuration (12 objects)                                                                                |
| `inherits`            | `["cmake-synthetic-posix-actions"]`                                                             | the same, with a different spelling (4 objects); `xpm` honours both                                                                       |
| `actions`             | `{ "setup": "…", "build": ["…", "…"] }`                                                         | overrides the inherited commands; the recognised names are `install`, `link-dependencies`, `setup`, `build`, `test`, `clean`, and `clear` |
| `properties`          | `{ "buildType": "Debug", "platformName": "synthetic-posix", "toolchainFileName": "gcc.cmake" }` | configuration-scoped properties, visible to its own actions                                                                               |
| `devDependencies`     | `{ "@xpack-dev-tools/gcc": … }`                                                                 | installed into `build/<name>/xpacks` by `xpm install --config <name>`                                                                     |
| `$devDependenciesUrl` | `"https://www.npmjs.com/package/…"`                                                             | annotation                                                                                                                                |
| `matrix`              | `{ "builder": ["cmake"], "native-gcc-version": ["", "11", "12"] }`                              | multiplies the `template` object, one copy per combination                                                                                |
| `template`            | `{ "inherits": […], "properties": { … } }`                                                      | the body of each generated configuration; the placeholders are `{{ matrix.<variable> }}`                                                  |

Two conventions are easy to miss:

- the empty string in a matrix list is deliberate: it generates the
  **unversioned** name (`synthetic-posix-cmake-gcc-debug`), while `"11"`
  generates `synthetic-posix-cmake-gcc11-debug`;
- both spellings, `inherit` and `inherits`, are accepted. In this tree the 10
  matrix templates use only `inherits` (7 of them inherit something), while the
  plain objects use `inherit` (12) and `inherits` (4). The mixture is harmless
  but makes a text search for one spelling miss the other.

### C.5 The inheritance chain of one configuration

```text
qemu-cortex-m0-cmake-gcc15-debug          generated from the matrix template
├── qemu-cortex-m0-cmake-gcc              hidden: platform = qemu-cortex-m0
│   ├── short-win-paths-properties        buildFolderRelativePath, shortConfigurationName
│   ├── cmake-cross-actions               setup and clear for a cross build
│   │   └── cmake-synthetic-posix-actions build, test, clean → commandCMake*
│   ├── cortexm-actions                   install
│   ├── cortexm-dependencies              the port and arm-cmsis-core
│   └── qemu-arm-dependencies             qemu-arm
└── cross-arm-none-eabi-gcc-dependencies  → cross-arm-none-eabi-gcc15-dependencies
```

Reading the chain bottom-up gives the answer to "why is this compiler used".
Reading it top-down gives the answer to "which actions exist for this
configuration".

The same trace exposes a real defect: the QEMU matrix template inherits the
**unversioned** `cross-arm-none-eabi-gcc-dependencies`, which always resolves to
the latest `arm-none-eabi-gcc`. Verified with `xpm install --dry-run`:

```console
$ xpm install --dry-run --config qemu-cortex-m0-cmake-gcc11-debug -C rtos/tests
+ @xpack-dev-tools/arm-none-eabi-gcc@15.2.1-1.1.1
…
error: @xpack-3rd-party/arm-cmsis-core@5.4.0-7 is not an xpm package, use npm to install it
```

The resolution line is the significant one; the error at the end is the dry-run
quirk described in Section 16, item 9. The name says 11, the toolchain is 15.
The native matrix is correct (`synthetic-posix-cmake-gcc11-debug` really
resolves to `gcc@11.5.0-2.1`), so the bug is limited to the Cortex-M matrix. It
also means that the 50 QEMU configurations exercise **one** ARM compiler, not
five, and that they differ only in build type and build folder.

### C.5.1 The native chain, for comparison

```text
synthetic-posix-cmake-gcc11-debug            generated from the matrix template
├── synthetic-posix-cmake-gcc                hidden
│   ├── cmake-synthetic-posix-actions        setup, build, test, clean
│   ├── synthetic-posix-actions              install, clear
│   └── synthetic-posix-dependencies         the port, libucontext, link-dependencies
└── synthetic-posix-gcc11-dependencies       the gcc 11 xPack (versioned: correct)
```

The two matrix templates differ in exactly one word: the native one inherits
`synthetic-posix-gcc{{ matrix.native-gcc-version }}-dependencies`, the QEMU one
inherits `cross-arm-none-eabi-gcc-dependencies` without the version. That word
is the whole defect of Chapter 16, item 8.

### C.5.2 All 34 configuration objects

`H` marks a hidden object, `M` a matrix template (its name contains
`{{ matrix.… }}` and it generates several configurations).

| Object                                         | H/M | Inherits                                                                                                                                                       | Adds                                              |
| ---------------------------------------------- | --- | -------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------- |
| `cmake-synthetic-posix-actions`                | H   | —                                                                                                                                                              | the CMake actions                                 |
| `cmake-cross-actions`                          | H   | `cmake-synthetic-posix-actions`                                                                                                                                | cross `setup`, `clear`                            |
| `synthetic-posix-actions`                      | H   | —                                                                                                                                                              | `install`, `clear`                                |
| `cortexm-actions`                              | H   | —                                                                                                                                                              | `install`                                         |
| `synthetic-posix-dependencies`                 | H   | —                                                                                                                                                              | posix-arch port, libucontext, `link-dependencies` |
| `cortexm-dependencies`                         | H   | —                                                                                                                                                              | Cortex-M port, CMSIS core                         |
| `synthetic-posix-gcc-dependencies`             | H   | the latest `synthetic-posix-gcc<N>-dependencies`                                                                                                               | —                                                 |
| `synthetic-posix-gcc{{ … }}-dependencies`      | M   | —                                                                                                                                                              | one gcc xPack per version                         |
| `synthetic-posix-clang-dependencies`           | H   | the latest `synthetic-posix-clang<N>-dependencies`                                                                                                             | —                                                 |
| `synthetic-posix-clang{{ … }}-dependencies`    | M   | —                                                                                                                                                              | one clang xPack per version                       |
| `cross-arm-none-eabi-gcc-dependencies`         | H   | the latest `cross-arm-none-eabi-gcc<N>-dependencies`                                                                                                           | —                                                 |
| `cross-arm-none-eabi-gcc{{ … }}-dependencies`  | M   | —                                                                                                                                                              | one arm-none-eabi-gcc xPack per version           |
| `qemu-arm-dependencies`                        | H   | —                                                                                                                                                              | `qemu-arm`                                        |
| `openocd-dependencies`                         | H   | —                                                                                                                                                              | `openocd`                                         |
| `short-win-paths-properties`                   | H   | —                                                                                                                                                              | short build folders on Windows                    |
| `synthetic-posix-cmake-sys-debug`              |     | `synthetic-posix-actions`, `cmake-synthetic-posix-actions`, `synthetic-posix-dependencies`                                                                     | system compiler, no toolchain file                |
| `synthetic-posix-cmake-sys-release`            |     | `synthetic-posix-cmake-sys-debug`                                                                                                                              | `Release`                                         |
| `synthetic-posix-cmake-gcc`                    | H   | `cmake-synthetic-posix-actions`, `synthetic-posix-actions`, `synthetic-posix-dependencies`                                                                     | `gcc.cmake`                                       |
| `synthetic-posix-{{ … }}-gcc{{ … }}-debug`     | M   | `synthetic-posix-cmake-gcc`, `synthetic-posix-gcc{{ … }}-dependencies`                                                                                         | —                                                 |
| `synthetic-posix-{{ … }}-gcc{{ … }}-release`   | M   | the matching `-debug`                                                                                                                                          | `Release`                                         |
| `synthetic-posix-cmake-clang`                  | H   | as `synthetic-posix-cmake-gcc`                                                                                                                                 | `clang.cmake`                                     |
| `synthetic-posix-{{ … }}-clang{{ … }}-debug`   | M   | `synthetic-posix-cmake-clang`, `synthetic-posix-clang{{ … }}-dependencies`                                                                                     | —                                                 |
| `synthetic-posix-{{ … }}-clang{{ … }}-release` | M   | the matching `-debug`                                                                                                                                          | `Release`                                         |
| `qemu-cortex-{{ … }}-cmake-gcc`                | M   | `short-win-paths-properties`, `cmake-cross-actions`, `cortexm-actions`, `cortexm-dependencies`, `qemu-arm-dependencies`                                        | `arm-none-eabi-gcc.cmake`                         |
| `qemu-cortex-{{ … }}-cmake-gcc{{ … }}-debug`   | M   | `qemu-cortex-{{ … }}-cmake-gcc`, `cross-arm-none-eabi-gcc-dependencies` (**unversioned**)                                                                      | —                                                 |
| `qemu-cortex-{{ … }}-cmake-gcc{{ … }}-release` | M   | the matching `-debug`                                                                                                                                          | `MinSizeRel`                                      |
| `raspberrypi-pico-cmake-gcc-debug`             | H   | `cmake-cross-actions`, `cortexm-actions`, `cortexm-dependencies`, `cross-arm-none-eabi-gcc-dependencies`, `openocd-dependencies`, `short-win-paths-properties` | the Pico SDK                                      |
| `raspberrypi-pico-cmake-gcc-release`           | H   | `raspberrypi-pico-cmake-gcc-debug`                                                                                                                             | —                                                 |
| `nucleo-f411re-cmake-gcc-debug`                |     | as `raspberrypi-pico-cmake-gcc-debug`                                                                                                                          | SEGGER RTT and SystemView                         |
| `nucleo-f411re-cmake-gcc-release`              |     | `nucleo-f411re-cmake-gcc-debug`                                                                                                                                | —                                                 |
| `nucleo-f767zi-cmake-gcc-debug`                |     | as `raspberrypi-pico-cmake-gcc-debug`                                                                                                                          | —                                                 |
| `nucleo-f767zi-cmake-gcc-release`              |     | `nucleo-f767zi-cmake-gcc-debug`                                                                                                                                | —                                                 |
| `nucleo-h745zi-cmake-gcc-debug`                |     | as `raspberrypi-pico-cmake-gcc-debug`                                                                                                                          | —                                                 |
| `nucleo-h745zi-cmake-gcc-release`              |     | `nucleo-h745zi-cmake-gcc-debug`                                                                                                                                | —                                                 |

The release configurations inherit the debug one and override the build type, so
a change to a debug configuration also changes its release twin.

### C.6 The properties

There are more than a hundred properties in `rtos/tests/package.json`. They fall
into six groups.

**Paths and names**

| Property                       | Value                                                                                                          | Used for                                                        |
| ------------------------------ | -------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------- |
| `buildFolderRelativePath`      | `{{ 'build' \| path_join: configuration.name                                   \| to_filename  \| downcase }}` | native paths                                                    |
| `buildFolderRelativePathPosix` | `{{ 'build' \| path_posix_join: configuration.name                             \| downcase }}`                 | paths inside shell commands                                     |
| `buildVerbose`                 | `"false"`                                                                                                      | appends `--verbose` to the build command when `"true"`          |
| `shortConfigurationName`       | `"spcg11d"`                                                                                                    | short build folder on Windows, where long paths break the tools |

**Command templates** (the value is a complete command line)

`commandCMakeRefresh`, `commandCMakeGenerateNativePosix`,
`commandCMakeGenerateNativePosixWithToolchain`, `commandCMakeGenerateCross`,
`commandCMakeBuild`, `commandCMakeClean`, `commandCMakePerformTests`,
`commandMesonSetupNativePosix`, `commandMesonSetupNativePosixWithToolchain`,
`commandMesonSetupCross`, `commandMesonRefresh`, `commandMesonBuild`,
`commandMesonClean`, `commandMesonPerformTests`, `commandXcdlSetup*`,
`commandXcdlBuild`, `commandXcdlClean`, `commandXcdlPerformTests`,
`commandClearBuildFolder`.

The seven `commandXcdl*` commands start with `echo`, so they print the command
instead of running it: the `xcdl` builder does not exist yet. The seven
`commandMeson*` commands are real `meson` command lines, but no configuration
uses them, because `builders` contains only `cmake`. The `-meson` actions still
exist and fail when run: `xpm run --dry-run test-latest-meson` expands to
`xpm run test-synthetic-posix-meson-gcc` and six similar calls, and each of them
ends with `Error: action "test-synthetic-posix-meson-gcc" not found` (Chapter
16, item 6).

**Sets of configurations** (used by the `install-*`, `link-dependencies-*`,
`test-*`, and `clean-*` actions)

`builders` (`["cmake"]`), `build-types` (`["debug", "release"]`), `test-actions`
(`["setup", "build", "test"]`), `qemu-cortex-variants` (`m0`, `m3`, `m4f`,
`m7f`, `m33`), `qemu-aarch32-variants`, `qemu-aarch64-variants`,
`qemu-riscv-variants` (all empty), `configs-ci`, `configs-ci-non-darwin`,
`configs-selected`, `configs-selected-non-darwin`, `configs-boards`,
`configs-platforms-vectors`, `configs-platforms-device-folders`,
`configs-platforms-vectors-names`.

**Toolchain pins** (a map of major version to specifier, plus the flat list
derived from it)

`native-gcc-releases` and `native-gcc-versions`, `native-clang-releases` and
`native-clang-versions`, `arm-none-eabi-gcc-releases` and
`arm-none-eabi-gcc-versions`, `aarch64-none-elf-gcc-releases` and
`aarch64-none-elf-gcc-versions`, `riscv-none-elf-gcc-releases` and
`riscv-none-elf-gcc-versions`.

**Dependency versions**

| Property                       | Content                                                                              |
| ------------------------------ | ------------------------------------------------------------------------------------ |
| `dependencies-releases`        | one specifier per package, the single place where a port or a tool version is bumped |
| `$dependencies-urls`           | annotation: where to look for the available versions                                 |
| `synthetic-posix-dependencies` | list of packages the native platform needs                                           |

The values, as read on 2026-11-30:

| `dependencies-releases` key                | Specifier                                                   |
| ------------------------------------------ | ----------------------------------------------------------- |
| `@micro-os-plus/posix-arch`                | `github:micro-os-plus/micro-os-plus-iii-posix-arch#v1.1.0`  |
| `@micro-os-plus/micro-os-plus-iii-cortexm` | `github:micro-os-plus/micro-os-plus-iii-cortexm#v1.2.0`     |
| `@xpack-3rd-party/libucontext`             | `github:xpack-3rd-party/libucontext-xpack#v1.2.0-7`         |
| `@xpack-3rd-party/arm-cmsis-core`          | `5.4.0-7`                                                   |
| `@xpack-3rd-party/raspberrypi-pico-sdk`    | `2.3.0-6`                                                   |
| `@xpack-segger/rtt`                        | `github:xpack-3rd-party/segger-rtt-xpack#v8.56.1-2`         |
| `@xpack-segger/system-view`                | `github:xpack-3rd-party/segger-system-view-xpack#v3.60.5-2` |
| `@xpack-dev-tools/qemu-arm`                | `9.2.4-1.1`                                                 |
| `@xpack-dev-tools/qemu-riscv`              | `9.2.4-1.1`                                                 |
| `@xpack-dev-tools/openocd`                 | `0.12.0-7.1`                                                |

| Toolchain map                   | 11             | 12             | 13             | 14             | 15             |
| ------------------------------- | -------------- | -------------- | -------------- | -------------- | -------------- |
| `native-gcc-releases`           | `11.5.0-2.1`   | `12.5.0-1.1`   | `13.4.0-1.1`   | `14.3.0-1.1`   | `15.2.0-1.1`   |
| `arm-none-eabi-gcc-releases`    | `11.3.1-1.1.2` | `12.3.1-1.2.1` | `13.3.1-1.1.1` | `14.2.1-1.1.1` | `15.2.1-1.1.1` |
| `aarch64-none-elf-gcc-releases` | `11.3.1-1.2.1` | `12.3.1-2.1.1` | `13.3.1-1.1.2` | `14.2.1-1.1.1` | `15.2.1-1.1.1` |
| `riscv-none-elf-gcc-releases`   | `11.5.0-2.1`   | `12.5.0-1.1`   | `13.4.0-1.1`   | `14.3.0-1.1`   | `15.2.0-1.1`   |

`native-clang-releases` maps 17 to 21: `17.0.6-3.1`, `18.1.8-2.1`, `19.1.7-1.1`,
`20.1.8-1.1`, `21.1.8-1.1`. The `riscv-none-elf-gcc` map has the same specifiers
as the native gcc map, which looks like a copy that was never updated; it is
used by no configuration, so it has no effect today.

| Set of configurations         | Value                                                                                                                                              |
| ----------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------- |
| `configs-selected`            | `synthetic-posix-cmake-clang`, `qemu-cortex-m0-cmake-gcc`, `qemu-cortex-m7f-cmake-gcc`, `qemu-cortex-m33-cmake-gcc`                                |
| `configs-selected-non-darwin` | `synthetic-posix-cmake-gcc`                                                                                                                        |
| `configs-ci`                  | `synthetic-posix-cmake-clang`, `qemu-cortex-m0-cmake-gcc`, `qemu-cortex-m33-cmake-gcc`, `qemu-cortex-m7f-cmake-gcc`                                |
| `configs-ci-non-darwin`       | `synthetic-posix-cmake-gcc`                                                                                                                        |
| `configs-boards`              | `nucleo-f411re`, `nucleo-f767zi`, `nucleo-h533re` (the last does not exist; Chapter 16, item 1; `nucleo-h745zi` after the local fix of 2026-12-02) |
| `configs-platforms-vectors`   | `nucleo-f411re-cubemx`, `nucleo-f767zi-cubemx`, `nucleo-h533re-cubemx` (stale; Chapter 16, item 2)                                                 |

Each name in the `configs-*` sets is a prefix; the actions append `-debug` and
`-release`, which is why ten configurations come out of five names (A.8).

**Liquid helper properties** (their value is not data, it is a template that
emits text)

`add-synthetic-posix-*-to-configs-for-builder` (four),
`add-native-*-versions-to-configs-for-builder` (two),
`add-qemu-*-variants-to-configs-for-builder` and
`add-qemu-*-variants-versions-to-configs-for-builder` (four each, for `cortex`,
`aarch32`, `aarch64`, `riscv`), `add-latest-configs-for-builder`,
`add-all-configs-for-builder`, `add-ci-configs`, `add-ci-non-darwin-configs`,
`add-selected-configs`, `add-selected-non-darwin-configs`, `add-boards-configs`
(21 in all), `compute-default-configs`, `compute-selected-configs`,
`compute-ci-configs`, `compute-latest-configs`, `compute-all-configs`,
`compute-boards-configs`, `actions-install-for-configs`,
`actions-link-dependencies-for-configs`, `actions-setup-build-test-for-configs`,
`action-test-for-config`, `action-build-for-config`,
`actions-clean-for-configs`, `actions-convert-startup-to-vectors-for-platforms`.

They exist because Liquid has no functions: a "property" that emits a list of
action lines is the only way to build the 72-line `install-all` action from the
variant lists.

### C.7 Actions: the three forms

**A single command**

```jsonc
"xpm-install": "xpm install"
```

**A list of commands, run in order, stopping at the first failure**

```jsonc
"install": [
  "xpm install",
  "{{ properties.compute-default-configs }}{{ properties.actions-install-for-configs }}"
]
```

**A matrix action, one action per combination**

```jsonc
"test-qemu-cortex-{{ matrix.qemu-cortex-variant }}-{{ matrix.builder }}-gcc{{ matrix.arm-none-eabi-gcc-version }}": {
  "matrix": {
    "qemu-cortex-variant": [
      "{{ properties.qemu-cortex-variants | join_lines }}"
    ],
    "builder": [
      "{{ properties.builders | join_lines }}"
    ],
    "arm-none-eabi-gcc-version": [
      "",
      "{{ properties.arm-none-eabi-gcc-versions | join_lines }}"
    ]
  },
  "template": [
    "…{{ properties.actions-setup-build-test-for-config }}"
  ]
}
```

Inside an action, these variables and filters are available:

| Name                                                                              | Meaning                                                                       |
| --------------------------------------------------------------------------------- | ----------------------------------------------------------------------------- |
| `configuration.name`                                                              | the current configuration, when the action is configuration-scoped            |
| `properties.<name>`                                                               | a property, expanded recursively                                              |
| `os.platform`                                                                     | `win32`, `darwin`, `linux`, or `freebsd`                                      |
| `os.EOL`                                                                          | the platform line separator, used to build multi-line actions                 |
| `path_join`, `path_posix_join`                                                    | platform-aware and POSIX path joining                                         |
| `to_filename`, `downcase`, `append`, `push`, `split`, `split_lines`, `join_lines` | string and list helpers; `split_lines` and `join_lines` are project additions |
| `keys`, `reverse`, `first`, `slice`, `default`, `where`, `case`/`when`            | Liquid standard filters                                                       |

The practical rule: an action that contains `{{ }}` is a **template**, and the
only reliable way to know what it does is `xpm run --dry-run`.

### C.7.1 The 62 actions

| Group          | Actions                                                                                                                                                     | Count |
| -------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------- | ----- |
| maintenance    | `xcdl-export`, `convert-vectors`, `link-helper`                                                                                                             | 3     |
| default set    | `clear`, `install`, `link-dependencies`, `test`, `clean`                                                                                                    | 5     |
| `-ci`          | `clear-ci`, `install-ci`, `link-dependencies-ci`, `test-ci`, `clean-ci`                                                                                     | 5     |
| `-selected`    | `clear-selected`, `install-selected`, `link-dependencies-selected`, `test-selected`, `clean-selected`                                                       | 5     |
| `-latest`      | `clear-latest`, `install-latest`, `link-dependencies-latest`, `test-latest`, `test-latest-cmake`, `test-latest-meson`, `clean-latest`                       | 7     |
| `-all`         | `clear-all`, `install-all`, `link-dependencies-all`, `test-all`, `test-all-cmake`, `test-all-meson`, `clean-all`                                            | 7     |
| `-boards`      | `clear-boards`, `install-boards`, `link-dependencies-boards`, `build-boards`, `clean-boards`                                                                | 5     |
| matrix, native | `test-synthetic-posix-{{ builder }}-all`, `-sys`, `-gcc{{ version }}`, `-clang{{ version }}`                                                                | 4     |
| matrix, QEMU   | `test-qemu-cortex-{{ builder }}-all`, `test-qemu-cortex-{{ builder }}-gcc{{ version }}`, `test-qemu-cortex-{{ variant }}-{{ builder }}-gcc{{ version }}`    | 3     |
| per board      | `clear-`, `install-`, `link-dependencies-`, `build-`, `test-`, `clean-` for `nucleo-f411re-cmake-gcc`, `nucleo-f767zi-cmake-gcc`, `nucleo-h745zi-cmake-gcc` | 18    |
| total          |                                                                                                                                                             | 62    |

The 7 matrix actions expand into many more names; `xpm run -C rtos/tests` lists
the expanded set. There is no `test-boards`: a board is tested only by its own
`test-<board>-cmake-gcc` action, by hand.

### C.8 `scripts` and `xpack.actions`

Both are listed by `xpm run` in the same output, and both can be run with
`xpm run <name>`. The differences:

|                      | `scripts`             | `xpack.actions`        |
| -------------------- | --------------------- | ---------------------- |
| Run by npm           | yes, `npm run <name>` | no                     |
| Run by xpm           | yes                   | yes                    |
| Liquid expansion     | no                    | yes                    |
| Configuration-scoped | no                    | yes, `--config <name>` |
| Matrix expansion     | no                    | yes                    |

`npm ci`, `npm install`, and `npm pack` are npm commands and live in `scripts`;
everything that depends on a configuration lives in `xpack.actions`.

---

## 20. Appendix D — `xcdl-*.jsonc` reference

### D.1 The files in the tree

A search for `xcdl-*.jsonc` outside `node_modules`, `xpacks`, and `build` finds
eight files (checked on 2026-11-30):

| File                                                    | Regenerated by                      | `sourceFiles`             | State                                                                                                     |
| ------------------------------------------------------- | ----------------------------------- | ------------------------- | --------------------------------------------------------------------------------------------------------- |
| `rtos/xcdl-package.jsonc`                               | `xpm run xcdl-export -C rtos`       | 63 (+5 in `sourceFiles2`) | **live**: produces `rtos/CMakeLists.txt` and `rtos/meson.build`                                           |
| `rtos/tests/sources/rtos-apis/xcdl-test.jsonc`          | `xpm run xcdl-export -C rtos/tests` | 9                         | live: produces the test library                                                                           |
| `rtos/tests/sources/unit/xcdl-test.jsonc`               | same                                | 4                         | live                                                                                                      |
| `rtos/tests/sources/mutex-stress/xcdl-test.jsonc`       | same                                | 2                         | live                                                                                                      |
| `rtos/tests/sources/cmsis-os-validator/xcdl-test.jsonc` | same                                | 0                         | live; the test sources come from the validator xPack (`xpacks::arm-cmsis-os-validator`)                   |
| `rtos/tests/sources/blinky/xcdl-test.jsonc`             | same                                | 1                         | live, but no platform builds `blinky`                                                                     |
| `rtos/tests/sources/instrumentation/xcdl-test.jsonc`    | same                                | 2                         | live, but no platform builds it                                                                           |
| `3rd-party/arm/arm-cmsis-core/xcdl-package.jsonc`       | nothing                             | —                         | **dormant**: its `CMakeLists.txt` carries the generated banner, but no action of the suite regenerates it |

Every test manifest has `publicIncludeFolders: ["include"]` and
`dependencies: ["micro-os-plus.iii"]`.

The 63 entries of the RTOS manifest, by folder:

| Folder            | Entries | Folder        | Entries |
| ----------------- | ------- | ------------- | ------- |
| `src/rtos`        | 16      | `src/startup` | 5       |
| `src/posix-io`    | 13      | `src/diag`    | 4       |
| `src/libc`        | 9       | `src/memory`  | 3       |
| `src/libcpp`      | 9       | `src/driver`  | 2       |
| `src/semihosting` | 1       | `src/utils`   | 1       |

Two of the 63 are headers (`src/libc/stdlib/atexit.h`,
`src/libcpp/thread-cpp.h`), so 61 files are compiled; the `setup` log lists the
same 63 entries for `micro-os-plus-iii-interface` (A.7).

The ports (`targets/architectures/cortexm`, `synthetic-posix`) have **no** xCDL
file: their `CMakeLists.txt` is written by hand, in a slightly different style
(no space before the parenthesis).

### D.2 The top-level keys

| Key                     | Example                                                         | Meaning                                                      |
| ----------------------- | --------------------------------------------------------------- | ------------------------------------------------------------ |
| `$schema`               | `"https://xpack.github.io/xcdl/schemas/xcdl-2.0.0.json"`        | schema for editors; ignored by the export script             |
| `minimumXcdlRequired`   | `"2.0.0"`                                                       | minimum tool version; informational today                    |
| `minimumXpmakeRequired` | `"0.0.0"`                                                       | misspelling in the dormant third-party file; read by no tool |
| `license`               | `"MIT"`                                                         | injected into the generated banner                           |
| `copyright`             | `"Copyright (c) 2022-2026 Liviu Ionescu. All rights reserved."` | injected into the generated banner                           |
| `description`           | `"Top CMSIS components"`                                        | only in the dormant third-party file                         |
| `cdlComponents`         | array                                                           | the component tree; the only key the script requires         |

The dormant file uses `minimumXpmakeRequired` (`0.0.0`), a misspelling of
`minimumXcdlRequired` that no tool reads.

### D.3 The component keys

| Key                                                           | Used in this suite | Effect on the generated files                                            |
| ------------------------------------------------------------- | ------------------ | ------------------------------------------------------------------------ |
| `id`                                                          | always             | the target stem; see D.4                                                 |
| `display`                                                     | always             | human-readable name; documentation only                                  |
| `description`                                                 | always             | documentation only                                                       |
| `publicIncludeFolders`                                        | RTOS, tests        | `target_include_directories(… INTERFACE …)`                              |
| `sourceFiles`                                                 | RTOS, tests        | `target_sources(… INTERFACE …)`, always compiled                         |
| `sourceFiles2`                                                | RTOS only          | a second list that the template does **not** emit; effectively disabled  |
| `dependencies`                                                | tests              | `target_link_libraries(… INTERFACE …)`, resolved to the namespaced alias |
| `publicDefines`                                               | dormant CMSIS file | `target_compile_definitions(… INTERFACE …)`                              |
| `privateDefines`                                              | not used           | `target_compile_definitions(…)` (not `INTERFACE`)                        |
| `publicCompilerOptions`, `privateCompilerOptions`             | not used           | compile options; a `linker` category goes to the link options            |
| `alias`                                                       | not used           | overrides the generated `Project::Target` alias                          |
| `cdlArtefacts`                                                | not used           | selects static and object libraries instead of an interface library      |
| `generatedFile`                                               | not used           | names the generated file instead of the default                          |
| `activeIf`                                                    | not used           | would make the component conditional                                     |
| `defaultValue`, `defaultDefine`, `implements`, `customDefine` | not used           | configuration macros, for the future `xcdl` tool                         |
| `cdlComponents`                                               | dormant CMSIS file | nested components; flattened by the script                               |
| `cdlOptions`                                                  | not used           | configuration options                                                    |

`sourceFiles` may include headers (`src/libc/stdlib/atexit.h`,
`src/libcpp/thread-cpp.h`), which is intentional: they are listed so that the
package metadata is complete, and CMake ignores them.

**A commented-out `defaultDefine` does not disable anything.** Macros are
selected by the application configuration header
(`include/cmsis-plus/os-app-config.h` of each test) and by the platform compile
definitions, not by this file.

### D.4 From `id` to target names

The template in `maintenance/scripts/templates/CMakeLists-liquid.txt` derives
two names:

```liquid
{% assign nameDash         = component.id | replace: '.', '-' %}
{% assign nameDoubleColon  = component.id | replace_first: '.', '::' | replace: '.', '-' %}
```

| `id`                                      | interface target                                    | alias                                      |
| ----------------------------------------- | --------------------------------------------------- | ------------------------------------------ |
| `micro-os-plus.iii`                       | `micro-os-plus-iii-interface`                       | `micro-os-plus::iii`                       |
| `test.rtos-apis`                          | `test-rtos-apis-interface`                          | `test::rtos-apis`                          |
| `test.unit`                               | `test-unit-interface`                               | `test::unit`                               |
| `xpack-3rd-party.arm-cmsis-core.cortex-m` | `xpack-3rd-party-arm-cmsis-core-cortex-m-interface` | `xpack-3rd-party::arm-cmsis-core-cortex-m` |

The last row shows why nesting exists: the child `id` is a short name
(`cortex-m`), and the parent `id` is prepended with a dot when the file is
flattened.

### D.5 Nesting, flattening, and ordering

```jsonc
"cdlComponents": [
  {
    "id": "xpack-3rd-party.arm-cmsis-core",
    "cdlComponents": [
      { "id": "cortex-m", "publicIncludeFolders": ["CMSIS/Core/Include"] },
      { "id": "cortex-a", "publicIncludeFolders": ["CMSIS/Core_A/Include"] }
    ]
  }
]
```

becomes, in memory:

```text
xpack-3rd-party.arm-cmsis-core            (with dependencies = its children)
xpack-3rd-party.arm-cmsis-core.cortex-m
xpack-3rd-party.arm-cmsis-core.cortex-a
```

The script then topologically sorts the flat list so that a component appears
after the components it depends on, and stops with
`Circular dependency detected in cdlComponents!` if the graph has a cycle.

### D.6 What the export does with each key

1. reads the JSONC, comments included;
2. flattens the tree, qualifying child ids with the parent id;
3. sorts the components;
4. renders the Liquid templates with the context
   `{ libraryFilePath, package, xcdl, currentYear }`;
5. writes `CMakeLists.txt` next to the manifest, and `meson.build` unless
   `--skip-meson` is given.

The output is **not formatted**; `xpm run cmake-format` is the second half of
the procedure (Section 9.3).

### D.7 Two export scripts, not one

There are two different `xcdl-export.mjs` files, and they do not accept the same
arguments:

| Script                                     | Used by                             | Arguments                                                              |
| ------------------------------------------ | ----------------------------------- | ---------------------------------------------------------------------- |
| `rtos/maintenance/scripts/xcdl-export.mjs` | `xpm run xcdl-export -C rtos`       | one manifest, and `--skip-meson`                                       |
| `rtos/tests/scripts/xcdl-export.mjs`       | `xpm run xcdl-export -C rtos/tests` | one or more files or glob patterns; no `--skip-meson` (it is rejected) |

So the `--skip-meson` option of Section 9.3 and D.6 applies to the RTOS export
only.

### D.8 A worked export

The test manifest of `unit`, exported into a scratch copy of its folder on
2026-11-30, run from `rtos/tests` (so that `scripts/` and `node_modules` are
found):

```console
$ cp -r sources/unit /tmp/xcdl/
$ rm /tmp/xcdl/unit/CMakeLists.txt /tmp/xcdl/unit/meson.build
$ node scripts/xcdl-export.mjs /tmp/xcdl/unit/xcdl-test.jsonc
…
'xcdl-export.mjs /tmp/xcdl/unit/xcdl-test.jsonc' done
```

The generated `CMakeLists.txt`, compared with the committed one:

```diff
-# sources/unit/xcdl-test.jsonc
+# /tmp/xcdl/unit/xcdl-test.jsonc
-message (VERBOSE "Processing 'tests/sources/unit/'...")
+message (VERBOSE "Processing 'tests//tmp/xcdl/unit/'...")
-target_include_directories (test-unit-interface INTERFACE "include")
+target_include_directories (
+  test-unit-interface
+  INTERFACE "include"
+)
-  test-unit-interface INTERFACE "src/main.cpp" "src/test-c-api.c"
-                                "src/test-memory.cpp" "src/test-rtos.cpp"
+  test-unit-interface
+  INTERFACE "src/main.cpp"
+            "src/test-c-api.c"
+            "src/test-memory.cpp"
+            "src/test-rtos.cpp"
```

Three lessons, all confirmed by this run:

1. the **content** is the same: the same four sources, the same include folder,
   the same dependency;
2. the **layout** is not: the raw output has one value per line and a trailing
   space after the target name, which is what `cmake-format` removes (Section
   9.3);
3. the **paths in the comments and messages come from the argument**: a manifest
   given by an absolute path produces `tests//tmp/…` in a message. Always run
   the export through `xpm run xcdl-export`, which passes the relative
   `sources/**/xcdl-*.jsonc`.

### D.9 Writing a manifest for a package that has none

The ports have hand-written `CMakeLists.txt` files and no manifest (D.1). To
bring one under xCDL, which Chapter 24 plans for the SMP ports and devices:

1. record the current inputs with `target-lists.sh` (Appendix B.11) on a
   configuration that uses the package;
2. write `xcdl-package.jsonc` with one component; its `id` must reproduce the
   current target name (`micro-os-plus.iii-cortexm` gives
   `micro-os-plus-iii-cortexm-interface` and `micro-os-plus::iii-cortexm`, D.4);
   copy the include folders into `publicIncludeFolders`, the sources into
   `sourceFiles`, and the definitions and options into `publicDefines` and
   `publicCompilerOptions`;
3. add the `xcdl-export` and `cmake-format` actions and the two scripts of
   `rtos/maintenance/scripts/` to the package;
4. export, format, and record the inputs again with `target-lists.sh`;
5. `diff` the two records: they must be identical before the new file is
   committed.

Anything the hand-written file does that xCDL cannot express (a conditional
source, a generator expression, a sub-folder) must be found in step 2, before
the hand-written file is lost; `activeIf` is not implemented yet (D.3).

---

## 21. Appendix E — `CMakeLists.txt` reference

### E.1 The six kinds of `CMakeLists.txt` in the tree

| Kind              | Example                                                                                       | Role                                                        |
| ----------------- | --------------------------------------------------------------------------------------------- | ----------------------------------------------------------- |
| package library   | `rtos/CMakeLists.txt`, `targets/architectures/*/CMakeLists.txt`, `3rd-party/*/CMakeLists.txt` | define the interface library of one xPack                   |
| tests entry point | `rtos/tests/CMakeLists.txt`                                                                   | the top-level project; includes the rest                    |
| platform          | `rtos/tests/platforms/<platform>/CMakeLists.txt`                                              | define `micro-os-plus::platform`                            |
| device            | `rtos/tests/device-qemu-cortexm/CMakeLists.txt`, `platforms/<board>/device/CMakeLists.txt`    | define `micro-os-plus::device`                              |
| vendor code       | `platforms/nucleo-f411re/stm32f411cubemx/CMakeLists.txt`                                      | define `micro-os-plus::stm32cubemx` (the ST CubeMX sources) |
| test application  | `rtos/tests/sources/<test>/CMakeLists.txt`                                                    | define `test::<name>`                                       |

All of them share the same shape: an interface library, its properties, and an
alias.

### E.2 The package library file

`rtos/CMakeLists.txt` is generated; `targets/architectures/*/CMakeLists.txt` and
the third-party files are hand-written in the same style.

| Section         | Content                                                                                                                          | Why it is there                                                                                                  |
| --------------- | -------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------- |
| banner          | `DO NOT EDIT! Automatically generated from template file: xcdl-package.jsonc` (generated files only)                             | warns that a hand edit is lost                                                                                   |
| usage comment   | `add_subdirectory("xpacks/@micro-os-plus/micro-os-plus-iii")` and `target_link_libraries(your-target PUBLIC micro-os-plus::iii)` | the file is documentation as well as code                                                                        |
| preamble        | `cmake_minimum_required (VERSION 3.20)`, `project (micro-os-plus-micro-os-plus-iii DESCRIPTION … LANGUAGES C CXX ASM)`           | CMake requires a project in every folder added with `add_subdirectory()`                                         |
| optional banner | `if (COMMAND xpack_get_package_name_and_version)` … `message (VERBOSE "Processing xpm package …")`                               | prints the package name and version when the build-helper is present; guarded, so the file also works standalone |
| library         | `add_library (micro-os-plus-iii-interface INTERFACE EXCLUDE_FROM_ALL)`                                                           | `INTERFACE` = no objects, properties propagate; `EXCLUDE_FROM_ALL` = not built unless something links it         |
| include folders | `target_include_directories (… INTERFACE "include" "include/cmsis-plus/legacy")`                                                 | the public API                                                                                                   |
| sources         | `target_sources (… INTERFACE "src/diag/trace-itm.cpp" …)`                                                                        | propagated to every consumer and compiled there                                                                  |
| dependencies    | `target_link_libraries (… INTERFACE …)`                                                                                          | absent in the RTOS file: the portable core depends on nothing                                                    |
| display         | `if (COMMAND xpack_display_target_lists)` …                                                                                      | prints the target properties in verbose configurations                                                           |
| alias           | `add_library (micro-os-plus::iii ALIAS micro-os-plus-iii-interface)`                                                             | namespaced name; a misspelling becomes a CMake error instead of a linker error                                   |

None of the package library files in this tree defines a link dependency: the
RTOS, the two ports, Chan FATFS, the CMSIS validator, and libucontext all carry
`target_link_libraries (… INTERFACE # None.)`. The dependency edges are created
by the **consumer**: the platform's `dependencies-libraries.cmake` names the
libraries to link, and the device library links
`xpack-3rd-party::arm-cmsis-core`.

### E.3 The tests entry point

`rtos/tests/CMakeLists.txt` has eight sections, in this order.

| Section   | Code                                                                                                          | Explanation                                                        |
| --------- | ------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------ |
| preamble  | `cmake_minimum_required (VERSION 3.20)` and `project (micro-os-plus-micro-os-plus-iii-tests … LANGUAGES CXX)` | the only `project()` of the build; C is enabled just below         |
| languages | `enable_language (C)`, `enable_language (CXX)`, `enable_language (ASM)` (three calls)                         | assembly is used by the startup code                               |
| standards | `CMAKE_C_STANDARD 11`, `CMAKE_CXX_STANDARD 20`, `…_EXTENSIONS OFF`                                            | C11 and C++20, no GNU extensions                                   |
| tooling   | `set (CMAKE_EXPORT_COMPILE_COMMANDS ON)`                                                                      | writes `compile_commands.json` for the editor                      |
| tests     | `enable_testing ()`                                                                                           | required by `add_test()` and by `ctest`                            |
| safety    | `if (CMAKE_BINARY_DIR STREQUAL CMAKE_SOURCE_DIR)` → `FATAL_ERROR`                                             | refuses in-source builds                                           |
| helper    | `list (APPEND CMAKE_MODULE_PATH …)`, `include ("micro-os-plus-build-helper")`, `xpack_display_greetings (…)`  | makes the `xpack_*` functions available and prints the environment |
| includes  | `project-definitions.cmake`, `project-functions.cmake`, `tests-main.cmake`                                    | project data, project functions, then the machinery                |

The order matters: `project-definitions.cmake` sets the variables that
`tests-main.cmake` reads, and `project-functions.cmake` defines the functions
that `artefacts.cmake` calls.

### E.4 A platform file

Two variants exist: the native one and the cross one.

| Section        | Native (`synthetic-posix`)                                                                                       | Cross (`qemu-cortex-m0`, boards)                                                                                                                               |
| -------------- | ---------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| message        | `message (VERBOSE "Processing 'tests/platforms/${PLATFORM_NAME}/'…")`                                            | same                                                                                                                                                           |
| sub-folders    | none                                                                                                             | `add_subdirectory ("stm32f411cubemx")`, `add_subdirectory ("device")`                                                                                          |
| RPATH          | runs `node scripts/get-libraries-paths.mjs` and builds `-Wl,-rpath,<path>`                                       | not applicable                                                                                                                                                 |
| library        | `add_library (micro-os-plus-platform-interface INTERFACE EXCLUDE_FROM_ALL)`                                      | same                                                                                                                                                           |
| include        | `target_include_directories (… INTERFACE "include")`                                                             | same                                                                                                                                                           |
| defines        | `MICRO_OS_PLUS_PLATFORM_NATIVE`, `OS_USE_OS_APP_CONFIG_H`, `$<$<CONFIG:Debug>:TRACE>`, `_POSIX_C_SOURCE=200809L` | `MICRO_OS_PLUS_PLATFORM_QEMU_CORTEX_M0` (or `…_NUCLEO_F411RE`), `OS_USE_OS_APP_CONFIG_H`, `$<$<CONFIG:Debug>:TRACE>`, `_POSIX_C_SOURCE=200809L`, `_GNU_SOURCE` |
| options        | `-Werror`, `-flto` in release, clang specifics, `-no-pie` on Darwin                                              | `-mcpu=cortex-m0`, `-mthumb`, `-mfloat-abi=soft`, `-Werror`, `-fno-threadsafe-statics`                                                                         |
| link options   | `${xpack_platform_common_args}`, `-Wl,--gc-sections`, `-rtlib=compiler-rt` for clang                             | the same options (because of `-flto`), `-nostartfiles`, `-Wl,--gc-sections`, `-Wl,--no-warn-rwx-segment` on GCC 12+                                            |
| link libraries | `micro-os-plus::architecture` (the POSIX port)                                                                   | `micro-os-plus::architecture` and `micro-os-plus::device`                                                                                                      |
| display, alias | `xpack_display_target_lists`, `add_library (micro-os-plus::platform ALIAS …)`                                    | same                                                                                                                                                           |

The `$<$<CONFIG:Debug>:…>` and `$<$<COMPILE_LANGUAGE:CXX>:…>` constructs are
CMake **generator expressions**: they are evaluated per configuration and per
language, which is how one target can carry flags that apply only to release
builds or only to C++ files.

### E.5 The companion `.cmake` files of a platform

A platform is not only its `CMakeLists.txt`; `tests-main.cmake` includes four
companion files whose only job is to define variables.

| File                                 | Variable                                                                  | Read by                                   |
| ------------------------------------ | ------------------------------------------------------------------------- | ----------------------------------------- |
| `cmake/definitions.cmake` (optional) | `xpack_device_compile_definition`, `xpack_device_linker_script_file_name` | the device `CMakeLists.txt`               |
| `cmake/dependencies-folders.cmake`   | `xpack_dependencies_folders`                                              | `xpack_add_dependencies_subdirectories()` |
| `cmake/dependencies-libraries.cmake` | `xpack_dependencies_libraries`                                            | `target_link_*_tests_libraries()`         |
| `cmake/architecture-alias.cmake`     | nothing: it creates `micro-os-plus::architecture`                         | the platform library                      |

Splitting them from `CMakeLists.txt` allows the same platform body to be reused
with a different dependency set, and keeps the platform file readable.

The four files of `qemu-cortex-m0`, without the comments and the `message`
lines:

```cmake
# cmake/definitions.cmake
set (xpack_device_compile_definition "MICRO_OS_PLUS_DEVICE_QEMU_CORTEX_M0")
set (xpack_device_linker_script_file_name "mem-mps2-an385.ld")

# cmake/dependencies-folders.cmake
set (
  xpack_dependencies_folders
  # Portable dependencies.
  "${CMAKE_SOURCE_DIR}/xpacks/@xpack-3rd-party/arm-cmsis-rtos-validator"
  "${CMAKE_SOURCE_DIR}/xpacks/@xpack-3rd-party/chan-fatfs"
  # Platform specific dependencies.
  "${CMAKE_BINARY_DIR}/xpacks/@xpack-3rd-party/arm-cmsis-core"
  "${CMAKE_BINARY_DIR}/xpacks/@micro-os-plus/micro-os-plus-iii-cortexm"
  "${CMAKE_SOURCE_DIR}/device-qemu-cortexm"
)

# cmake/dependencies-libraries.cmake
set (xpack_dependencies_libraries micro-os-plus::iii)

# cmake/architecture-alias.cmake
add_library (
  micro-os-plus::architecture ALIAS micro-os-plus-iii-cortexm-interface
)
```

The `synthetic-posix` equivalents differ in three places: no `definitions.cmake`
(there is no device), the platform folders are the POSIX port and `libucontext`
instead of the CMSIS core, the Cortex-M port and the device, and
`xpack_dependencies_libraries` adds `xpack-3rd-party::libucontext`.

`CMAKE_SOURCE_DIR` (`rtos/tests`) marks a package-level dependency, installed
once; `CMAKE_BINARY_DIR` (`build/<cfg>`) marks a configuration-level one, which
is where `link-dependencies` can redirect it (Section 7).

The fifth file, `cmake/artefacts.cmake`, sets the QEMU command and then repeats
one block per test, for example:

```cmake
set (XPACK_QEMU_BINARY "qemu-system-arm")
set (XPACK_QEMU_MACHINE_ARGS --machine mps2-an385 --cpu cortex-m3)
set (XPACK_QEMU_EXTRA_ARGS --nographic -d unimp,guest_errors)

if (XPACK_ENABLE_UNIT_TEST)
  add_cross_test_executable (unit-test)
  target_link_cross_tests_libraries (unit-test test::unit)
  target_compile_definitions (unit-test PRIVATE OS_USE_TRACE_SEMIHOSTING_STDOUT)
  xpack_display_target_lists (unit-test)
  add_qemu_test (NAME "unit-test" COMMAND unit-test)
endif ()
```

### E.6 The device file

`device-qemu-cortexm/CMakeLists.txt` (and
`platforms/<board>/device/CMakeLists.txt`):

| Section              | Content                                                                                                               |
| -------------------- | --------------------------------------------------------------------------------------------------------------------- |
| guard                | `if (NOT DEFINED xpack_device_compile_definition)` → `FATAL_ERROR`                                                    |
| library              | `add_library (device-qemu-cortexm-interface INTERFACE EXCLUDE_FROM_ALL)`                                              |
| includes and sources | `include`, `src/system-cortexm.c`, `src/initialize-hardware.c`, `src/vectors-cortexm.c`, `src/exception-handlers.cpp` |
| definition           | `target_compile_definitions (… INTERFACE "${xpack_device_compile_definition}")`                                       |
| linker scripts       | `-T${CMAKE_CURRENT_SOURCE_DIR}/linker-scripts/${xpack_device_linker_script_file_name}`, plus `sections-flash.ld`      |
| dependency           | `xpack-3rd-party::arm-cmsis-core`                                                                                     |
| alias                | `micro-os-plus::device`                                                                                               |

The device library is where "which MCU am I" lives: the vector table, the
startup code, the fault handlers, and the memory layout.

The two guards print instructions when a variable is missing, and one of them is
wrong. The first says, correctly, to define `xpack_device_compile_definition` in
`cmake/definitions.cmake`. The second says to define
`xpack_device_linker_script_file_name` in `cmake/dependencies-folders.cmake`,
but every platform defines it in `cmake/definitions.cmake` (see E.5). A reader
who follows the message puts the variable in the wrong file; it still works,
because both files are included before the device folder, but the convention is
broken.

### E.7 A test application file

`sources/<test>/CMakeLists.txt` is generated from `xcdl-test.jsonc` and is the
shortest of the family:

```cmake
add_library (test-rtos-apis-interface INTERFACE EXCLUDE_FROM_ALL)
target_include_directories (test-rtos-apis-interface INTERFACE "include")
target_sources (test-rtos-apis-interface INTERFACE "src/main.cpp" …)
target_link_libraries (test-rtos-apis-interface INTERFACE "micro-os-plus::iii")
add_library (test::rtos-apis ALIAS test-rtos-apis-interface)
```

Its `include/` folder holds the `cmsis-plus/os-app-config.h` that configures the
RTOS for that test, which is why the platform defines `OS_USE_OS_APP_CONFIG_H`.

### E.8 The helper modules of `rtos/tests/cmake/`

| File                               | Defines                                                                                                                                                                                                                                                                                                                                                                                                                                                           | Included by                                                          |
| ---------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------- |
| `micro-os-plus-build-helper.cmake` | `xpack_display_greetings`, `xpack_get_package_name_and_version`, `xpack_parse_semver`, `xpack_add_dependencies_subdirectories`, `xpack_set_all_compiler_warnings`, `xpack_glob_cxx`, `xpack_glob_recurse_cxx`, `xpack_display_relative_paths` (unused), `xpack_display_target_lists`, `xpack_display_global_lists`, `xpack_add_cross_custom_commands`, and the private `_xpack_parse_package_json_semver` (unused); `xpack_glob_add_subdirectories` is deprecated | `CMakeLists.txt`                                                     |
| `common-functions.cmake`           | `add_native_test_executable`, `add_cross_test_executable`, `add_qemu_test`, `add_compare_files_test`, `add_compile_coverage_private_options`, `add_link_coverage_private_options`, `prepend_compile_common_private_options`                                                                                                                                                                                                                                       | `tests-main.cmake`                                                   |
| `common-options-library.cmake`     | the target `micro-os-plus::common-options`                                                                                                                                                                                                                                                                                                                                                                                                                        | `tests-main.cmake`                                                   |
| `project-definitions.cmake`        | `XPACK_ENABLE_*` and `xpack_dependencies_tests_folders`                                                                                                                                                                                                                                                                                                                                                                                                           | `CMakeLists.txt`                                                     |
| `project-functions.cmake`          | `target_link_native_test_libraries`, `target_link_cross_tests_libraries`                                                                                                                                                                                                                                                                                                                                                                                          | `CMakeLists.txt`                                                     |
| `tests-main.cmake`                 | the whole orchestration                                                                                                                                                                                                                                                                                                                                                                                                                                           | `CMakeLists.txt`                                                     |
| `global-definitions.cmake`         | `ENABLE_*`                                                                                                                                                                                                                                                                                                                                                                                                                                                        | **nothing**: dead file, superseded by `project-definitions.cmake`    |
| `common-options.cmake`             | a duplicate `micro-os-plus-common-options-interface`                                                                                                                                                                                                                                                                                                                                                                                                              | **nothing**: dead file, superseded by `common-options-library.cmake` |

`add_compare_files_test()` is defined but not used by any platform; it exists
for output-comparison tests (`scripts/compare-files.sh`).

The two dead files were confirmed on 2026-11-30: no `include()` in
`rtos/tests/CMakeLists.txt`, `rtos/tests/cmake/`, or `rtos/tests/platforms/`
names `global-definitions.cmake` or `common-options.cmake`.

### E.8.1 `tests-main.cmake`, line by line

The order of Section 10.2, with the line numbers of the file on 2026-11-30:

| Line | Statement                                                                     |
| ---- | ----------------------------------------------------------------------------- |
| 34   | `include ("cmake/common-functions.cmake")`                                    |
| 38   | `include ("cmake/common-options-library.cmake")`                              |
| 48   | `include ("platforms/${PLATFORM_NAME}/cmake/definitions.cmake")` (if present) |
| 53   | `include ("platforms/${PLATFORM_NAME}/cmake/dependencies-folders.cmake")`     |
| 63   | `xpack_add_dependencies_subdirectories (…)`, the platform dependencies        |
| 69   | `include ("platforms/${PLATFORM_NAME}/cmake/architecture-alias.cmake")`       |
| 73   | `include ("platforms/${PLATFORM_NAME}/cmake/dependencies-libraries.cmake")`   |
| 85   | `add_subdirectory ("platforms/${PLATFORM_NAME}" "platform-bin")`              |
| 93   | `add_subdirectory (".." "top-bin")`, the RTOS                                 |
| 100  | `xpack_add_dependencies_subdirectories (…)`, the test applications            |
| 110  | `include ("platforms/${PLATFORM_NAME}/cmake/artefacts.cmake")`                |

### E.8.2 `add_qemu_test()`

The function that turns a test name into a QEMU command line, from
`cmake/common-functions.cmake`, without comments:

```cmake
function (add_qemu_test)
  cmake_parse_arguments (PARSE_ARGV 0 arg "" "NAME" "COMMAND")
  list (GET arg_COMMAND 0 elf_name)

  set (semihosting_config "enable=on,target=native")
  foreach (a IN LISTS arg_COMMAND)
    string (APPEND semihosting_config ",arg=${a}")
  endforeach ()

  add_test (
    NAME "${arg_NAME}"
    COMMAND
      ${XPACK_QEMU_BINARY}${extension} ${XPACK_QEMU_MACHINE_ARGS} --kernel
      "${elf_name}.elf" ${XPACK_QEMU_EXTRA_ARGS} --semihosting-config
      "${semihosting_config}" -D ${arg_NAME}-qemu.log
  )
endfunction ()
```

Three things follow from it. The binary is the bare name in `XPACK_QEMU_BINARY`,
resolved through `PATH` at run time (Section 12.5.1). The test arguments reach
the guest through semihosting (`arg=…`), so `argv[0]` is the test name. And each
run writes `<test>-qemu.log` in the build folder, which is the first file to
read when a QEMU test fails.

### E.9 House style

- a space between the command and the parenthesis: `add_library (…)`, except in
  the hand-written port and third-party files;
- one property per line inside `target_*` calls, values aligned;
- `INTERFACE` for everything that consumers must inherit, `PRIVATE` for what is
  local to an executable;
- `EXCLUDE_FROM_ALL` on every interface library, so that nothing is built unless
  an executable links it;
- an `ALIAS` with `::` for every library, plus a
  `message (VERBOSE "> alias -> target")`;
- an `if (COMMAND xpack_display_target_lists)` guard, in most files, around the
  optional helper, so that the file still works when the build-helper is not
  installed;
- `message (VERBOSE …)` for anything diagnostic, so that a normal build stays
  silent and `setup` (which adds `--log-level=VERBOSE`) becomes a trace.

---

## 22. Where to read further

| Topic                                              | File                                                                                                |
| -------------------------------------------------- | --------------------------------------------------------------------------------------------------- |
| the suite itself, and the rules for the submodules | `.claude/project.md`, `README.md`                                                                   |
| the test platforms and the test strategy           | `rtos/tests/README.md`                                                                              |
| the CMake helper functions                         | `rtos/tests/cmake/README.md`, `rtos/tests/cmake/TIPS-AND-TRICKS.md`                                 |
| the coding conventions and the port contract       | `rtos/.claude/project.md`, `rtos/CLAUDE.md`                                                         |
| the xCDL properties and their effect               | `.github/skills/xcdl/SKILL.md` (an identical copy of `.claude/skills/xcdl/SKILL.md`, not a symlink) |
| the release procedure of the RTOS                  | `rtos/maintenance/docs/README-MAINTAINER.md`                                                        |
| the `xpm` command line                             | <https://xpack.github.io/xpm-cli/>                                                                  |

---

## 23. Review: is this document, and the project it describes, correct?

This chapter records a review made on 2026-11-29 against the tree in
`~/TMP/micro-os-plus-iii-suite`. It states what was checked, what was found, and
what was **not** checked. Chapter 16 lists inconsistencies of the project; the
items below are additional, or correct Chapter 16.

### 23.1 What was checked

| Claim in this document                                        | How it was checked                                                            | Result                   |
| ------------------------------------------------------------- | ----------------------------------------------------------------------------- | ------------------------ |
| the suite has 12 submodules, with the paths of Section 1.2    | read `.gitmodules` and `git submodule status`                                 | correct                  |
| `rtos/tests/platforms/` holds the ten platforms listed        | `ls rtos/tests/platforms`                                                     | correct                  |
| `install-all` covers 72 configurations                        | `xpm run --dry-run install-all -C rtos/tests`, counted the unique `--config`s | correct, see 23.2 item 1 |
| the families of Section 8.2 (2, 10, 10, 50)                   | grouped the 72 names                                                          | correct                  |
| `xpm link` is global, and `link-dependencies` is per build    | read the store: `~/.local/xPacks/@micro-os-plus/*/.link`                      | correct, see 23.2 item 3 |
| the RTOS is built from `..`, never from the store (7.1, 10.2) | read the claim against `tests-main.cmake` as quoted                           | consistent               |

On 2026-11-30 the appendices were checked as well (23.4), and the native tests
(debug and release) and the Cortex-M0 QEMU `unit-test` were re-run: all passed,
with the times of Appendix A.4 and A.6. Not checked: the Windows and macOS
statements, the boards, and the regeneration checks of Section 9.5, which need
`cmake-format`, not installed on this machine (Appendix A.1).

### 23.2 Findings

1. **The count of 72 is right, but Section 8.2 reads as if it were the total.**
   The table lists 2 + 10 + 10 + 50 = 72 and then adds 6 `nucleo-*` and 2
   `raspberrypi-pico` rows, which would make 80. Verified: `install-all`
   contains no board configuration, and it also excludes the unversioned
   `synthetic-posix-cmake-gcc-*` and `-clang-*` configurations that the
   `selected` and `ci` sets use. Fix: say that 72 is `install-all`, and that the
   boards and the unversioned compilers are outside it.
2. **The submodules do not follow one rule.** `.gitmodules` says
   `branch = xpack-development` for all twelve, but the recorded commits are of
   three kinds: `rtos` and `aarch64` are development (`v7.1.0-160-g…`,
   `remotes/origin/xpack-development`), `cortexm` and `synthetic-posix` are
   **releases** (`v1.2.0`, `v1.1.0`), and `aarch32` and `riscv` sit on
   `heads/xpack`. Section 4.2 shows this output but does not comment on it. The
   consequence is real: the tests mix a development RTOS with released ports,
   and `xpm install` (without a link) brings the same released ports, so the
   default run tests a combination that no branch contains.
3. **The global links are shared by every checkout on the machine.** On this
   machine every package of the suite (the RTOS, the five ports, the six
   third-party packages) has a `.link` in `~/.local/xPacks` that points into
   `~/TMP/micro-os-plus-iii-suite`, and the five `devices-*` packages point into
   an unrelated folder under `~/Desktop` (Appendix A.9). Any other project that
   runs `xpm link <package> --config …` silently builds the suite's sources.
   Section 7.2 says the link is global; it should also say that it is **last
   writer wins**, and the state can be listed with `list-global-links.sh` and
   guarded with `check-links.sh` (Appendix B.7, B.8).
4. **Section 7.5 is right and should be promoted.** `link-deps` and
   `git-clone-deps` come from the generated project skills, not from this
   suite's `package.json`; they are a trap for anyone, human or assistant,
   reading `rtos/.claude/skills/project.md`.
5. **Chapter 16, item 8 has a wider effect than stated.** If every
   `qemu-cortex-*-gccNN-*` configuration installs the latest
   `arm-none-eabi-gcc`, then `test-all` compiles each QEMU variant with one
   compiler 5 times, and the version in the build folder name is a label, not a
   fact. A test report must quote the compiler version from the build log, not
   from the configuration name.
6. **Section 12.5.1 describes a real source of false results**, and it applies
   to every action that starts a tool by its bare name: QEMU, and OpenOCD for
   the boards. The documented remedy (use `xpm run test`) is correct; it should
   be repeated in the cheat sheet, which currently suggests
   `ctest -V -R unit-test` "in the build folder" for one test.
7. **`targets/devices/` exists in the suite and is empty and undocumented.** It
   is the natural place for the device packages (Chapter 24 uses it).

### 23.4 Findings of the appendix review (2026-11-30)

Each item was checked against the files or by running a command, and the text of
this document has been corrected where it was wrong.

| #   | Where    | Finding                                                                                                                                             | Corrected     |
| --- | -------- | --------------------------------------------------------------------------------------------------------------------------------------------------- | ------------- |
| 8   | 6.3      | `install-selected` was described as "the above, plus …"; it does not contain the `sys` configurations, as 8.2 says                                  | yes           |
| 9   | 6.4, 7.4 | the two listing scripts also listed every tool wrapper of `xpacks/.bin`, about fifty lines per cross configuration                                  | yes, B.2, B.3 |
| 10  | 9.3, D.6 | `--skip-meson` exists only in the RTOS export script; the tests export is a different script that rejects it                                        | yes, D.7      |
| 11  | C.4      | "a matrix template may use `inherits` as well as `inherit` … see Section 16": templates use only `inherits`, and Section 16 does not mention it     | yes           |
| 12  | C.6      | "the Meson commands start with `echo`": only the `xcdl` ones do; the `-meson` actions fail with "action not found"                                  | yes           |
| 13  | C.8      | "`npm ci`, `npm install`, `npm pack` are npx conventions": they are npm commands                                                                    | yes           |
| 14  | E.3      | `enable_language (C CXX ASM)`: the file has three separate calls                                                                                    | yes           |
| 15  | 22       | `.github/skills/xcdl/SKILL.md` is an identical copy, not a symlink                                                                                  | yes           |
| 16  | B.5, 9.5 | without `cmake-format` the check reports every file as stale; the B.5 script now stops with a clear error                                           | yes           |
| 17  | project  | the device file tells the reader to define the linker script name in `dependencies-folders.cmake`; every platform defines it in `definitions.cmake` | no, E.6       |
| 18  | project  | `rtos/tests/package.json` `deep-clean` deletes `package-json.json`, probably meant to be `package-lock.json`                                        | no, C.1       |
| 19  | project  | the build-helper npm dependency follows the default branch of its repository, not a tag                                                             | no, C.1       |
| 20  | project  | the `riscv-none-elf-gcc-releases` map repeats the native gcc specifiers; unused today                                                               | no, C.6       |

Items 17 to 20 are defects of the project, not of this document; they are
recorded where they are explained.

Verified and correct: the counts of Appendix C (34 objects, 16 hidden, 12
`inherit`, 4 `inherits`, 62 actions, 106 properties, 14 `package.json` files),
every property name listed in C.6, the inheritance chain of C.5, the eight xCDL
files of D.1, the template lines of D.4, the error text of D.5, the context of
D.6, the function lists and dead files of E.8, and the files of Chapter 22.

### 23.3 Verdict

The document is accurate in its structure, its names, and its description of the
mechanism, and none of the findings changes a command that it recommends. The
findings are about **precision** (item 1), **hidden state** (items 3 and 5) and
**an unstated mixture of commits** (item 2). The project itself works as
described for what was checked; the weak point is the global `xpm link` state,
which is outside the repository and therefore outside version control.

---

## 24. Plan: configure, build, and test `~/Work_SMP` the way the suite does

**Note, 2026-12-09:** chapters 24 and 25 record the work of 2026-12-02 to
2026-12-04, on the earlier local suite `~/Work_SMP/micro-os-plus-iii-smp-suite`.
The suite is now the `smp` branch of the fork `dan-maio/micro-os-plus-iii-suite`
(`~/Work_SMP/micro-os-plus-iii-suite`), merged with upstream's `development`;
the former action names they mention (`link-deps`, `test-<platform>-cmake`, …)
were removed on 2026-12-09 (`rtos/docs/tests/RUNNING-TESTS.md` §3 lists their
replacements). The current procedure is `SMP-SUITE-FROM-UPSTREAM.md`.

This chapter is a plan. Nothing in it has been done, and no file of `~/Work_SMP`
was changed to write it.

### 24.1 Where `~/Work_SMP` stands today

| Aspect               | The suite (`~/TMP/micro-os-plus-iii-suite`)               | `~/Work_SMP` today                                                  |
| -------------------- | --------------------------------------------------------- | ------------------------------------------------------------------- |
| layout               | one superproject, 12 submodules                           | 11 independent clones side by side, no superproject                 |
| kernel               | `rtos/` at `v7.1.0-160-g…`                                | `micro-os-plus-iii`, branch `smp-2026-11-27`, version `7.2.0-pre.1` |
| ports                | `targets/architectures/<name>`, mostly released tags      | `micro-os-plus-iii-<name>`, all on branch `smp`                     |
| device packages      | none (`targets/devices/` empty)                           | five: `bcm283x`, `rk3506`, `rp2xxx`, `stm32f4`, `storage`           |
| third party          | six submodules, scope `@xpack-3rd-party`                  | installed from `github:xpacks/…`, scope `@xpacks`                   |
| `xpm`                | `>= 0.23.2`                                               | `>= 0.20.8`                                                         |
| build-helper         | 4.0.0 layout, from GitHub                                 | `^2.17.0`, `local: link`                                            |
| generated files      | `CMakeLists.txt`, `meson.build` from `xcdl-package.jsonc` | hand-written root `CMakeLists.txt`; no `xcdl-*`, no `maintenance/`  |
| action for configure | `setup`                                                   | `prepare`                                                           |
| action for links     | `link-dependencies` (global `xpm link`)                   | `link-deps` (`tests/scripts/link-local.sh`, relative links)         |
| native platform      | `synthetic-posix`, `synthetic-posix-cmake-sys-debug`      | `native`, `native-cmake-sys-debug`                                  |
| platforms            | 10                                                        | 32, including boards with their own tests (`tests/board-tests/`)    |
| test registration    | `add_test()` and `add_qemu_test()` in `artefacts.cmake`   | `tests/cmake/uos-tests-run.cmake` (QEMU, host, OpenOCD)             |
| third-party in tests | CMSIS core, validator, FatFs, `libucontext`               | the same, plus `tests/third_party/lwip`                             |

Two things are already in place. `tests/scripts/link-local.sh` was written for
exactly the problem of Finding 3 (it replaces the global `xpm link` with
relative links inside the build folder) and it already knows a superproject
layout, `<root>/*/<package>`. The project is the repository
`dan-maio/micro-os-plus-iii`, branch `smp-2026-11-27`, with the port and device
repositories of `dan-maio` on their `smp` branches; there is no superproject
today.

### 24.2 The rule: full conformance

"The way the suite does it" means that the whole chain of Chapter 1 is used
unchanged: Git submodules, npm, `xpm` with xPacks, xCDL, the build-helper
generated CMake files, CMake, Ninja, CTest. The SMP project differs from the
suite in **content** only (more platforms, more tests, more submodules), never
in **mechanism**. A superproject is therefore required: the suite's mechanism is
a set of submodules, and nothing else records which commit of each port goes
with which kernel. The new repository is called `micro-os-plus-iii-smp-suite`.

Every element of the suite has a counterpart, and a gap is a task:

| Element of the suite                                                     | In `~/Work_SMP` today                                               | Task           |
| ------------------------------------------------------------------------ | ------------------------------------------------------------------- | -------------- |
| superproject, `.gitmodules`, `update-submodules.mjs`                     | none                                                                | Step 1, Step 2 |
| root `package.json`, `maintenance/`, `generate-top-commons`              | none                                                                | Step 1         |
| `xpm` >= 0.23.2, `xpack` section, `setup`, matrix configurations         | `xpm` 0.20.8, `prepare`, 138 hand-grown configurations              | Step 5         |
| xCDL: `xcdl-package.jsonc`, generated `CMakeLists.txt` and `meson.build` | hand-written `CMakeLists.txt` in the kernel, the ports, the devices | Steps 3 and 4  |
| `xcdl-test.jsonc` per test application                                   | hand-written, board tests inside `tests/board-tests/`               | Step 6         |
| build-helper 4.0.0 generated `tests/CMakeLists.txt` and `tests/cmake/`   | build-helper 2.17 layout, extra `uos-*.cmake` files                 | Step 5, Step 6 |
| the platform contract of Section 10.4                                    | 32 platforms with a different internal layout                       | Step 6         |
| `xpm link` and `link-dependencies`                                       | `tests/scripts/link-local.sh`                                       | Step 7         |
| action groups (`-selected`, `-ci`, `-latest`, `-all`, `-boards`)         | hand-written lists                                                  | Step 8         |
| workflows `test-pr.yml`, `test-ci.yml`, `test-all.yml`                   | none for the SMP work                                               | Step 9         |
| `CHANGELOG.md`, `README-MAINTAINER.md`, version in three places          | present in the kernel                                               | Step 10        |

The deviations that remain, each with its reason. Anything not in this table is
**not** allowed to differ:

| Deviation                                                                          | Reason                                                                                                                        |
| ---------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------- |
| more platforms (32, against 10), more test applications                            | the content of the project                                                                                                    |
| hardware test runners (OpenOCD, the host scripts) registered by the platform files | the suite also runs boards by hand, only with fewer boards; the runners live in platform files, not in the generated `cmake/` |
| `lwip` as a seventh third-party submodule                                          | the suite's own pattern for third-party code; today it is copied into `tests/third_party/`                                    |
| device packages under `targets/devices/`                                           | the folder already exists in the suite, empty                                                                                 |
| `smp-support/` stays in the kernel                                                 | shared test scaffolding of this project                                                                                       |

### 24.3 The target tree

```text
micro-os-plus-iii-smp-suite/
├── package.json                 as the suite's, with the new name
├── .gitmodules                  branch = smp for ports and devices
├── maintenance/                 copied from the suite, then generated
├── CLAUDE.md, .claude/, .github/   generated by generate-top-commons
├── rtos/                        submodule: micro-os-plus-iii   (tests/ inside)
├── targets/
│   ├── architectures/           cortexm, synthetic-posix, aarch32, aarch64, riscv
│   └── devices/                 bcm283x, rk3506, rp2xxx, stm32f4, storage
└── 3rd-party/                   the six of the suite, and lwip
```

`rtos/tests/` stays inside the kernel, because every path of this document
(`-C rtos/tests`, `add_subdirectory (".." "top-bin")`) depends on it.

### 24.4 The steps

Every step ends with a check, and a step is merged only when the checks of 24.5
pass with it. Steps 1 and 2 are in the new repository; Steps 3 to 10 are on
branches of the repositories they touch.

**Step 0 — The tools that the suite assumes.** Install what the regeneration
steps need before starting: `cmake-format` (the Python package `cmakelang`, with
`pyyaml`). On the machine of Appendix A.1 neither `cmake-format` nor `pip` is
installed, so the checks of Section 9.5 and Steps 3 to 6 cannot run there yet;
install `pip` or `pipx` from the distribution first. Install the scripts of
Appendix B on the `PATH`.

- Check: `cmake-format --version` prints a version, and `check-generated-all.sh`
  (B.5) passes on the unmodified suite.

**Step 1 — The superproject.** Copy the suite's tracked files (not its `.git`),
rename the package, point `.gitmodules` at the `dan-maio` repositories (the
`smp` branch for ports and devices, `smp-2026-11-27` for the kernel), add the
five device packages and `lwip`, and run `generate-top-commons`.

- Check: `git submodule status` shows 18 entries and no `-`; every `branch =`
  exists on its remote; `npm run generate-top-commons` leaves a clean tree.

**Step 2 — The submodule policy (Finding 2).** One written rule: ports and
devices follow `smp`, the kernel follows its integration branch, and the
recorded commits are the tested ones. Run `update-submodules` with
`--branch smp`.

- Check: `git submodule status` has no release tags and no `heads/xpack`.

**Step 3 — xCDL for the kernel.** Write `rtos/xcdl-package.jsonc` with the
kernel's files and include folders, add `maintenance/scripts/`
(`xcdl-export.mjs`, `cmake-format.mjs`), run `xcdl-export` and `cmake-format`,
and replace the hand-written `CMakeLists.txt`. The generated file must declare
**exactly** the same sources, include folders and definitions as the old one.

- Check, before replacing: `target-lists.sh <cfg> before.txt` (Appendix B.11)
  with the old file, `target-lists.sh <cfg> after.txt` with the new one, and
  `diff before.txt after.txt` must be empty; the kernel must still show 63
  source entries for its interface target (Appendix A.7). Then 9.5:
  `xcdl-export` plus `cmake-format` on a clean tree leaves no diff. The method
  is Appendix D.9.

**Step 4 — xCDL for the ports and the devices.** The same, for each of the five
ports and the five device packages: `xcdl-package.jsonc`, generated
`CMakeLists.txt` and `meson.build`. Note the port contract of the kernel's
`CLAUDE.md`: a change to a port is checked against the others.

- Check: for each package, `target-lists.sh` before and after, on one
  configuration that uses it, gives identical files (Appendix B.11, D.9).

**Step 5 — The tests project, on the suite's model.** In `rtos/tests`:
`minimumXpmRequired` 0.23.2; build-helper from GitHub, 4.0.0 layout, then
`generate-tests-commons` for `CMakeLists.txt`, `cmake/` and the toolchain files
(the AArch64 and RISC-V toolchain files, "reserved" in the suite, are used
here); third-party scope `@xpack-3rd-party`; the `package.json` rebuilt from the
suite's with `inherit`, `matrix`, `properties` and `dependencies-releases`;
`setup` and `link-dependencies` as the action names; `native` renamed
`synthetic-posix`, with the old names kept as aliases for one release.

- Check:
  `xpm run --dry-run setup --config synthetic-posix-cmake-sys-debug -C rtos/tests`
  is the suite's command, character for character, apart from the platform name.

**Step 6 — The platforms, one at a time.** Each of the 32 platforms gets the
contract of Section 10.4: `CMakeLists.txt`, `cmake/dependencies-folders.cmake`,
`dependencies-libraries.cmake`, `architecture-alias.cmake`, `artefacts.cmake`,
and `definitions.cmake` when the device needs it. Each test application gets an
`xcdl-test.jsonc` and a generated `CMakeLists.txt`. The hardware runners
(`uos-tests-run.cmake`, `uos-hwd*.cmake`, the host scripts) move to a folder
that the generator does not own, for example `rtos/tests/smp/`, and are included
from `artefacts.cmake`. Order: `synthetic-posix`, the QEMU Cortex-M platforms,
the QEMU RISC-V platforms, then the AArch32/AArch64 and RISC-V boards, then the
Cortex-M boards.

- Check, per platform: the old and the new `ctest -N` list the same tests, and
  the results of the run are the same as on the commit before.

**Step 7 — Links, the suite's way.** Use `xpm run xpm-link-submodules` and
`xpm run link-dependencies` as the suite does, and remove
`tests/scripts/link-local.sh`. The global state of Finding 3 is then a fact of
the method, not a bug, and it gets a guard instead of a replacement:
`check-links.sh` (Appendix B.8), which fails when a link of the machine points
outside the checkout in use, run first by every action that builds, and
`list-global-links.sh` (B.7) to see the state. The rule to write in `README.md`:
**one suite is active on a machine at a time**; to switch checkouts, run
`xpm run xpm-link-submodules` in the one that becomes active.

- Check: after `xpm-link-submodules`, `list-links.sh` (B.3) shows every linked
  dependency inside the SMP suite, and `check-links.sh` passes there and fails
  in `~/TMP/micro-os-plus-iii-suite`, as it did in the test of B.8.

**Step 8 — Names and groups.** Generate `-selected`, `-ci`, `-latest`, `-all`
and `-boards` from the configuration lists, so that no group can name a
configuration that does not exist (Chapter 16, item 1). The boards stay out of
`ci` and `all`: they need the hardware and a free serial port, because a
terminal open on `/dev/ttyACM0` makes the Raspberry Pi 4B Ethernet host test
miss the board's address.

- Check: `check-groups.sh` (Appendix B.9) reports 0 undefined configurations for
  every group; on the suite it reported the two `nucleo-h533re` configurations
  of `install-boards` (A.8) until the local fix of 2026-12-02, and reports none
  since.

**Step 9 — Continuous integration.** Add the kernel's three workflows
(`test-pr.yml`, `test-ci.yml`, `test-all.yml`), with the groups of Step 8,
`npm ci`, and the cache deletion of Chapter 13. The workflows that need a board
are manual and not part of any trigger.

**Step 10 — Documentation and version.** Update `CHANGELOG.md`,
`README-MAINTAINER.md`, the version in `package.json`, `os-versions.h` and
`README.md` together, as the kernel's release procedure says, and regenerate
this document for the SMP suite.

### 24.5 Acceptance

Run on a **fresh clone**, after recording
`ls -l ~/.local/xPacks/@micro-os-plus/*/.link`:

```sh
git clone --recurse-submodules <micro-os-plus-iii-smp-suite>
cd micro-os-plus-iii-smp-suite
npm ci
npm --prefix rtos/tests ci
xpm run xpm-link-submodules
xpm run install -C rtos/tests
xpm run link-dependencies --config synthetic-posix-cmake-sys-debug -C rtos/tests
xpm run test --config synthetic-posix-cmake-sys-debug -C rtos/tests
xpm run install --config qemu-cortex-m3-cmake-gcc-debug -C rtos/tests
xpm run link-dependencies --config qemu-cortex-m3-cmake-gcc-debug -C rtos/tests
xpm run test --config qemu-cortex-m3-cmake-gcc-debug -C rtos/tests
```

| Test                                                               | Pass condition                                                 |
| ------------------------------------------------------------------ | -------------------------------------------------------------- |
| generated files (Section 9.5), kernel, ports, devices, tests       | `xcdl-export` plus `cmake-format` leaves no diff               |
| native, debug and release                                          | the same tests and results as before the migration             |
| QEMU Cortex-M3, M7F, 2×M33, RISC-V 32/64                           | passes; the log says which QEMU ran (Section 12.5.1)           |
| every board platform                                               | `build` succeeds                                               |
| one board run by hand, for example `aarch64-rpi4b-cmake-gcc-debug` | `eth-tcp-server` passes: the CRC-32 is equal on host and board |
| `check-groups.sh` (B.9)                                            | 0 undefined configurations in every group                      |
| `check-links.sh` (B.8)                                             | passes in the active checkout, fails in an inactive one        |
| `target-lists.sh` (B.11), before and after Steps 3 to 6            | identical, for every package and platform converted            |
| `which-tools.sh` (B.10) for one QEMU configuration                 | QEMU and the compiler come from the configuration's `xpacks`   |

### 24.6 Risks and how each is held

| Risk                                                                                                                           | Hold                                                                                             |
| ------------------------------------------------------------------------------------------------------------------------------ | ------------------------------------------------------------------------------------------------ |
| a generated `CMakeLists.txt` differs from the hand-written one and changes the build                                           | the `+s`, `+h`, `+d` equivalence check of Steps 3 and 4, before each replacement                 |
| a generator overwrites SMP-specific code in `tests/cmake/`                                                                     | SMP code lives in `rtos/tests/smp/`, never in a generated file (Step 6)                          |
| the global `xpm link` state is shared by two checkouts (Finding 3)                                                             | one active suite per machine, and `check-links` (Step 7)                                         |
| the QEMU compiler version in the name is not the real one (Finding 5)                                                          | print the compiler version in the `setup` log and quote it in every report                       |
| a rename breaks scripts and existing build folders                                                                             | old action and configuration names kept as aliases for one release; build folders are disposable |
| detached heads lose commits (Section 4.2)                                                                                      | switch to the branch before any commit; the verification script (4.4) prints `(detached)`        |
| a pointer is committed before its submodule commit is pushed                                                                   | push the submodule first; the workflows check that every recorded commit exists on its remote    |
| the boards behave differently under `xpm run` than by hand                                                                     | boards outside `ci` and `all`; run by hand and record the result                                 |
| the size of the work: 32 platforms and more than ten xCDL manifests (kernel, five ports, five devices, every test application) | one platform or package per commit, each passing its check; no step is merged half done          |

### 24.7 Order and rollback

Steps 1 and 2 add a repository and change nothing in the existing ones; they can
be deleted without effect on `~/Work_SMP`. Steps 3 to 10 change the kernel, the
ports and the devices, each on a branch of its own, in the order above, and each
is merged only after the acceptance tests of 24.5 pass with it. Steps 3 and 4
replace hand-written files with generated ones, so their rollback is a
`git revert` of one commit per package, and their safety is the equivalence
check, not the revert. Step 6 is the long one and is done platform by platform,
so the project stays buildable after every commit.

### 24.8 Status on 2026-12-02

All the steps were carried out, locally: nothing was pushed to GitHub. The
kernel's commits are on `smp-2026-11-27` (5 + 4 commits after `432cc031`), the
ports' and the devices' on `smp`, and each step has a commit in the SMP suite
(`~/Work_SMP/micro-os-plus-iii-smp-suite`, branch `master`) that records the
pointers. `~/Work_SMP/micro-os-plus-iii` is fast-forwarded to the kernel's last
commit.

| Step  | Kernel commit | Suite commit         | As executed                                                                                                                           |
| ----- | ------------- | -------------------- | ------------------------------------------------------------------------------------------------------------------------------------- |
| 0     | —             | —                    | `cmake-format` installed                                                                                                              |
| 1, 2  | —             | `5915497`, `3df982c` | 18 submodules; ports and devices on `smp`, the kernel on `smp-2026-11-27`; local URLs (the device packages have no GitHub repository) |
| 3     | `52a1a380`    | `dedcdfc`            | the kernel's `xcdl-package.jsonc`; `CMakeLists.txt`, `meson.build` generated                                                          |
| 4     | `305b642b`    | `0d15e4e`            | the five ports and the five device packages, the same way                                                                             |
| 5a    | `ebb14c8a`    | `cfe3a69`            | `synthetic-posix`, `setup`, `link-dependencies`; xpm 0.23.2; the former names as aliases                                              |
| 5b    | `58665b35`    | `b37396f`            | the suite's third-party packages and versions                                                                                         |
| 5c, 6 | `5ae8650f`    | `7b229da`            | the suite's common files and the platform contract of 10.4, for the 32 platforms                                                      |
| 7     | `ef2a5251`    | `9e5be59`            | `xpm link` through `xpm-link-submodules`; `check-links` before every `setup` and `build`                                              |
| 8     | `7c4db2dd`    | `f4aab9f`            | the groups generated from the configuration lists; `check-groups`                                                                     |
| 9     | `3aea937e`    | `ba25fbc`            | the SMP workflows in the suite; the kernel's are the suite's                                                                          |
| 10    | this step     | this step            | version, `CHANGELOG.md`, `README-MAINTAINER.md`, this section                                                                         |

Where the execution differs from 24.4:

- **build-helper.** No published build-helper reproduces the suite's committed
  common files (its default branch is older, `xpack-development` newer and
  changing every day). The files are therefore copied from the suite
  (`rtos/tests` at `efefcc37`), byte for byte, and the build-helper is no longer
  a dependency. The SMP additions are in `tests/cmake/uos-*.cmake` and the
  platforms' own files, not in a new `rtos/tests/smp/` folder; the generator
  does not own those names.
- **The test applications** keep their hand-written `CMakeLists.txt`; the
  `xcdl-test.jsonc` per test application of Step 6 is **not done**, and the
  board tests are still built by `tests/board-tests/`.
- **The equivalence check** of Steps 3 to 7 compared, for the 32 debug
  configurations, every compile and link command (`compile_commands.json`,
  `build.ninja`) and every CTest command, before and after: identical, apart
  from the build sub-folder names that the suite's `tests-main.cmake` uses.
- **The groups** follow the suite's, plus `-boards` for the 15 boards that need
  the hardware (only built). `install-all` and `link-dependencies-all` now cover
  the `all` group, not every configuration.
- **The workflows** of the SMP work are in the suite, not in the kernel: only
  the suite has the ports, the device packages and the third-party packages.
  They run on GNU/Linux and macOS, not on Windows (the synthetic POSIX port of
  the SMP work is not verified there), and they can run on GitHub only after the
  SMP repositories are published.

Acceptance (24.5):

| Test                                             | Result                                                                                                                |
| ------------------------------------------------ | --------------------------------------------------------------------------------------------------------------------- |
| generated files                                  | regenerated without a diff in Steps 3 and 4                                                                           |
| native, debug and release                        | pass: system compiler, xPack GCC and clang (20 tests each)                                                            |
| QEMU Cortex-M0, M3, M7F, 2×M33                   | pass, debug and release                                                                                               |
| QEMU RISC-V 32 and 64                            | pass, debug and release (17 tests each)                                                                               |
| QEMU AArch32/AArch64 Pi Zero 2 W, Pi 3 B, Pi 4 B | pass, with the intermittent failures below                                                                            |
| every board platform                             | builds                                                                                                                |
| a board run by hand                              | **not repeated** after the migration                                                                                  |
| `check-groups`                                   | 0 undefined names in every group; catches an undefined one                                                            |
| `check-links`                                    | passes in the active checkout; failed, as intended, while the links pointed into `~/TMP` and the old Desktop checkout |
| `target-lists` equivalence                       | the command comparison above                                                                                          |
| `which-tools`                                    | QEMU and the cross compiler from the configuration's `xpacks/.bin`                                                    |
| a fresh clone                                    | the steps of `test-ci.yml`, except the cache deletion: all pass (12 configurations, debug and release)                |

Findings during the work:

1. The suite's `scripts/get-libraries-paths.mjs` needs `glob` 14; with the
   `glob` 7 of the former tests project the native RPATH was empty and the xPack
   clang builds could not start a test. The tests project now has the suite's
   npm dependencies.
2. The CMSIS RTOS validator fails now and then under QEMU on the Pi 3 B and the
   Pi 4 B (message and mail queue checks), and `smp-pipeline-test-qemu` on the
   AArch32 Pi Zero 2 W hangs now and then (2 of 3 runs at 1000 s, then a pass in
   30 s). The images are the same as before the migration; the hang is worth its
   own investigation.
3. `raspberrypi-pico` links `@xpack-3rd-party/raspberrypi-pico-sdk`, which has
   no submodule and no development link on this machine; the configuration
   builds with the installed release.
4. `CLAUDE.md` named `test-qemu-cortex-latest`, which did not exist; it exists
   now as a former name, and `check-groups` checks every former name.

Open: the board run by hand (for example the Pi 4 B `eth-tcp-server`), the
`xcdl-test.jsonc` of the test applications, publishing the repositories (then
the workflows can run), and Windows.

## 25. Results and lessons learned

The plan of Chapter 24 was carried out on 2026-12-02 (section 24.8); the
emulated tests passed that day, and the boards were run by hand on 2026-12-03.
This chapter records what came out of the work and what it taught, step by step,
so that the next migration of this kind, and the publishing still ahead, start
from it. The list of what remains is `TODO.md` in the SMP suite.

### 25.1 What the work produced

- **The SMP suite**, `~/Work_SMP/micro-os-plus-iii-smp-suite`, branch `master`:
  a new repository, not a fork of this one. Its first commit (`5915497`) copies
  this suite's tracked files at `5001966` and adds 18 submodules:

  | Group               | Submodules                                                              | Source                                                             | Branch                                               |
  | ------------------- | ----------------------------------------------------------------------- | ------------------------------------------------------------------ | ---------------------------------------------------- |
  | the kernel          | `rtos/`                                                                 | `~/Work_SMP/micro-os-plus-iii` (fork `dan-maio/micro-os-plus-iii`) | `smp-2026-11-27`                                     |
  | the ports           | `targets/architectures/{cortexm,synthetic-posix,aarch32,aarch64,riscv}` | the local clones of the `dan-maio` forks                           | `smp`                                                |
  | the device packages | `targets/devices/{bcm283x,rk3506,rp2xxx,stm32f4,storage}`               | local repositories only                                            | `smp`                                                |
  | third party         | the six packages of this suite, and lwIP                                | GitHub                                                             | this suite's commits; lwIP at `STABLE-2_2_1_RELEASE` |

- **The five device packages became repositories.** In `smp2` they were plain
  folders (`common/`, `aarch32/`, `cortexm/`); `git subtree split` extracted
  each with the commits that touched it, back to 2026-10-06. Each repository was
  set to its split result (08:57), cloned by the suite (08:59), and pulled back
  the suite's Step 4 commit (09:54). The suite's copy and the standalone
  repository are at the same commit.
- **The kernel, the ports and the devices** have their `CMakeLists.txt` and
  `meson.build` generated from `xcdl-package.jsonc`; the tests project has the
  suite's names, groups, common files, links and workflows (Steps 3 to 10).
- **Everything is local.** The kernel is ahead of `origin`, the ports' and
  devices' commits are not pushed, the device packages and the SMP suite have no
  GitHub repository, and the submodule URLs are local paths. The workflows
  cannot run until that changes.

### 25.2 Test results

**Emulated and built, 2026-12-02** (the acceptance of 24.5, in 24.8): native
debug and release with three compilers, QEMU Cortex-M0, M3, M7F, 2×M33, RISC-V
32 and 64, and the QEMU Pi platforms pass; every board platform builds; a fresh
clone runs the CI steps (12 configurations, debug and release).

**The boards by hand, 2026-12-03**, debug builds, every hardware test of each
board, the PC's side beside them:

| Board                    | Tests passed          | PC side                                                                                 |
| ------------------------ | --------------------- | --------------------------------------------------------------------------------------- |
| `aarch64-rpi4b`          | 21                    | Ethernet TCP echo (CRC-32 equal), USB 16 MiB round trip                                 |
| `cortexm-pico2`          | 21                    | USB CDC and HID (`usb-host.py`, started by hand)                                        |
| `riscv-pico2`            | 21                    | USB CDC and HID (started by CTest)                                                      |
| `aarch32-rpi-zero-2w`    | 18                    | Wi-Fi TCP echo, USB 1 MiB (`send_file.py`)                                              |
| `aarch64-rpi-zero-2w`    | 18                    | the same                                                                                |
| `aarch32-luckfox-lyra`   | 21, over several runs | USB echo 1 MiB (`smp_test6`), USB to the SD card (`smp_test7`)                          |
| `riscv-visionfive2-lite` | 26                    | Ethernet and Wi-Fi RAM disk 2 MiB (SHA-256 equal), USB CDC 1 MiB, also through the eMMC |
| `riscv-mangopi-mq-pro`   | 18                    | Wi-Fi RAM disk 2 MiB                                                                    |
| `riscv-milkv-duo`        | 20                    | USB CDC and HID                                                                         |
| `riscv-ch32v307-evt`     | 9                     | USB HS stream 1 MiB (1.7 MB/s each way)                                                 |

That is 193 hardware tests on 10 board configurations and four architectures, on
4, 3, 2 and 1 cores. Not run yet: the release builds, the Pi 3 B, and the
remaining Cortex-M and Pico boards.

**Problems found, and where they stand:**

| Problem                                                                               | Cause                                                                                                                                                      | Status                                                                                |
| ------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------- |
| `smp-pipeline-test-qemu` on the AArch32 Zero 2 W stalls about 1 run in 30             | QEMU: its main loop misses a wake-up while every vCPU waits in `WFI`; present in every QEMU tried, up to master 11.1.92; hidden by slirp's default network | `TODO.md` item 5; not reported upstream yet                                           |
| the CMSIS RTOS validator fails now and then under QEMU (Pi 3 B, Pi 4 B)               | probably QEMU timing                                                                                                                                       | a rerun passes; not investigated                                                      |
| on the Lyra, in one full run, the 7 tests after `smp_test5` could not be loaded       | not found: the board's debug state after `smp_test5`                                                                                                       | each passes alone, and in the same order on a rerun                                   |
| `smp_test7` on the Lyra never completes a file that is a multiple of 512 bytes        | its gadget queues a 64 KiB read and waits for a short packet                                                                                               | a test bug, open                                                                      |
| on the VisionFive 2 Lite's Wi-Fi the PC's first connection fails ("No route to host") | the first ARP exchange after the join is lost, in every run                                                                                                | the PC's client retries (`wifi_fs.py`, kernel `c39aa09b`); the cause is open          |
| the VisionFive 2 Lite's Ethernet links at 100 Mb/s                                    | known: the link falls back to 100 Mb/s on the cable and switch port in use; the kernel's `c8636f93` (2026-11-29) made the GMAC work at 10/100 Mb/s for it  | the 1000 Mb/s path not re-run since that change; needs a link that negotiates gigabit |

### 25.3 Lessons from the migration steps

1. **Copy, do not regenerate, what you cannot reproduce.** No published
   build-helper produces this suite's committed common files, so they were
   copied byte for byte and the build-helper stopped being a dependency. A
   generator that drifts every day is not a basis for an equivalence check.
2. **The equivalence check is the safety, not the revert.** Replacing
   hand-written `CMakeLists.txt` with generated ones was accepted only after
   comparing every compile, link and CTest command of the 32 debug
   configurations, before and after (`compile_commands.json`, `build.ninja`,
   `ctest -N -V`). Identical commands are a stronger statement than "the tests
   still pass".
3. **Put local additions where the generator does not write.** The plan put the
   SMP code in a new `rtos/tests/smp/` folder; the generator turned out not to
   own the names `tests/cmake/uos-*.cmake` and the platforms' own files, so they
   went there instead. Check which names a generator owns before choosing a
   layout.
4. **A dependency's major version can silently change the build.** With the
   former tests project's `glob` 7, the suite's `get-libraries-paths.mjs`
   produced an empty RPATH and the xPack clang builds could not start a test.
   Take the reference project's npm dependencies with its scripts.
5. **Links are machine-wide state.** `xpm link` registers one checkout per
   package for the whole machine. `check-links` caught links still pointing into
   `~/TMP` and into an old Desktop checkout: without it, one suite would have
   built and tested the other's sources. Keep one active suite, and run
   `xpm run xpm-link-submodules` again when switching.
6. **Generate the lists, then check them.** The test groups generated from the
   configuration lists, with `check-groups`, found a group named in `CLAUDE.md`
   that never existed.
7. **Local submodule URLs work, at a price.** Git needs
   `-c protocol.file.allow=always`; a fresh clone works only on this machine;
   and each device package exists twice (the standalone repository and the
   suite's copy), which must be kept in step by hand. Publishing removes all
   three.
8. **`git subtree split` keeps the history.** The device packages came out of
   `smp2` with their original commits and dates, so nothing was lost by turning
   folders into repositories.

### 25.4 Lessons from the tests

**Emulation**

9. **An intermittent failure needs statistics, and a comparison.** The QEMU
   stall happens about once in 30 runs: `ctest --repeat until-fail:30`, run many
   times, was the only reliable measure, and running the `smp2` image of
   2026-11-24 under the same QEMU proved the migration was not the cause.
10. **Compare QEMU builds feature for feature.** A locally built QEMU master
    passed 160 of 160 runs and looked like a fix; it had slirp, which the xPack
    builds do not, and its default network kept the main loop awake. With
    `-nic none`, or built without slirp, it stalled too. The first conclusion,
    "fixed upstream", was wrong, and so was the bisect built on it.

**Hardware: the harness**

11. **A reset step must prove the reset happened.** The reset fixture passed as
    soon as OpenOCD found the JTAG chain. With a probe whose USB link lost
    commands, the watchdog write was never done, the next test was loaded over
    the running one, and it failed with a data abort that looked like a kernel
    bug. The fixture now fails, after three tries, when OpenOCD reports what
    only a failed session prints (kernel `202d7fd5`).
12. **Validate a stricter check against every board's good logs.** The first
    version of that check rejected `Could not read DSCR register`, which every
    good Lyra reset prints: all its tests became "Not Run". It was checked
    against 58 good Pi logs only; the Lyra's log was the missing case (kernel
    `2629b3c0`).
13. **Check the probe before a long run.** A few `init; shutdown` sessions show
    a bad USB link at once. On the Zero 2 W the link failed in bursts after the
    probe was moved to another hub, and only moving it back helped.
14. **Register the PC's side in CTest.** Where `HOST_COMMAND` is registered
    (VisionFive 2 Lite, MangoPi, Duo, CH32V307, the RISC-V Pico 2) the whole
    board ran in one pass. Where the PC's side was started by hand (the Lyra's
    USB tests, the Cortex-M Pico 2) it was started against the wrong test, with
    the wrong file, or too late.
15. **A network client should retry its first connection.** On a weak or
    just-joined Wi-Fi link the first ARP exchange may be lost; one retry turns a
    false failure into a pass.

**Hardware: what is not in Git**

16. **Write down every prerequisite outside the repositories.** The runs needed
    things no repository holds:
    - the Wi-Fi firmware of the VisionFive 2 Lite (AIC8800) and of the MangoPi
      (RTL8723D), without which the Wi-Fi tests are silently not built;
    - the WCH OpenOCD (CH32V307) and the Raspberry Pi OpenOCD (the RP2350's
      RISC-V cores), not the xPack one;
    - the probe choice (`PROBE=cmsis-dap` on the Zero 2 W,
      `UOS_VF2_PROBE=picoprobe` on the VisionFive 2 Lite);
    - the Wi-Fi network, set at configure time;
    - the wiring: the CH32V307's USB HS port P6, the MangoPi without its microSD
      card, the Duo booted from its SD card.

    They are listed per board in `TODO.md` item 1.

17. **Small tool details cost hours.** `python3 -I` drops the script's own
    folder from `sys.path`, so a host script importing its sibling failed; and
    the system CMake reconfiguring an xPack build folder fails on `FindPython`
    (use `xpm run build`, or the cache's `CMAKE_COMMAND`).
18. **USB transfer sizes matter.** A device that queues a long read completes it
    only when it is full or a short packet arrives; a file that is an exact
    multiple of the packet size needs a zero-length packet, or the transfer
    never ends.

### 25.5 What remains

In the order of `TODO.md`: the release builds and the remaining boards;
publishing (the repositories, then GitHub URLs in `.gitmodules`, then the
workflows can run); the `xcdl-test.jsonc` of the test applications; Windows; the
QEMU stall (a report upstream to be decided); and the removal of the former
names after one release.
