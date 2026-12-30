# Every command, from an empty ~/Work_SMP to the tests

The commands that made the µOS++ IIIe SMP suite in `~/Work_SMP`, and the ones
that use it, one by one, in the order they are run. They are taken from the
records of the sessions that did the work (2026-12-04 to 2026-12-13) and from
the procedures they followed (`HOWTO.md`, `SMP-SUITE-FROM-UPSTREAM.md`).
Commands that only looked at something (listings, `git log`, `grep`) are left
out.

- Part 1 is **history**: how the repositories were put on GitHub, once, on
  2026-12-04. It is not repeated.
- Parts 2 to 4 make a working `~/Work_SMP` from nothing. **To start again from
  scratch, these are the commands.**
- Parts 5 to 8 are the everyday work: update from upstream, test on QEMU and
  on the boards, change a repository, write the documents.

Where each repository comes from is `HOWTO.md` section 1; why each step is
needed, `HOWTO.md` sections 3 to 8.

Conventions:

- `$` lines are run in the folder named above them.
- `<C>` is a test configuration, `<platform>-cmake-<toolchain>-<debug|release>`,
  for example `aarch64-rpi3b-cmake-gcc-debug`.
- Never type a Wi-Fi password or SSID on a command line. They live only in
  git-ignored files; part 6.4 shows how they are passed.

## Contents

1. [History: putting everything on GitHub (2026-12-04, once)](#1-history-putting-everything-on-github-2026-12-04-once)
2. [Make `~/Work_SMP` from nothing](#2-make-work_smp-from-nothing)
3. [One-time setup](#3-one-time-setup)
4. [The native and QEMU tests](#4-the-native-and-qemu-tests)
5. [Each working session: take upstream's changes in](#5-each-working-session-take-upstreams-changes-in)
6. [The hardware tests, board by board](#6-the-hardware-tests-board-by-board)
7. [Changing a repository (the kernel, a port, a device package)](#7-changing-a-repository-the-kernel-a-port-a-device-package)
8. [The documents](#8-the-documents)
9. [Checks: is everything where it should be](#9-checks-is-everything-where-it-should-be)

## 1. History: putting everything on GitHub (2026-12-04, once)

Before 2026-12-04, `~/Work_SMP` held a local prototype, built from local
copies of the SMP repositories (2026-11-29 to 2026-12-02). On 2026-12-04 the
repositories were published on GitHub and the suite was rebuilt on top of
upstream's own suite. These commands are recorded so the published state can
be understood; they are **not** run again.

**1.1 Publish the SMP device packages** (each was already a local repository
on branch `smp`):

```sh
cd ~/Work_SMP
for d in bcm283x rk3506 rp2xxx stm32f4 storage; do
  r=micro-os-plus-iii-devices-$d
  gh repo create dan-maio/$r --public --description "<its package.json description>"
  git -C $r remote add origin https://github.com/dan-maio/$r.git
  git -C $r push -u origin smp
  gh repo edit dan-maio/$r --default-branch smp
done
```

(`micro-os-plus-iii-devices-esp32` was published the same way later.) The
kernel `dan-maio/micro-os-plus-iii` and the five ports were already on GitHub
as forks of upstream's repositories, with the SMP work on branch
`smp-2026-11-27` (kernel) and `smp` (ports).

**1.2 Fork upstream's suite on GitHub:**

```sh
gh repo fork micro-os-plus/micro-os-plus-iii-suite --clone=false
```

**1.3 Turn a clone of upstream's suite into the SMP suite** (in `/tmp`):

```sh
cd /tmp
git clone https://github.com/micro-os-plus/micro-os-plus-iii-suite.git
cd micro-os-plus-iii-suite
git switch -c smp
git submodule update --init --recursive

replace_sm() {  # path url branch
  git rm -q -f "$1" && rm -rf ".git/modules/$1" &&
    git submodule add -q -b "$3" "$2" "$1"
}
replace_sm rtos https://github.com/dan-maio/micro-os-plus-iii.git smp-2026-11-27
for p in cortexm:cortexm synthetic-posix:posix-arch aarch32:aarch32 \
         aarch64:aarch64 riscv:riscv; do
  replace_sm "targets/architectures/${p%%:*}" \
    "https://github.com/dan-maio/micro-os-plus-iii-${p##*:}.git" smp
done
for d in bcm283x rk3506 rp2xxx stm32f4 storage; do
  git submodule add -q -b smp \
    "https://github.com/dan-maio/micro-os-plus-iii-devices-$d.git" \
    "targets/devices/$d"
done
git submodule add -q https://github.com/lwip-tcpip/lwip.git 3rd-party/lwip/lwip
git -C 3rd-party/lwip/lwip checkout -q STABLE-2_2_1_RELEASE
git add 3rd-party/lwip/lwip
git commit -m "the SMP kernel, ports and device packages"
```

**1.4 Add the SMP suite's own files** (the CI workflows, `README-SMP.md`,
`TODO.md`, the documents), commit, and push to the fork:

```sh
git config -f .gitmodules --unset submodule.3rd-party/lwip/lwip.branch
mkdir -p .github/workflows
cp <the prototype>/.github/workflows/*.yml .github/workflows/
cp <the prototype>/{TODO.md,BUILD-AND-TEST.md,ADD-SUBMODULES.md} .
cp <the prototype>/README.md README-SMP.md
git add -A && git commit -m "the SMP suite's own files"
git remote rename origin upstream
git remote add origin https://github.com/dan-maio/micro-os-plus-iii-suite.git
git push -u origin smp
```

**1.5 Check that a fresh clone gives the same submodules** as the prototype:

```sh
git clone -b smp --recurse-submodules \
  https://github.com/dan-maio/micro-os-plus-iii-suite.git /tmp/fresh
git -C /tmp/fresh submodule status
```

On 2026-12-05 upstream's `development` was merged into `smp` (part 5), and the
suite has followed `development` since.

## 2. Make `~/Work_SMP` from nothing

This is what was done on 2026-12-04 at 06:35: the prototype was removed and
everything was cloned back from GitHub.

**2.1 Empty the folder** (only when starting again; it deletes the clone):

```sh
rm -rf ~/Work_SMP/micro-os-plus-iii*
mkdir -p ~/Work_SMP
```

**2.2 Clone the suite with all its submodules** (the one command that matters):

```sh
cd ~/Work_SMP
git clone -b smp --recurse-submodules \
  https://github.com/dan-maio/micro-os-plus-iii-suite.git
cd micro-os-plus-iii-suite
```

This fetches the 30 submodules from where `.gitmodules` says (the SMP kernel
and ports from `dan-maio`, the rest from upstream and third parties), each at
its recorded commit. Nothing has to be adapted.

**2.3 Add upstream's suite as a second remote, and the mirror branches:**

```sh
git remote add upstream https://github.com/micro-os-plus/micro-os-plus-iii-suite.git
git fetch upstream
git branch --track master origin/master
git branch --track development origin/development
```

**2.4 Check that every submodule is at its recorded commit** (no `+` or `-` in
front):

```sh
git submodule status
```

**2.5 The files that are not in git.** They are copied in by hand, once:

| File                                                | Where                                                                             | From                                                                                   |
| --------------------------------------------------- | --------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------- |
| `rtw8723d_fw.bin` (MangoPi Wi-Fi)                   | `rtos/tests/platforms/riscv-mangopi-mq-pro/wifi/src/third_party/rtw88/`           | `zstd -d /usr/lib/firmware/rtw88/rtw8723d_fw.bin.zst -o <that folder>/rtw8723d_fw.bin` |
| `fmacfw_8800d80_*u02.bin` (VisionFive 2 Lite Wi-Fi) | `rtos/tests/platforms/riscv-visionfive2-lite/tests/smp-wifi/third_party/aic8800/` | the AIC8800 firmware                                                                   |
| `wifi-credentials.h` (ESP32-C6 Wi-Fi)               | `rtos/tests/platforms/riscv-esp32c6-weact/tests/wifi-scan/`                       | written by hand; `chmod 600`; git-ignored                                              |

On 2026-12-04 a separate clone of the kernel was also made beside the suite
(`git clone -b smp-2026-11-27 https://github.com/dan-maio/micro-os-plus-iii.git micro-os-plus-iii`).
It is no longer there and not needed: the kernel is the suite's `rtos`.

## 3. One-time setup

**3.1 The tools** (once per machine): Git, Node.js 20 or later with npm,
`npm install -g xpm@latest` (xpm 0.23.3 or later), a native GCC and clang;
for the boards also Python 3, `tio`, the probes' udev rules (HOWTO section 2).

**3.2 The suite's and the tests' npm tools, and the xpm links:**

```sh
cd ~/Work_SMP/micro-os-plus-iii-suite
npm install
npm --prefix rtos/tests install
xpm run xpm-link-submodules
```

`xpm-link-submodules` registers every submodule with `xpm link`. The
registrations are machine-wide: one suite is active on a machine at a time.

**3.3 The tests project, its tool groups and links:**

```sh
cd rtos/tests
xpm install
xpm run install-ci
xpm run link-dependencies-ci
xpm run check-groups
xpm run check-links
xpm run install-latest
xpm run link-dependencies-latest
```

**3.4 With git 2.56.1**, `git merge` and some `xpm` actions stop with
`commit-graph is likely corrupt`. For the session:

```sh
export GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=core.commitGraph GIT_CONFIG_VALUE_0=false
```

## 4. The native and QEMU tests

**4.1 Everything at once** (native and every QEMU platform):

```sh
cd ~/Work_SMP/micro-os-plus-iii-suite/rtos/tests
xpm run test-latest
```

It stops at the first failing configuration. A known intermittent QEMU failure
(`TODO.md` items 5 and 6) is rerun, then the configurations left are run one
by one.

**4.2 One configuration** (debug, then release):

```sh
xpm run test-<platform>-cmake-gcc          # for example test-aarch32-rpi3b-cmake-gcc
```

**4.3 One configuration, step by step:**

```sh
C=aarch64-rpi3b-cmake-gcc-debug
xpm run install           --config $C
xpm run link-dependencies --config $C
xpm run setup             --config $C
xpm run build             --config $C
xpm run test              --config $C
```

Never `build` a folder that was not `setup` first: CMake would cache the
system compiler. If it happened, delete `CMakeCache.txt` and `CMakeFiles/` in
`build/$C` (keep the folder) and run `setup` again.

**4.4 One test, from the build folder:**

```sh
cd build/$C
PATH=$PWD/xpacks/.bin:$PATH ctest -V -R '^aarch64-rpi3b-smp_test0-qemu$'
PATH=$PWD/xpacks/.bin:$PATH ctest -LE hwd -j4          # every QEMU test
```

## 5. Each working session: take upstream's changes in

The order of `HOWTO.md` section 3.2, as used for the merges of 2026-12-09 and
2026-12-13. Run at the root of the suite, with the export of 3.4.

**5.1 Bring the fork's mirror branches level with upstream** (fast-forwards):

```sh
cd ~/Work_SMP/micro-os-plus-iii-suite
git fetch upstream
git fetch origin
git push origin upstream/development:refs/heads/development
git push origin upstream/master:refs/heads/master
git log --oneline smp..upstream/development          # what is coming
```

**5.2 Merge upstream's `development` into `smp`:**

```sh
git switch smp
git pull --ff-only origin smp
./smp-merge-upstream.sh
```

The script merges without committing, puts back the SMP entries of
`.gitmodules` and the SMP kernel and port commits, and checks the result. To
give up: `git merge --abort`.

**5.3 Bring every submodule in:**

```sh
git submodule sync --recursive
git submodule update --init --recursive
git submodule status
```

**5.4 Check the build system** (the commands of 3.2 and 3.3 again):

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
```

**5.5 Test** (part 4: `xpm run test-latest`, then what it did not reach).

**5.6 Only then commit and push:**

```sh
cd ~/Work_SMP/micro-os-plus-iii-suite
git commit                       # the merge
git push origin smp
```

**5.7 The kernel and port forks.** The merge of 5.2 keeps them at the SMP
commits; upstream's changes to them arrive only by merging upstream's
`xpack-development` into each fork (`TODO.md` item 16, not done yet):

```sh
cd rtos
git fetch https://github.com/micro-os-plus/micro-os-plus-iii-rtos-xpack.git xpack-development
git log --oneline HEAD..FETCH_HEAD
```

## 6. The hardware tests, board by board

**6.1 A board's configuration, once:**

```sh
cd ~/Work_SMP/micro-os-plus-iii-suite/rtos/tests
C=aarch64-rpi3b-cmake-gcc-debug
xpm run install           --config $C
xpm run link-dependencies --config $C
xpm run check-links
xpm run setup             --config $C
xpm run build             --config $C
```

**6.2 Every hardware test of the board, through CTest** (the probe chosen by
`PROBE` where the board has several):

```sh
cd build/$C
PROBE=olimex PATH=$PWD/xpacks/.bin:$PATH ctest -V -L hwd
```

or, from `rtos/tests`, `xpm run test-hwd --config $C`.

**6.3 One hardware test alone:**

```sh
PROBE=olimex PATH=$PWD/xpacks/.bin:$PATH ctest -V -R '^aarch64-rpi3b-eth-net-hwd$'
```

**6.4 Wi-Fi tests: the network, read from the git-ignored file**, never typed.
The ESP32-C6 test includes `wifi-credentials.h` itself: nothing to pass. The
Zero 2 W, VisionFive 2 Lite and MangoPi Wi-Fi tests take the network at
configure time (run from `rtos/tests`):

```sh
F=platforms/riscv-esp32c6-weact/tests/wifi-scan/wifi-credentials.h
cmake -S . -B build/$C \
  -D WIFI_TEST_SSID="$(sed -n 's/.*SSID *"\(.*\)".*/\1/p' $F)" \
  -D WIFI_TEST_PASS="$(sed -n 's/.*PASS[A-Z]* *"\(.*\)".*/\1/p' $F)"
xpm run setup --config $C
```

**6.5 The host sides**, started from a second terminal while the test waits:

```sh
# Ethernet and Wi-Fi TCP servers: find the board, then send
for i in $(seq 2 254); do ping -c1 -W1 192.168.1.$i >/dev/null & done; wait
ip neigh | grep -iE 'b8:27:eb|dc:a6:32|88:a2:9e'      # Raspberry Pi MAC prefixes
python3 platforms/aarch64-rpi3b/tests/eth-tcp-server/eth-tcp-host.py <address>
python3 platforms/aarch64-rpi4b/tests/eth-tcp-server/eth-tcp-host.py <address>

# USB tests
python3 platforms/riscv-pico2/usb-host.py cdc          # and: hid
python3 send_file.py                                   # Zero 2 W usb_test, from its folder
usb_test_host --big                                    # Pi 4 B usb_big_test, Lyra smp_test6
```

The board's serial console is opened by **you** (`tio /dev/ttyACM<n>`); the
tests never open it.

The probe and the notes of every board are `HOWTO.md` section 8.

## 7. Changing a repository (the kernel, a port, a device package)

The example is the Pi 3 B Ethernet work of 2026-12-13 (kernel `c2b17c75`,
bcm283x `b23ac6f`).

**7.1 Put the submodule on its branch** (in the suite it is a detached HEAD):

```sh
cd ~/Work_SMP/micro-os-plus-iii-suite/rtos
git fetch origin smp-2026-11-27
git switch smp-2026-11-27            # the ports and devices: git switch smp
```

**7.2 Edit, build and test** (parts 4 and 6), for example:

```sh
cd tests
xpm run setup --config aarch64-rpi3b-cmake-gcc-debug
cd build/aarch64-rpi3b-cmake-gcc-debug
PATH=$PWD/xpacks/.bin:$PATH ninja eth-net-hwd.elf eth-tcp-server-hwd.elf
PATH=$PWD/xpacks/.bin:$PATH ctest -LE hwd -j4
PROBE=olimex PATH=$PWD/xpacks/.bin:$PATH ctest -V -L hwd
```

**7.3 Check that no secret is in the change, then commit and push the
submodule first:**

```sh
cd ~/Work_SMP/micro-os-plus-iii-suite/rtos
git add <files>
git diff --cached | grep -ciE '<the Wi-Fi password>|<the SSID>'     # must be 0
git commit
git push origin smp-2026-11-27
```

**7.4 Then record the new commit in the suite, and push it:**

```sh
cd ~/Work_SMP/micro-os-plus-iii-suite
git add rtos                         # and targets/devices/bcm283x, ...
git commit -m "rtos <commit>: <what changed>"
git push origin smp
```

## 8. The documents

**8.1 Format the Markdown** (from the suite's root):

```sh
node_modules/.bin/prettier --write HOWTO.md TODO.md superproject_commands.md
node_modules/.bin/prettier --check HOWTO.md
```

**8.2 Make a PDF beside its Markdown** (pandoc and WeasyPrint):

```sh
sh rtos/maintenance/docs/scripts/md2pdf.sh HOWTO.md
sh rtos/maintenance/docs/scripts/md2pdf.sh superproject_commands.md
sh rtos/maintenance/docs/scripts/md2pdf.sh rtos/maintenance/docs/tests/TESTS-CATALOG.md
```

## 9. Checks: is everything where it should be

```sh
cd ~/Work_SMP/micro-os-plus-iii-suite
git config -f .gitmodules --get-regexp url            # where each submodule comes from
git submodule status                                  # each at its recorded commit
git merge-base --is-ancestor upstream/development smp && echo "upstream merged"
git ls-remote origin refs/heads/smp                   # what GitHub has
git -C rtos ls-remote origin refs/heads/smp-2026-11-27
git status --short                                    # nothing left uncommitted
```
