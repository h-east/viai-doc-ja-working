#! /bin/bash
#
# Report what nvcheck finds in the lines of doc/*.jax added since the
# merge base of {base} (default HEAD^1, the base of the merge commit of a
# pull request) and HEAD, including changes not committed yet.  nvcheck
# matches across blank lines, e.g. the end of a code example with the next
# paragraph, and finds words that are not there; only the added lines are
# reported.
#
# Usage: tools/script/nvcheck_added.sh [{base}]
# $NVCHECK names the nvcheck to run (default: nvcheck).

set -u

base=${1:-HEAD^1}
nvcheck=${NVCHECK:-nvcheck}

tmpdir=$(mktemp -d)
trap 'rm -rf "${tmpdir}"' EXIT

if ! mb=$(git merge-base "${base}" HEAD); then
  echo "no merge base of ${base} and HEAD" >&2
  exit 2
fi

# "file:line:" of every added line
git diff -U0 --no-color "${mb}" -- 'doc/*.jax' | awk '
  /^\+\+\+ / { file = substr($0, 7); next }
  /^@@ / {
    n = split($3, a, ",")
    start = substr(a[1], 2)
    count = (n == 2) ? a[2] : 1
    for (i = 0; i < count; i++)
      print file ":" start + i ":"
  }' >"${tmpdir}/added"

if [ ! -s "${tmpdir}/added" ]; then
  echo "no line of doc/*.jax was added"
  exit 0
fi

# shellcheck disable=SC2046
"${nvcheck}" $(cut -d: -f1 "${tmpdir}/added" | sort -u) >"${tmpdir}/found"
rc=$?
if [ ${rc} -ne 0 ] && [ ! -s "${tmpdir}/found" ]; then
  echo "${nvcheck} failed" >&2
  exit 2
fi

awk -F: 'NR == FNR { added[$0]; next } ($1 ":" $2 ":") in added' \
  "${tmpdir}/added" "${tmpdir}/found" >"${tmpdir}/report"
if [ -s "${tmpdir}/report" ]; then
  cat "${tmpdir}/report"
  exit 1
fi
echo "nvcheck found nothing in the added lines"
exit 0
