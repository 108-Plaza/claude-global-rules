#!/bin/zsh
# studio-cargo.sh: run cargo on the Mac Studio without hitting "Too many open files (os error 24)".
# Why: the Studio's maxfiles soft limit is 256 (owner 2026-12-17: not raised), and ~/.cargo/config.toml routes every
# rustc through ONE shared sccache server. With several builds running, compile dies in a dependency crate with
# `sccache: … Too many open files (os error 24)`. Seen 2026-12-17 on three builds (jh-api #2575 ×2, #2573 clippy).
# Usage: studio-cargo.sh <any cargo args>   e.g. studio-cargo.sh +1.98.1 nextest run -p app_108heros_logistics --lib
ulimit -n 10240 2>/dev/null || ulimit -n 4096      # per-shell soft raise; no sudo; does not change the machine
export RUSTC_WRAPPER=                               # empty overrides config's rustc-wrapper = no shared sccache
export CARGO_BUILD_JOBS="${CARGO_BUILD_JOBS:-4}"
exec cargo "$@"
