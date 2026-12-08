# Consistency check

Date: 2026-12-07 23:31, on branch `development`, commit `b379a57`.

Scope: the four STM32CubeMX device packages of the suite, compared with
each other, and their READMEs, instruction files (`CLAUDE.md`,
`.claude/project.md`), and skills (`.claude/skills/`, to which
`.github/skills` is a link), checked against the files they describe;
also the statements of the suite about these packages (`README.md`,
`.claude/project.md`, `targets/README.md`), and the packages that pin
their releases (the µTest++ tests and `rtos/tests`).

| Folder                                 | Commit read | Branch              |
| -------------------------------------- | ----------- | ------------------- |
| `targets/devices/stm32f411ret6-cubemx` | `4324fb0`   | `xpack-development` |
| `targets/devices/stm32f767zit6-cubemx` | `654c6e8`   | `xpack-development` |
| `targets/devices/stm32h533ret6-cubemx` | `f4f9be4`   | `xpack-development` |
| `targets/devices/stm32h745zit6-cubemx` | `0124988`   | `xpack-development` |

All four submodules are clean, and in step with `origin`. The
`stm32cubemx/` folders were checked only for the µOS++ customisations
(the `USER CODE` sections of `main.c`) and the interrupt handlers that
the documentation describes; the `.svd` files were not checked.

Earlier report: `CONSISTENCY-CHECK-1.md`; 27 problems, 26 fixed and 1
withdrawn, none open, so none carried over. The fixes were verified
again: the files common to the four packages are identical after
replacing the device names (except the device data of `.claude/` and
the H745 dual-core texts), and the `npm pack` content matches the list
of README-MAINTAINER.

Summary: 12 problems (1 open, 10 fixed, 1 withdrawn): 2 functional
(#1, #2), 9 documentation (#3 to #11), and 1 name (#12).

The most serious is #1: the released versions of the F767, H533, and
H745 packages (`v1.0.0`) do not build with `-Werror`, and the H745 one
lacks the library names that the µTest++ platforms link, while the
µTest++ tests and `rtos/tests` pin exactly these versions.

Questions for the maintainer:

- #1: which versions should the next releases have (F767 and H533
  `1.0.1` or `1.1.0`; H745 `2.0.0`, since its library names changed)?

## Note on generated files

- `#7` and `#8` concern generated files: `.npmignore` (template
  `npm-packages-helper/templates/common/.npmignore-liquid`) and the
  `git-pull-helper` script of `package.json` (merged from
  `helpers/top/templates/common/_micro-os-plus/package-merge-liquid.json:48`,
  and the same line of `_micro-os-plus-iii`).
- The other items are in files owned by the packages (`README.md`,
  `maintenance/docs/README-MAINTAINER.md`, the `.claude/` files, and
  `stm32cubemx/` inside a `USER CODE` section), or by the suite
  (`.claude/project.md`).

## 1. Functional consistency

- **#1 — The released versions are older than the documentation and
  than the consumers expect.** [internal] [confirmed] The install
  commands of the READMEs (`README.md:64`) name `#v1.0.2` (F411) and
  `#v1.0.0` (the others), and the consumers pin the same tags:
  `micro-test-plus-xpack.git/tests/package.json:69-72` and
  `rtos/tests/package.json:51-54`. But:
  - in the F767, H533, and H745 packages, `v1.0.0` has no `return 0;`
    in `cubemx_main()` (`git show v1.0.0:stm32cubemx/Core/Src/main.c`,
    and `CM7/`, `CM4/` for the H745), which fails with
    `-Werror=return-type` (CONSISTENCY-CHECK-1 #1); the µTest++
    platforms build with `-Werror` (for example
    `micro-test-plus-xpack.git/tests/platforms/nucleo-h745zi-cm7-cubemx/CMakeLists.txt:61`);
  - in the H745 package, `v1.0.0` defines
    `micro-os-plus::stm32cubemx-*`, while the README documents, and
    the µTest++ `nucleo-h745zi-cm7-cubemx*` platforms link,
    `micro-os-plus::stm32cubemx-cm7-*` (and `-cm4-*`), which exist
    only after the tag.

  The consumers therefore build only with the packages linked
  (`xpm link`). Release the four packages (18 to 23 commits each
  since the tags of the READMEs), the H745 one as a new major version,
  then update the install commands of the READMEs and the pins of the
  consumers.

- **#2 — The F767 `main.c` repeats the start of the `USER CODE 0`
  section.** [internal] (fixed)
  `stm32f767zit6-cubemx/stm32cubemx/Core/Src/main.c:55-59`
  has `/* Private user code ---...*/` and `/* USER CODE BEGIN 0 */`
  twice, the second pair inside the section; the F411, H533, and H745
  files have them once. STM32CubeMX finds the sections by these
  markers, so a nested `BEGIN` marker may confuse the next
  regeneration (not verified). Remove lines 58-59, which are inside
  the section and therefore safe to edit.
  Fixed in `0312d9f` (F767): removed the duplicated lines.

## 2. Documentation

### `README.md` (all four packages)

- **#3 — The "Branches" section names a `master` branch that does
  not exist.** [internal] (fixed)
  `README.md:100` says "Apart from the unused
  `master` branch, there are two active branches"; the repositories
  have only `xpack` and `xpack-development` (`git branch -r`). Remove
  the reference to `master`.
  Fixed in `e744df2` (F411), `bb72372` (F767), `629d2c3` (H533), and
  `2916363` (H745): removed it.

- **#4 — The sentence about other build systems has nothing after
  it.** [internal] (fixed)
  `README.md:147` (H745 `:148`) says "For other build
  systems, consider the following details:", followed only by the
  "CMake" section. Either remove the sentence, or list the details
  (the source and include folders, and the definitions, which are in
  `stm32cubemx/cmake/stm32cubemx/CMakeLists.txt` or
  `stm32cubemx/<core>/mx-generated.cmake`).
  Fixed in `e744df2` (F411), `bb72372` (F767), `629d2c3` (H533), and
  `2916363` (H745): listed the files and variables, and the
  `stm32*_it.c` exclusion.

### `maintenance/docs/README-MAINTAINER.md` (all four packages)

- **#5 — The `CHANGELOG.md` procedure is stale.** [internal] (fixed)
  Lines 83-88 say to "add a new entry like _\* v1.0.0_" by hand;
  `CHANGELOG.md` now has `## <date>` sections with `- <hash> <subject>`
  items, which `npm run update-changelog` adds from the Git log. Describe
  the script, and how a release is marked in the file.
  Fixed in `e744df2` (F411), `bb72372` (F767), `629d2c3` (H533), and
  `2916363` (H745): described `update-changelog`.

- **#6 — The version step is garbled.** [internal] (fixed)
  Lines 63-65 say "add an extra field in the pre-release field, and
  initially also add `.pre`, for example `1.0.0-pre`"; the example has
  no extra field, and `-pre` is not `.pre`. Say what the version should
  be during development (for example `1.0.1-pre`).
  Fixed in `e744df2` (F411), `bb72372` (F767), `629d2c3` (H533), and
  `2916363` (H745): the next patch with `-pre` is the example.

- **#7 — The `npm pack` step says to adjust a generated file.**
  [internal] (fixed)
  Line 101 says "possibly adjust `.npmignore`"; `.npmignore`
  carries a `DO NOT EDIT` header, and is regenerated from the
  `npm-packages-helper` template. Say that the template, or a `files`
  list in `package.json`, must be changed instead.
  Fixed in `e744df2` (F411), `bb72372` (F767), `629d2c3` (H533), and
  `2916363` (H745): say that the template is fixed.

### `package.json` (all four packages)

- **#8 — The `git-pull-helper` script pulls the wrong helper.**
  [internal] (fixed)
  `package.json:52` runs
  `git -C ${HOME}/Work/micro-os-plus/build-helper-xpack.git pull`, the
  helper of the tests; these packages use `npm-packages-helper`
  (`README-TOP-COMMONS.md`), and have no tests. The script is merged
  from `helpers/top/templates/common/_micro-os-plus/package-merge-liquid.json:48`
  (and `_micro-os-plus-iii`); question for the maintainer: emit it only
  for projects with a tests package (`hasFolderTestsPackage`), or pull
  `npm-packages-helper` instead.
  Fixed in `df17837` (`helpers/top`, the three templates), and in
  `19c35d8` (`helpers/tests`), `9d14458a` (`rtos`), `d8a550b`
  (`qemu-cortexm`), `d89e4f5` (`tests/sources`), `a8b8aeead`
  (`arm-cmsis-core`), `320ffda` (F411), `2cc9635` (F767), `c3bbe51`
  (H533), `9d2cb78` (H745), and `d3e1d99` (the suite): the maintainer
  decided to remove the script from all the templates and packages,
  instead of emitting it conditionally.

### The `README.md` and `.claude/` files (F767, H533, H745)

- **#9 — The documentation says that the RTOS tests use the F767,
  H533, and H745 packages, which they do not.** [internal] (fixed)
  The
  "Status" section of `README.md:129-131`, `.claude/project.md:53-55`,
  and `.claude/skills/project.md:26-27` (H745: `:130-132`, `:55-56`,
  and `:27-28`) say that the package is used
  by the `nucleo-f767zi`, `nucleo-h533re`, or `nucleo-h745zi` platform
  of `rtos/tests`. But `rtos/tests/platforms/` has no `nucleo-h533re`
  folder, and the `nucleo-f767zi` and `nucleo-h745zi` platforms build
  their own copies (`add_subdirectory ("stm32f767cubemx")` in
  `nucleo-f767zi/CMakeLists.txt:25`, and `("stm32h745cubemx")` in
  `nucleo-h745zi/CMakeLists.txt:24`); only
  `nucleo-f411re` links the package
  (`nucleo-f411re/device/CMakeLists.txt:53-54`). The suite table is
  correct (`.claude/project.md:42-44`). The text was introduced by the
  fixes of CONSISTENCY-CHECK-1 #11 and #12. Name only the µTest++
  platforms in the three packages; the `.claude/project.md` rule on
  testing then names the platforms that can check a change. The pins
  of `rtos/tests/package.json:52-54` are unused for now.
  Fixed in `bb72372` (F767), `629d2c3` (H533), and `2916363` (H745):
  only the µTest++ platforms are named, and the RTOS tests are described
  as they are.

### The suite (`.claude/project.md`)

- **#10 — The layout table names devices that the suite does not
  have.** [internal] (fixed)
  `.claude/project.md:96` describes `devices/` as
  "the MCU and SoC definitions (STM32F411, Pico 2)"; there is no Pico 2
  device, and the folder holds `qemu-cortexm` and the four STM32
  packages (`targets/README.md:10` is correct). Update the example.
  Fixed in `e7a40ed`: the row lists the devices of the suite.

- **#11 — The text does not say where the device libraries are
  defined.** [internal] (fixed) `.claude/project.md:102` gives
  `micro-os-plus::device-stm32f411re` as the specific name by which a
  platform links its device; the F411 package defines no such target,
  only `micro-os-plus::stm32cubemx-*`.
  Fixed in `e7a40ed`: the text says that the test platforms define the
  device libraries, linking the `micro-os-plus::stm32cubemx-*` libraries.
  The first version of this item said that the name does not exist; it
  does, in the µTest++ test platforms (`device-stm32f411re/CMakeLists.txt`),
  so only the missing explanation was a problem.

## 3. Names

- **#12 — The four packages are generated as a different kind of
  project from the other µOS++ IIIe submodules.** [internal] (withdrawn)
  `package.json:43` of the four runs `generate-top-commons.mjs
--micro-os-plus`; `rtos/package.json:43` and
  `targets/devices/qemu-cortexm/package.json:43` use
  `--micro-os-plus-iii`. Today the two templates differ only in the
  `generate-top-commons` option and in one condition
  (`_micro-os-plus/package-merge-liquid.json:58`), and the skills are
  identical, so the effect is small.
  Withdrawn: the four packages are intended for both µOS++ IIIe and
  the future µOS++ IVe (currently identified as `micro-os-plus`), so
  they keep `--micro-os-plus`.

## 4. Verified as consistent

- The four packages have the same file set, apart from the SVD files
  (two per core); after replacing the device names, all the common
  files are identical, except `.claude/project.md` and
  `.claude/skills/project.md` (device data, correct apart from #9),
  the H745 dual-core texts of `README.md`, `README-CUBEMX.md`, and
  `CMakeLists.txt`, the `CHANGELOG.md` entries, and the versions.
- `package.json`: `name`, `description`, `repository`, `homepage`, and
  `bugs` match the repository and the device; the `xpack.actions` are
  `clang-format --skip`, `cmake-format --ignore "**/stm32cubemx/**"`,
  and `jsonc-format --skip`; no `xcdl-export` and no `prettier` action.
- `npm pack --dry-run` (F411) lists exactly `package.json`,
  `README.md`, `LICENSE`, `CHANGELOG.md`, `CMakeLists.txt`,
  `stm32cubemx/`, and `svd/`, as README-MAINTAINER says.
- The CMake targets named in each README, and in the header comment of
  each `CMakeLists.txt`, are defined; `stm32*_it.c` is excluded from
  all the libraries, as the comment and README-CUBEMX say.
- The `USER CODE 0` and `USER CODE WHILE`/`3` sections of the five
  `main.c` files have the `#define main cubemx_main`, the comment, the
  commented `while (1)`, and the `return 0;` that README-CUBEMX shows
  (apart from #2, and from blank lines).
- README-CUBEMX: the `stm32cubemx.ioc` name, the `stm32*_it.c` paths,
  the handler lists (nine core handlers, and `EXTI15_10_IRQHandler`
  for the H745 CM7), and the µTest++ platform names are correct.
- `svd/README.md`: the DFP packs and versions, the system peripherals
  files (in `architecture-cortexm-xpack`, `svd/`), and the schema
  (`3rd-party/arm/arm-cmsis-core/CMSIS/Utilities/CMSIS-SVD.xsd`)
  exist.
- `CLAUDE.md` and the skills: no xcdl section and no xcdl skill; the
  C++ rules, the `tests` commands, and the review skills that do not
  apply are overridden by `.claude/project.md` and the `project.md`
  files of the skills; the repository names in the skills are correct.
- The suite: `.gitmodules`, the table of `.claude/project.md`, the list
  and the `xpm link` commands of `README.md`, and `targets/README.md`
  name the four packages, with the right repositories, npm names, and
  CMake targets.

## 5. Proposed next steps

1. Release the four packages, and update the install commands of the
   READMEs and the pins of the consumers (#1); the only open item.
