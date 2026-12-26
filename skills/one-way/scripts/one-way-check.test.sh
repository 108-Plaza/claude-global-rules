#!/usr/bin/env bash
# Self-test of one-way-check.sh: runs it in a throwaway git repo.
set -euo pipefail
check=$(cd "$(dirname "$0")" && pwd)/one-way-check.sh
dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT
cd "$dir"
git init -q
mkdir -p src tests

cat >src/a.rs <<'RS'
fn one() { pay(1) }
#[cfg(test)]
#[allow(dead_code)]
mod early {
    fn t() { pay(2) }
}
// pay(3)
fn two() { pay(4) }
#[cfg(test)]
mod late { }
fn three() { refund(5) }
#[cfg(test)]
mod tests {
    fn t() { pay(6) }
}
RS
echo 'fn t() { pay(7) }' >tests/b.rs
git add .

fails=0
expect() { # <name> <exit code> <text the output holds> <list text>
  local out rc=0
  printf '%s\n' "$4" >list
  out=$(bash "$check" list 2>&1) || rc=$?
  if [ "$rc" -ne "$2" ] || ! grep -qF -- "$3" <<<"$out"; then
    fails=$((fails + 1))
    printf 'FAIL %s: exit %s\n%s\n' "$1" "$rc" "$out"
  fi
}

expect 'code after a test module is counted' 0 '1 jobs' 'pay | pay\( | src/a.rs=2'
expect 'either of two forms' 0 '1 jobs' 'move | pay\(|refund\( | src/a.rs=3'
expect 'a gone way stays gone' 0 '1 jobs' 'old | oldpay\( | none'
expect 'a gone way that is back' 1 'found, not listed: src/a.rs=1' 'old | refund\( | none'
expect 'the second bad job is named too' 1 'NOT ONE WAY: second' $'first | pay\\( | src/a.rs=1\nsecond | refund\\( | src/a.rs=9'
expect 'the advice is printed after a bad job' 1 'One job has one way' 'pay | pay\( | src/a.rs=1'
expect 'an empty list is not green' 1 'lists no job' '# nothing'

if [ "$fails" -ne 0 ]; then exit 1; fi
echo 'one-way-check.test: ok'
