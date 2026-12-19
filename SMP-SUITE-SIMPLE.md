# The SMP suite in simple steps

Two recipes, nothing else:

- **A. Fresh clone**: get the SMP suite on a machine, ready to test.
- **B. Update**: take the newest upstream suite and the newest `dan-maio`
  repositories into the SMP suite, test, and publish.

The explanations behind every command are in `SMP-SUITE-FROM-UPSTREAM.md`.

## The pictures

### From the upstream suite to a fresh clone folder

```text
 ON GITHUB                                        ON YOUR MACHINE

 micro-os-plus/micro-os-plus-iii-suite            (upstream)
   development ─┐
                │ merged into smp (recipe B)
                ▼
 dan-maio/micro-os-plus-iii-suite                 (the fork)
   smp ──────────── A1: git clone -b smp ───────► micro-os-plus-iii-suite/
                         --recurse-submodules     │
                                                  │  the suite's own files:
                                                  ├─ package.json, README.md,
                                                  │  .gitmodules  (upstream's,
                                                  │  with the SMP entries)
                                                  ├─ README-SMP.md,
                                                  │  SMP-SUITE-*.md,
                                                  │  smp-merge-upstream.sh (SMP)
                                                  │
                                                  │  the submodules:
 dan-maio/micro-os-plus-iii ────────────────────► ├─ rtos/       kernel and
   (branch smp-2026-11-27)                        │              rtos/tests
 dan-maio/micro-os-plus-iii-<port> ─────────────► ├─ targets/architectures/
   cortexm, posix-arch, aarch32,                  │    cortexm, synthetic-posix,
   aarch64, riscv  (branch smp)                   │    aarch32, aarch64, riscv
 dan-maio/micro-os-plus-iii-devices-<name> ─────► ├─ targets/devices/
   bcm283x, rk3506, rp2xxx, stm32f4,              │    bcm283x, rk3506, rp2xxx,
   storage  (branch smp)                          │    stm32f4, storage
 micro-os-plus/...-qemu-cortexm-xpack, ─────────► │    qemu-cortexm,
   device-stm32*-cubemx-xpack (4)                 │    stm32*-cubemx (4)
 micro-os-plus/micro-os-plus-iii-tests-xpack ───► ├─ tests/sources/
 xpack/npm-packages-helper, ────────────────────► ├─ helpers/top, helpers/tests
   micro-os-plus/build-helper-xpack               │
 xpack-3rd-party/*-xpack (6), ──────────────────► ├─ external/
   lwip-tcpip/lwip                                 └─ 3rd-party/lwip/
```

The arrows from `dan-maio` are the SMP work; all the others are upstream's, as
upstream's suite has them. One `git clone` brings everything: each submodule at
the commit that `smp` records.

### The update (recipe B)

```text
 ON GITHUB                                ~/Work_SMP/micro-os-plus-iii-suite
                                          (your clone, branch smp)

 micro-os-plus/micro-os-plus-iii-suite
   development ─── B2: git fetch upstream ─► upstream/development
       │                                          │
       │ B3: git push  (copy)                     │ B4: ./smp-merge-upstream.sh
       ▼                                          ▼
 dan-maio/micro-os-plus-iii-suite              smp + upstream
   development, master  (copies)                 (merged, not committed)
                                                  │
 dan-maio/ 11 repositories ── B5: newest ───────► │ rtos, 5 ports, 5 devices
   (kernel, 5 ports, 5 devices)  commits          │
                                                  │ B6: test
                                                  │ B7: git commit
   smp  ◄──────────── B7: git push origin smp ────┘
```

Three rules:

1. `smp` is upstream plus the SMP work. It takes upstream **only by merging**.
2. The fork's `development` and `master` are **copies** of upstream's. Never
   commit to them.
3. One machine has **one active suite**: the last folder where
   `xpm run xpm-link-submodules` ran. Tests run only in the active suite.

You need `git`, `node`, `npm`, and `xpm` 0.23.2 or later
(`npm install --global xpm`). `xpm` downloads the compilers and QEMU itself.

---

## A. Fresh clone

### A1. Clone

```sh
cd ~/Work_SMP
git clone -b smp --recurse-submodules \
  https://github.com/dan-maio/micro-os-plus-iii-suite.git
cd micro-os-plus-iii-suite
```

`-b smp` matters: without it you get `master`, which is upstream without the SMP
work. If `~/Work_SMP/micro-os-plus-iii-suite` already exists, you do not need a
fresh clone: use recipe B, or clone into another folder.

### A2. Install and link

```sh
npm install
npm --prefix rtos/tests install
xpm run xpm-link-submodules          # this folder becomes the active suite
cd rtos/tests
xpm install
xpm run install-ci
xpm run link-dependencies-ci
xpm run check-links
```

You should see, at the end:
`all links point into <this folder> or into the store`.

### A3. Test

```sh
xpm run test-ci > test.log 2>&1
grep -E 'tests passed|\*\*\*Failed' test.log
```

You should see only lines that say `100% tests passed`.

`ci` is the quick set (12 configurations, minutes). For everything that runs
without a board, use `latest` instead of `ci` in the three commands of A2 and A3
(36 configurations, about 80 minutes).

Done.

---

## B. Update

Work in your usual clone, `~/Work_SMP/micro-os-plus-iii-suite` (made with recipe
A). Run the steps in order, in one terminal.

### B1. Start clean

```sh
cd ~/Work_SMP/micro-os-plus-iii-suite
git switch smp
git pull --ff-only origin smp
git status --short
```

You should see: nothing after `git status --short`. If files are listed, commit
or discard them first.

### B2. See what upstream has new

```sh
git remote add upstream https://github.com/micro-os-plus/micro-os-plus-iii-suite.git 2>/dev/null
git fetch upstream
git log --oneline smp..upstream/development
```

The last command lists upstream's new commits. **Nothing listed**: skip B3 and
B4, go to B5.

Lines like `Could not access submodule '…'` are harmless.

### B3. Copy upstream into the fork's mirror branches

```sh
git push origin upstream/development:refs/heads/development
git push origin upstream/master:refs/heads/master
```

### B4. Merge upstream

```sh
./smp-merge-upstream.sh
```

The script does the whole merge, and **never commits**:

1. it checks that you are on `smp`, with a clean working tree;
2. it merges upstream's `development` (Git's conflicts are expected);
3. it takes upstream's version of its four files (`.gitmodules`, `package.json`,
   `README.md`, `.claude/project.md`);
4. it puts the `dan-maio` repositories and lwIP back into `.gitmodules`;
5. it keeps the SMP kernel and ports at the commits `smp` had;
6. it brings every submodule in;
7. it checks the result.

You should see, at the end:

```text
ok: no conflict left
ok: .gitmodules keeps every SMP entry
ok: every submodule at its recorded commit
=== The merge is ready, not committed
```

An `info:` line lists an entry that upstream changed itself (for example a
renamed repository); that is normal. A `FAIL:` line means the merge is not
ready: the line says what is wrong. Fix it (`SMP-SUITE-FROM-UPSTREAM.md` section
5.3), or give up with `git merge --abort`. In particular, when upstream changed
its root npm dependencies the script stops with `package-lock.json` unmerged:
take upstream's lock (`git checkout upstream/development -- package-lock.json`
and `git add package-lock.json`) before testing; `npm install` updates it. The
same steps, as separate commands, are block B of
`SMP-SUITE-FROM-UPSTREAM.md` section 7.1.

### B5. Take the newest dan-maio commits

```sh
SMP_PATHS="rtos targets/architectures/cortexm targets/architectures/synthetic-posix
  targets/architectures/aarch32 targets/architectures/aarch64 targets/architectures/riscv
  targets/devices/bcm283x targets/devices/rk3506 targets/devices/rp2xxx
  targets/devices/stm32f4 targets/devices/storage"
node maintenance/scripts/update-submodules.mjs $SMP_PATHS
git submodule update --init --recursive
```

You should see each of the 11 folders reported as `current` (already the newest)
or `outdated` (moved to the newest commit of its branch).

### B6. Test

```sh
npm install
npm --prefix rtos/tests install
xpm run xpm-link-submodules
cd rtos/tests
xpm install
xpm run install-latest
xpm run link-dependencies-latest
xpm run check-groups
xpm run check-links
xpm run test-latest > ../../test.log 2>&1
grep -E 'tests passed|\*\*\*Failed' ../../test.log
cd ../..
```

You should see only lines that say `100% tests passed` (36 lines, about 80
minutes). If a test fails, **stop here**: do not commit. To undo the merge:
`git merge --abort`.

### B7. Commit and publish

```sh
# Only if B4 ran (upstream had new commits):
git add package-lock.json
git commit -m "Merge upstream development into smp"

# If B5 moved something:
git add $SMP_PATHS
git commit -m "update submodules"

git push origin smp
```

A commit with nothing to commit says so; that is fine. GitHub then runs the
tests again (`gh run list -R dan-maio/micro-os-plus-iii-suite -b smp -L 1`); the
GNU/Linux jobs decide, the macOS jobs do not.

Done.

---

## If something goes wrong

| What you see                                       | What to do                                                                                                   |
| -------------------------------------------------- | ------------------------------------------------------------------------------------------------------------ |
| `check-links` says a link points to another folder | Run `xpm run xpm-link-submodules` at the root of this suite, then again `xpm run check-links -C rtos/tests`. |
| B3 is refused (`non-fast-forward`)                 | Someone committed to the fork's `development` or `master`. Stop and find out what.                           |
| B5 says a folder has uncommitted or unpushed work  | Finish and push that work in the repository first, then run B5 again.                                        |
| One QEMU test fails, and passes when run again     | Known (`TODO.md` items 5 and 6). Run that configuration again: `xpm run test-<platform>-cmake-gcc`.          |
| You want to give up the merge                      | `git merge --abort`, then `git submodule update --init --recursive`.                                         |
