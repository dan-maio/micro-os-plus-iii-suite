#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# check-secrets.sh -- check that no Wi-Fi SSID or password from a git-ignored
# wifi-credentials.h appears in what is about to be committed or pushed.
#
#   check-secrets.sh staged            # git diff --cached (before a commit)
#   check-secrets.sh commit [<rev>]    # one commit, default HEAD
#   check-secrets.sh range <a>..<b>    # e.g. origin/smp..HEAD (before a push)
#
# Run it in the repository being committed. The values are read from the
# files and never printed: only counts are. Binary content is scanned too
# (--text, grep -a), and the text of every PDF in the change is extracted
# with pdftotext, because a value in a PDF is compressed and grep cannot see
# it. Exit 0 only when every count is 0; 1 when a value is found; 2 on error.
# Set UOS_SECRETS_SEARCH to the folders to search (default ~/Work_SMP ~/Work_SMP_).
# -----------------------------------------------------------------------------
set -u
export GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=core.commitGraph GIT_CONFIG_VALUE_0=false

mode="${1:-staged}"
case "$mode" in
  staged) diff_cmd=(git diff --cached --text); rev=":" ;;
  commit) r="${2:-HEAD}"; diff_cmd=(git show --text --format= "$r"); rev="$r:" ;;
  range)  r="${2:?range a..b}"; diff_cmd=(git log -p --text --format= "$r"); rev="${r##*..}:" ;;
  *) echo "usage: $0 staged | commit [<rev>] | range <a>..<b>" >&2; exit 2 ;;
esac
git rev-parse --git-dir > /dev/null 2>&1 || { echo "not a git repository" >&2; exit 2; }

tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
"${diff_cmd[@]}" > "$tmp/diff" 2>/dev/null || { echo "cannot read the change" >&2; exit 2; }

# The text of the PDFs in the change, as they are in the new version.
case "$mode" in
  staged) pdfs=$(git diff --cached --name-only --diff-filter=AM -- '*.pdf') ;;
  commit) pdfs=$(git show --name-only --diff-filter=AM --format= "$r" -- '*.pdf') ;;
  range)  pdfs=$(git diff --name-only --diff-filter=AM "$r" -- '*.pdf') ;;
esac
: > "$tmp/pdftext"; npdf=0
for p in $pdfs; do
  git show "$rev$p" > "$tmp/f.pdf" 2>/dev/null || continue
  if command -v pdftotext > /dev/null; then
    pdftotext "$tmp/f.pdf" - >> "$tmp/pdftext" 2>/dev/null; npdf=$((npdf + 1))
  else
    echo "WARNING: pdftotext missing, $p not checked"
  fi
done

search=${UOS_SECRETS_SEARCH:-"$HOME/Work_SMP $HOME/Work_SMP_"}
files=$(find $search -name wifi-credentials.h -not -path '*/build/*' 2>/dev/null)
echo "change: $mode ${2:-}, $(wc -l < "$tmp/diff") diff lines, $npdf PDF(s)"
if [ -z "$files" ]; then
  echo "no wifi-credentials.h found under $search: nothing to compare"
  exit 0
fi

found=0
for f in $files; do
  git -C "$(dirname "$f")" check-ignore -q "$(basename "$f")" 2>/dev/null ||
    { echo "NOT IGNORED by git: $f"; found=1; }
  for m in WIFI_SSID WIFI_PASSWORD; do
    v=$(sed -n "s/^#define $m \"\(.*\)\"/\1/p" "$f")
    [ -n "$v" ] || { echo "$m: not defined in $f"; continue; }
    nd=$(grep -aicF -- "$v" "$tmp/diff"); np=$(grep -aicF -- "$v" "$tmp/pdftext")
    echo "$m ($f): diff $nd, PDF text $np"
    [ "$nd" = 0 ] && [ "$np" = 0 ] || found=1
  done
done
[ $found = 0 ] && echo "check-secrets: clean" || echo "check-secrets: FOUND, do not commit or push"
exit $found
