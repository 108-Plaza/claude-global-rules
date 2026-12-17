#!/bin/zsh
# studio-cargo.sh: run cargo on the Mac Studio WITHOUT sccache, and VERIFY it (lane 07477bf8, 17 Dec 2026).
# Why: ~/.cargo/config.toml sets rustc-wrapper = sccache. `unset RUSTC_WRAPPER` does NOT turn it off;
# only RUSTC_WRAPPER set-and-EMPTY does. Today a careful script used "unset" and silently ran under sccache.
# So this script does not trust its own export: it checks the live process tree and stops loudly if any
# compiler runs under sccache. COVERAGE: protects only builds started through this script; a direct `cargo` call bypasses it.. On the Studio, sccache died under load and left 8.9 GB orphan rustc processes.
# Usage: studio-cargo.sh <any cargo args>
ulimit -n 10240 2>/dev/null || ulimit -n 4096
export RUSTC_WRAPPER=                                  # set AND empty: overrides config's rustc-wrapper
export CARGO_BUILD_JOBS="${CARGO_BUILD_JOBS:-4}"
# pre-flight 1: the variable must be set and empty (unset would let the config win)
if [ "${RUSTC_WRAPPER+set}" != set ] || [ -n "$RUSTC_WRAPPER" ]; then
  echo "studio-cargo: FAIL pre-flight: RUSTC_WRAPPER must be set and empty" >&2; exit 97
fi
FLAG=$(mktemp -t studio-cargo)
rm -f "$FLAG"
cargo "$@" &
CPID=$!
# pre-flight 2 (live): for the first 5 minutes, no direct child of OUR cargo may be sccache
( for i in {1..30}; do
    kill -0 $CPID 2>/dev/null || exit 0
    if ps -Ao ppid=,command= | awk -v p=$CPID '$1==p && $2 ~ /sccache/ {f=1} END{exit !f}'; then
      echo "studio-cargo: FAIL: a compiler is running under sccache (child of cargo $CPID). Stopping OUR build." >&2
      : > "$FLAG"
      pkill -P $CPID 2>/dev/null; kill $CPID 2>/dev/null; exit 0
    fi
    sleep 10
  done ) &
WPID=$!
wait $CPID; RC=$?
kill $WPID 2>/dev/null
if [ -e "$FLAG" ]; then rm -f "$FLAG"; exit 97; fi
exit $RC
