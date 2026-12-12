#!/usr/bin/env bash
# Tests for bin/handoff-for-session. Run: bash bin/test-handoff-for-session.sh (exit 0 = all pass).
set -u
H="$(cd "$(dirname "$0")" && pwd)/handoff-for-session"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
fail=0
mkdir -p "$T/ws/sub" "$T/proj"

cat > "$T/ws/HANDOFF.md" <<'EOF'
# HANDOFF [session: Bank bot] · claude/aaaaaaaa · 2026-12-12 15:00 ICT
bank rows
# HANDOFF — heros lane controller `claude/bbbbbbbb` · 2026-12-12 15:15 ICT
heros rows
## sub-heading inside heros
more heros rows
# HANDOFF [session: Line Bot] · claude/cccccccc
line rows
EOF

# A session cleared from bbbbbbbb-…, whose transcript holds the title "108Heros".
printf '%s\n' '{"type":"custom-title","customTitle":"108Heros"}' > "$T/proj/bbbbbbbb-0000-0000-0000-000000000000.jsonl"
printf '%s\n' '{"type":"derived-from","sessions":[{"type":"claude_code_session","id":"bbbbbbbb-0000-0000-0000-000000000000","via":"clear"}]}' > "$T/proj/dddddddd-1.jsonl"
# A session titled "Bank bot" in its own transcript.
printf '%s\n' '{"type":"custom-title","customTitle":"Bank bot"}' > "$T/proj/eeeeeeee-1.jsonl"
# A session nobody wrote a section for.
printf '%s\n' '{"type":"custom-title","customTitle":"Screen Link"}' > "$T/proj/ffffffff-1.jsonl"
# A session past its first prompt.
printf '%s\n' '{"type":"custom-title","customTitle":"Bank bot"}' '{"type":"assistant","message":{"content":[]}}' > "$T/proj/99999999-1.jsonl"

run() { printf '{"session_id":"%s","transcript_path":"%s","cwd":"%s"}' "$1" "$T/proj/$1.jsonl" "$2" | "$H"; }
ctx() { python3 -I -c 'import sys,json; s=sys.stdin.read(); print(json.loads(s)["hookSpecificOutput"]["additionalContext"] if s.strip() else "")'; }
check() { # name, output, must-contain, must-not-contain
  if [[ "$2" == *"$3"* ]] && { [ -z "$4" ] || [[ "$2" != *"$4"* ]]; }; then echo "ok   $1"; else echo "FAIL $1"; printf '%s\n' "$2" | head -5; fail=1; fi
}

o=$(run dddddddd-1 "$T/ws/sub" | ctx)
check "cleared session gets its predecessor's section by claude/<id8>" "$o" "more heros rows" "bank rows"
check "  ... and is told its title" "$o" '"108Heros"' ""
check "  ... and not the next section" "$o" "other sessions" "line rows"

o=$(run eeeeeeee-1 "$T/ws" | ctx)
check "titled session gets its [session: <title>] section" "$o" "bank rows" "heros rows"

o=$(run ffffffff-1 "$T/ws" | ctx)
check "no section of its own: told to take none and ask" "$o" "do not pick up any of them" "rows"

o=$(run 99999999-1 "$T/ws")
check "later prompts print nothing" "x$o" "x" "handoff"

o=$(run eeeeeeee-1 "$T/proj")
check "no HANDOFF.md above cwd prints nothing" "x$o" "x" "handoff"

o=$(printf 'not json' | "$H"; echo "rc=$?")
check "bad input exits 0 quietly" "$o" "rc=0" "handoff"

exit $fail
