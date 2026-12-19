#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# Merge upstream's development into the smp branch of the SMP suite, and put
# back what the SMP suite must keep: the dan-maio entries of .gitmodules and
# the commits of the SMP kernel and ports.
#
# This is step B4 of SMP-SUITE-SIMPLE.md (block B of SMP-SUITE-FROM-UPSTREAM.md
# section 7.1, unchanged). It never commits and never pushes: test first
# (step B6), then commit (step B7). To give up: git merge --abort.
#
# Usage, at the root of the suite, on branch smp:
#   ./smp-merge-upstream.sh [<upstream-ref>]    (default upstream/development)
# -----------------------------------------------------------------------------

set -euo pipefail

UPSTREAM_URL=https://github.com/micro-os-plus/micro-os-plus-iii-suite.git
REF="${1:-upstream/development}"
G=https://github.com/dan-maio

say() { printf '\n=== %s\n' "$*"; }
die() {
  printf '\nerror: %s\n' "$*" >&2
  exit 1
}

cd "$(git rev-parse --show-toplevel)"

# --- 1. Preconditions --------------------------------------------------------
say "Checking the starting point"
[ "$(git branch --show-current)" = smp ] ||
  die "not on branch smp (run: git switch smp)"
[ -z "$(git status --porcelain)" ] ||
  die "the working tree is not clean (git status --short)"
! git rev-parse -q --verify MERGE_HEAD >/dev/null ||
  die "a merge is already in progress (git merge --abort to give it up)"

git remote get-url upstream >/dev/null 2>&1 ||
  git remote add upstream "$UPSTREAM_URL"
git fetch upstream 2>&1 | grep -v "^Could not access submodule" || true

new=$(git rev-list --count "smp..$REF")
if [ "$new" -eq 0 ]; then
  say "Nothing to merge: smp already has all of $REF"
  exit 0
fi
say "$new new upstream commit(s) in $REF"
git log --oneline "smp..$REF"

# --- 2. Merge, without committing ---------------------------------------------
say "Merging $REF (conflicts are expected; nothing is committed)"
git merge --no-commit --no-ff "$REF" || true
git rev-parse -q --verify MERGE_HEAD >/dev/null ||
  die "git merge did not start a merge; see its message above"

# --- 3. Upstream's version of its four files ---------------------------------
say "Taking upstream's .gitmodules, package.json, README.md, .claude/project.md"
git checkout "$REF" -- .gitmodules package.json README.md .claude/project.md
# Upstream selects submodules with an xpm-link action; the SMP submodules
# have only the xpack section, so link every xpack submodule as before.
sed -i 's|--has-xpm-action=xpm-link -- xpm run xpm-link|--has-property=xpack -- xpm link|' package.json

# --- 4. The dan-maio repositories back into .gitmodules ----------------------
say "Putting the dan-maio repositories back into .gitmodules"
sm() { git config -f .gitmodules "submodule.$1.$2" "$3"; }
sm rtos url "$G/micro-os-plus-iii.git"
sm rtos branch smp-2026-11-27
for p in cortexm:cortexm synthetic-posix:posix-arch aarch32:aarch32 \
  aarch64:aarch64 riscv:riscv; do
  sm "targets/architectures/${p%%:*}" url "$G/micro-os-plus-iii-${p##*:}.git"
  sm "targets/architectures/${p%%:*}" branch smp
done
for d in bcm283x esp32 rk3506 rp2xxx stm32f4 storage; do
  sm "targets/devices/$d" path "targets/devices/$d"
  sm "targets/devices/$d" url "$G/micro-os-plus-iii-devices-$d.git"
  sm "targets/devices/$d" branch smp
done
sm 3rd-party/lwip/lwip path 3rd-party/lwip/lwip
sm 3rd-party/lwip/lwip url https://github.com/lwip-tcpip/lwip.git

# --- 5. The SMP kernel and ports at the commits smp had ----------------------
say "Keeping the SMP kernel and ports"
for p in rtos targets/architectures/{cortexm,synthetic-posix,aarch32,aarch64,riscv}; do
  git update-index --cacheinfo 160000,"$(git rev-parse "HEAD:$p")","$p"
done
git add .gitmodules package.json README.md .claude/project.md

# --- 6. Every submodule in -----------------------------------------------------
say "Bringing every submodule in"
git submodule sync --recursive >/dev/null
git submodule update --init --recursive

# --- 7. Checks -----------------------------------------------------------------
say "Checking"
status=0
unmerged=$(git diff --name-only --diff-filter=U)
if [ -n "$unmerged" ]; then
  echo "FAIL: conflicts left in files this script does not handle:"
  echo "$unmerged" | sed 's/^/  /'
  echo "  resolve them as SMP-SUITE-FROM-UPSTREAM.md section 5.3 says"
  status=1
else
  echo "ok: no conflict left"
fi
# Lines of smp's .gitmodules that are gone: an SMP one (dan-maio, lwIP) is an
# error; any other is a change upstream made to its own entries.
gone=$(diff <(git show HEAD:.gitmodules | git config -f - --list | sort) \
  <(git config -f .gitmodules --list | sort) | sed -n 's/^< //p' || true)
lost=$(echo "$gone" | grep -E 'dan-maio|lwip' || true)
changed=$(echo "$gone" | grep -vE 'dan-maio|lwip' | grep . || true)
if [ -n "$lost" ]; then
  echo "FAIL: .gitmodules lost SMP entries:"
  echo "$lost" | sed 's/^/  /'
  status=1
else
  echo "ok: .gitmodules keeps every SMP entry"
fi
if [ -n "$changed" ]; then
  echo "info: upstream changed its own entries; the former values were:"
  echo "$changed" | sed 's/^/  /'
fi
moved=$(git submodule status | grep -v '^ ' || true)
if [ -n "$moved" ]; then
  echo "FAIL: submodules not at their recorded commit:"
  echo "$moved" | sed 's/^/  /'
  status=1
else
  echo "ok: every submodule at its recorded commit"
fi

if [ "$status" -ne 0 ]; then
  say "The merge is NOT ready. Fix the lines above, or: git merge --abort"
  exit 1
fi

say "The merge is ready, not committed"
cat <<'EOF'
Next (SMP-SUITE-SIMPLE.md):
  B5  take the newest dan-maio commits
  B6  test
  B7  git add package-lock.json
      git commit -m "Merge upstream development into smp"
To give up instead:
      git merge --abort && git submodule update --init --recursive
EOF
