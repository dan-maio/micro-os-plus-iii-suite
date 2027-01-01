---
name: smp-suite-commit
description: Commit and push changes in the µOS++ IIIe SMP suite and its dan-maio submodules - only after the user approves - in the right order (submodule first, then the suite pointer), with the secrets check, the document rules (British English, Prettier, PDFs) and the commit message style. Use whenever the user says commit or push in the SMP suite.
---

# Commit and push in the SMP suite

## Never without approval

Commit or push only after the user said so in this conversation ("yes",
"commit", "push"). One approval covers what was described, not later changes.
Before asking, show what would be committed (`git status --short`,
`git diff --stat`). Never force-push without asking; when asked, use
`--force-with-lease`.

Never `npm version` in `rtos`: its `postversion` pushes every branch and tag.

## Secrets: check every time

The Wi-Fi SSID and password exist only in git-ignored `wifi-credentials.h`
files. Check with `check-secrets.sh`, next to this file, from the repository
being committed (for a submodule, from inside it):

```sh
C=~/Work_SMP/micro-os-plus-iii-suite/.claude/skills/smp-suite-commit/check-secrets.sh
bash $C staged                    # before git commit
bash $C commit HEAD               # after git commit
bash $C range origin/<branch>..HEAD   # before git push (the branch being pushed)
```

It finds the `wifi-credentials.h` files (under `~/Work_SMP` and `~/Work_SMP_`;
other folders with `UOS_SECRETS_SEARCH="<folders>"`), reads the values with
`sed`, and prints only counts: one line per value, for the diff and for the
text of the PDFs in the change. It ends with `check-secrets: clean` (exit 0)
or `check-secrets: FOUND` (exit 1). Why a script:

- the diff is read with `--text` and searched with `grep -a`: a plain
  `grep -c` on a diff with a binary file in it can print nothing, which looks
  like a pass;
- a PDF stores its text compressed, so a value in it is invisible to `grep`;
  the script extracts the text of every added or changed PDF with
  `pdftotext`;
- when no credentials file is found it says so
  (`no wifi-credentials.h found … nothing to compare`) instead of printing
  nothing. Then the check proves nothing: ask the user where the file is.

Never type the values in a command, never print them. If the result is not
`clean`, stop and tell the user; do not push.

## Order: inside out

The suite records submodule commits. A suite commit that points at a
submodule commit not on GitHub breaks every clone.

1. In the submodule (`rtos`, a port, a device package): its working tree is a
   detached HEAD in the suite. Go to its branch first:
   ```sh
   b=$(git config -f .gitmodules submodule.rtos.branch)   # in the suite; or the port's path
   cd rtos
   git switch $b                     # smp: smp-2026-11-27 (ports, devices: smp);
   git pull --ff-only                # smp-development-8.1: the same name in rtos and the ports
   ```
   If local commits were made on the detached HEAD, keep them:
   `git branch tmp HEAD && git switch $b && git merge --ff-only tmp`.
2. Commit there, push there: `git push origin $b`.
3. In the suite: `git add rtos` (or the path), commit, and push the suite's
   branch: `git push origin $(git branch --show-current)` (`smp` or
   `smp-development-8.1`).
4. Check: `git submodule status` (no `+`), and for each changed submodule
   `git -C <path> branch -r --contains HEAD` lists `origin/<branch>`.

The suite's `development` and `master` branches mirror upstream: never commit
to them; they are only fast-forwarded from `upstream/*`.

The two RP2350 projects (`smp-8.1`) pin commits of `rtos`, `cortexm` and `riscv`:
never rewrite a pushed commit of `smp-development-8.1`, or their builds break. A
push here does not change them; their pins move only when the user asks.

## Messages

Upstream's style: a short subject, lower case, with the area first
(`docs: …`, `tests: …`, `aarch64: …`, `package.json: …`), then a body that
says why. Suite pointer updates: `update submodules` (and which ones in the
body). A merge keeps git's default merge message. End with the attribution
line that the session asks for.

## Documents in the same commit

When behaviour or results changed, update the documents before committing:

- `HOWTO.md` (procedures, sections 3 to 8), `TODO.md` (open items),
  `superproject_commands.md`, `README-SMP.md`, and in `rtos` the tests
  documents (`TESTS-CATALOG.md`, `RUNNING-TESTS.md`, the platform READMEs).
- British English, no contractions, "folder" not "directory".
- Format: `node_modules/.bin/prettier --write <file.md>` (from the suite root).
- PDFs: `sh rtos/maintenance/docs/scripts/md2pdf.sh <file.md>` for each Markdown file that
  has a PDF next to it; commit both.
- No absolute paths to the user's folders in the kernel (`rtos`): the kernel
  must build anywhere.

## Only after the tests

Commit code only when its tests passed: the QEMU configurations it touches
(`smp-suite-qemu-tests`), and the board tests when it is board code and the
user can run them.
