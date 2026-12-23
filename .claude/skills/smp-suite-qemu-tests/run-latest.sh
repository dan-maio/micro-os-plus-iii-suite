#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# run-latest.sh -- every configuration of the SMP suite's `latest` group
# (the native synthetic-posix gcc and clang pairs, then every pair of
# configs-emulated, each in debug and release), one at a time: setup, build,
# test. A configuration that fails is rerun once (only its failed CTest
# cases), and the run goes on; `xpm run test-latest` would stop at the first
# failure instead.
#
#   run-latest.sh <log-folder> [<suite>] [<pair> ...]
#
# <suite>  default ~/Work_SMP/micro-os-plus-iii-suite
# <pair>   restrict the run to these pairs (for example aarch32-rpi3b-cmake-gcc);
#          default: the whole latest group, read from rtos/tests/package.json
#
# Writes <log-folder>/<config>.log, <config>.log.rerun when rerun, and
# <log-folder>/summary.txt: one line per configuration, then ALLDONE.
# Never runs hardware tests. Never deletes a build folder.
# -----------------------------------------------------------------------------
set -u
export GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=core.commitGraph GIT_CONFIG_VALUE_0=false

D="${1:?usage: run-latest.sh <log-folder> [<suite>] [<pair> ...]}"
S="${2:-$HOME/Work_SMP/micro-os-plus-iii-suite}"
shift $(( $# >= 2 ? 2 : 1 ))
mkdir -p "$D"
cd "$S/rtos/tests" || { echo "no $S/rtos/tests" >&2; exit 2; }

if [ $# -gt 0 ]; then
  pairs="$*"
else
  pairs=$(node -e '
    const p = require("./package.json").xpack.properties;
    const native = process.platform === "darwin"
      ? ["synthetic-posix-cmake-clang"]
      : ["synthetic-posix-cmake-gcc", "synthetic-posix-cmake-clang"];
    console.log([...native, ...p["configs-emulated"]].join(" "));')
fi

: > "$D/summary.txt"
for pair in $pairs; do
  for bt in debug release; do
    C="$pair-$bt"; L="$D/$C.log"; start=$(date +%s)
    { xpm run setup --config "$C" &&
      xpm run build --config "$C" &&
      xpm run test  --config "$C"; } > "$L" 2>&1
    rc=$?; note=""
    if [ $rc -ne 0 ] && grep -q 'tests failed out of' "$L"; then
      first=$(grep -E 'tests passed.*out of' "$L" | tail -1)
      failed=$(grep -E '^\s+[0-9]+ - .*\((Failed|Timeout|SEGFAULT|Subprocess|Not Run|Exception)' "$L" |
               sed 's/^ *//' | tr '\n' ';')
      PATH="$PWD/build/$C/xpacks/.bin:$PATH" \
        ctest --test-dir "build/$C" --rerun-failed --output-on-failure > "$L.rerun" 2>&1
      rc=$?
      note="first: $first | failed: $failed | rerun: $([ $rc -eq 0 ] && echo PASS || echo FAIL)"
    fi
    res=$(grep -hE 'tests passed.*out of' "$L" | tail -1)
    printf '%s | %s | %ss | %s | %s\n' "$C" "$([ $rc -eq 0 ] && echo PASS || echo FAIL)" \
      $(( $(date +%s) - start )) "$res" "$note" >> "$D/summary.txt"
  done
done
echo ALLDONE >> "$D/summary.txt"
