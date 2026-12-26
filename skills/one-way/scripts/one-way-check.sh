#!/usr/bin/env bash
# One job, one way: fails when a write listed in the file shows up anywhere else.
#   one-way-check.sh <list>            check the list against the tracked files
#   one-way-check.sh --count '<regex>' print the places of one write, as path=count
# List line: job | extended regex | path=count path=count     (a line starting with # is a comment)
#            job | extended regex | none                      (a deleted way that must not come back)
# Left out: test files, comment lines, and every inline `#[cfg(test)] mod … { … }` of a Rust file.
set -euo pipefail

places() {
  local file n
  { git grep -lE -e "$1" -- . || [ $? -eq 1 ]; } |
    { grep -vE '(^|/)(tests?|__tests__|fixtures|docs)/|(^|/)tests?\.[a-z]+$|[._-]tests?\.[a-z]+$|\.(spec|test)\.[a-z]+$|_test\.[a-z]+$|\.(md|txt|sql|json|lock)$' || true; } |
    while IFS= read -r file; do
      n=$(awk 'inmod {if (/^}/) inmod = 0; next}
               /^#\[cfg\(test\)\]/ {held = 1; next}
               held && /^#\[/ {next}
               held && /^(pub(\([a-z]+\))? )?mod [a-z0-9_]+ *\{/ {held = 0; inmod = !/}[[:space:]]*$/; next}
               {held = 0}
               !/^[[:space:]]*(\/\/|#[^\[!]|\*)/ {print}' "$file" | grep -cE -e "$1" || true)
      if [ "$n" -gt 0 ]; then echo "$file=$n"; fi
    done | sort
}

if [ "${1:-}" = --count ]; then places "${2:?regex}"; exit; fi

list=${1:?usage: one-way-check.sh <list> | --count <regex>}
bad=0 jobs=0
while IFS= read -r line || [ -n "$line" ]; do
  case $line in '' | \#*) continue ;; esac
  job=$(sed -E 's/ *\|.*//' <<<"$line")
  want=$(sed -E 's/.*\| *//' <<<"$line" | tr -s ' ' '\n' | sed -E '/^(none)?$/d' | sort)
  regex=$(sed -E 's/^[^|]*\| *//; s/ *\|[^|]*$//' <<<"$line")
  jobs=$((jobs + 1))
  have=$(places "$regex")
  if [ "$have" != "$want" ]; then
    bad=1
    echo "NOT ONE WAY: $job"
    { diff <(echo "$want") <(echo "$have") || true; } | sed -nE 's/^< (.+)/  listed, not found: \1/p; s/^> (.+)/  found, not listed: \1/p'
  fi
done <"$list"
if [ "$jobs" -eq 0 ]; then echo "one-way-check: $list lists no job"; exit 1; fi
if [ "$bad" -ne 0 ]; then
  echo "One job has one way. Call the way that is there; a new one needs the owner's yes before the list changes."
  exit 1
fi
echo "one-way-check: $jobs jobs, one way each as listed"
