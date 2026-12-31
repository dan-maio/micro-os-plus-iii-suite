---
name: smp-suite-status
description: Check whether the µOS++ IIIe SMP suite is in sync, without changing anything - the local clone against GitHub, smp against upstream micro-os-plus development and master, every submodule at its recorded commit, every dan-maio SMP repository's branch head against the recorded commit, uncommitted work in submodules, and how far the kernel and port forks are behind upstream's xpack-development. Use for "is everything in sync", "what is new upstream", "was it pushed".
---

# Is the SMP suite in sync?

Read-only. At the suite root, with the git workaround:

```sh
cd ~/Work_SMP/micro-os-plus-iii-suite
export GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=core.commitGraph GIT_CONFIG_VALUE_0=false
git fetch -q origin && git fetch -q upstream
```

## 1. The suite against GitHub and upstream

```sh
B=$(git branch --show-current)          # smp or smp-development-8.1
git status --short
echo "ahead of origin/$B:  $(git rev-list --count origin/$B..HEAD)"
echo "behind origin/$B:    $(git rev-list --count HEAD..origin/$B)"
echo "upstream/development commits not in $B: $(git rev-list --count HEAD..upstream/development)"
echo "upstream/master commits not in $B:      $(git rev-list --count HEAD..upstream/master)"
git log -1 --format='upstream/development: %h %cs %s' upstream/development
```

Upstream commits not in `smp` mean a merge is due (`smp-suite-merge-upstream`).
Local commits not on `origin` mean an unpushed commit: say so, do not push.

## 2. The submodules

```sh
git submodule status | wc -l                       # 31 on 2026-12-23
git submodule status | grep '^[^ ]'                # nothing expected
git submodule foreach --quiet 'git status --porcelain | grep -q . && echo "$sm_path: uncommitted"; true'
```

`+` other commit, `-` not checked out, `U` conflict.

## 3. The dan-maio repositories: recorded commit against the branch head

```sh
git config -f .gitmodules --get-regexp url | grep dan-maio |
while read k u; do
  p=${k#submodule.}; p=${p%.url}
  b=$(git config -f .gitmodules submodule.$p.branch)
  h=$(git ls-remote "$u" refs/heads/$b | cut -c1-9)
  r=$(git ls-tree HEAD "$p" | awk '{print substr($3,1,9)}')
  echo "$p [$b] recorded $r, github $h $([ "$h" = "$r" ] && echo ok || echo DIFFERENT)"
done
```

Twelve repositories. On `smp`: `rtos` (`smp-2026-11-27`), the five ports and
the six device packages (`smp`). On `smp-development-8.1`: `rtos` and the five
ports on `smp-development-8.1`, the device packages on `smp`. The loop reads
each branch from `.gitmodules`. DIFFERENT means newer SMP work on GitHub that the suite
does not record yet (bring it in with `git -C <path> pull origin <branch>` and
a suite commit "update submodules", when the user asks), or a suite pointer
that was never pushed in its submodule (check `git -C <path> branch -r
--contains <recorded>`).

## 4. What differs from upstream's suite

```sh
git ls-tree -r upstream/development | awk '$2=="commit"{print $3, $4}' |
while read c p; do
  o=$(git ls-tree HEAD "$p" | awk '{print $3}')
  [ -z "$o" ] && { echo "$p: only upstream"; continue; }
  [ "$c" = "$o" ] || echo "$p: upstream ${c:0:9}, smp ${o:0:9}"
done
```

Expected: only `rtos` and the five `targets/architectures/*` differ (they are
the SMP forks). Any other line means a pointer the merge did not take from
upstream.

## 5. The kernel and port forks behind upstream

```sh
up=https://github.com/micro-os-plus
git -C rtos fetch -q $up/micro-os-plus-iii-rtos-xpack.git xpack-development
echo "rtos: $(git -C rtos rev-list --count HEAD..FETCH_HEAD) upstream commits not in the fork"
for a in aarch32 aarch64 cortexm riscv synthetic-posix; do
  git -C targets/architectures/$a fetch -q $up/micro-os-plus-iii-architecture-$a-xpack.git xpack-development &&
  echo "$a: $(git -C targets/architectures/$a rev-list --count HEAD..FETCH_HEAD)"
done
```

On `smp-development-8.1` compare the kernel with `xpack-development-8.1-posix`
instead. `cortexm` and `synthetic-posix` always show a gap there: their fixes
are single commits on the branch `upstream-fixes-8.1`, which the suite does not
record (HOWTO 13.7); check that branch against `origin` too. `rtos`, `cortexm`
and `riscv` may also have the local branch `os-patches-8.1`, six patches not yet
tested (`TODO.md` item 19): report it, do not merge or push it.

That gap closes only by merging upstream into each fork (`TODO.md` item 16), a
separate task.

## Report

One table: the item, the state, what to do. State plainly what is not in sync;
offer the next step as a question (merge, update a pointer, push).
