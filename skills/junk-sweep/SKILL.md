---
name: junk-sweep
description: >-
  Find and remove junk in a repo: dead files nothing imports, skeleton bodies kept "for a later ticket", a second way of doing one job, vendored copies of another repo, and copy-pasted code that should reuse one helper. Measures with git grep and jscpd (Rust, Dart, TypeScript included), splits test from production copies, verifies every candidate, then deletes pure dead code and turns duplicates into reuse tickets. Use when the owner says ขยะ, junk, dead code, ลบโค้ดที่ไม่จำเป็น, เขียนซ้ำ, ควร reuse, duplicate, DRY, cleanup, or before a big refactor of an area.
---

# Junk sweep: survey, verify, delete, reuse

Owner 2026-12-04 (HEROS session): *"ผมคาดว่า งานมีขยะ จำนวนมาก"* · *"งานประเภทเดียวแยกไปทำใหม่ ทั้งที เป็นงาน ลักษณะเดียวกัน"* ·
*"มันควร reuse แต่กลับไปเขียนใหม่"* · *"ลบ โค้ด ที่ไม่จำเป็นออกให้หมด"* · *"แจ้งทุก เชสชั่น … ให้ เชวชั่นอื่น ทำเหมือนคุณ เพื่อกำจัด ขยะ"*.
Builds on the global rule 🧹 *One way per job* (no skeletons, no "for a later ticket", delete the old way once the new one has run live) and skill `software-design` § 2 (survey with command + sha).

**Why:** every agent that reads junk spends tokens on it and may copy it. A copy is a future bug fixed in one place and missed in the other: jh-api has two trip transition tables (ride vs delivery) that already disagree, and one row-lock query written inline 31 times beside a helper used 5 times.

## 1. Measure at origin, never at a working checkout

Shared clones sit on other people's branches. Export the default branch and scan that:
```bash
git -C <repo> fetch -q origin
mkdir -p <scan>/<repo> && git -C <repo> archive origin/main | tar -x -C <scan>/<repo>
```
Record the sha. Scan on a build machine with low `uptime`, never on a loaded laptop.

## 2. Seven categories, each counted with its command

| # | Category | How to find it |
|---|---|---|
| 1 | Lint suppressions hiding dead code | `git grep -nE 'allow\((dead_code\|unused)' ` · `eslint-disable` · `@ts-ignore` · `// ignore:` |
| 2 | Skeletons and "later" markers | `todo!()` `unimplemented!` `UnimplementedError` `SKELETON` `stub` `TODO` `FIXME`, outside tests |
| 3 | A second way (legacy, v1, fallback, deprecated) | `legacy\|deprecated\|_v1\|_old\|fallback` — each hit needs reading; many are comments |
| 4 | Orphan files | Rust: a `.rs` no `mod` or `#[path]` names. Dart/TS: a file no other file imports (last path segment AND full path; check barrels, `export`, dynamic import, Next.js route files) |
| 5 | Unused public functions | sample: `git grep -w <name>` count ≤ 1 |
| 6 | Backup files and artefacts | `*.bak` `*.orig` `*_copy.*` `*.old`, committed build output |
| 7 | Duplicate implementations | jscpd (below) + vendored copies of another repo (`diff -rq` against that repo's origin) + same-name helpers in two packages |

## 3. jscpd: it supports Rust and Dart, say so explicitly

The upstream "duplication-detect" skill configures only js/ts/python/go/java, which makes it look Rust-blind. jscpd itself knows `rust`, `dart`, `tsx` (check: `jscpd --list`).
```bash
jscpd <dir> --min-lines 10 --min-tokens 80 \
  --format rust,dart,typescript,tsx,javascript \
  --ignore "**/target/**,**/node_modules/**,**/*.g.dart,**/*.freezed.dart,**/generated/**,**/dist/**,**/.next/**,<vendored dir>/**" \
  --reporters json --output out-<repo> --silent
jq -r '.duplicates[] | [.lines, .firstFile.name, .firstFile.start, .secondFile.name, .secondFile.start] | @tsv' out-<repo>/jscpd-report.json
```
🔴 **Split test copies from production copies before reporting a number.** A path test (`test|fixture`) is not enough for Rust: inline `#[cfg(test)] mod tests` live in production files. Count a clone as test when its start line is at or after the file's first `#[cfg(test)]`. Measured 2026-12-04 on jh-api: by path 7,717 production lines; after the inline split 3,426. Most duplication there and in the Flutter app (~76,000 lines together) is test setup, which is a shared test-support module to design, not a delete.

## 4. Verify every candidate before it is called junk

- **Orphan:** search the full path, the file name, and the symbols it exports; check generated registries, `#[path]`, `part of`, barrels, route conventions. Compile or analyze after deleting.
- **Skeleton:** read the body. A header saying `SKELETON` goes stale once bodies are filled (jh-api `ride_share_rule.rs` still says SKELETON with one `todo!` left in 255 lines). Count `todo!`/`UnimplementedError` per file.
- **Ticket link:** a skeleton naming a ticket — read that ticket's state. Closed `not planned` or folded elsewhere ⇒ the skeleton is junk; the ticket that runs later adds what it needs (🧹).
- **Test-only code:** production code used only by its own test is dead; delete both.
- **Redundant tests:** run each test file alone with coverage and compare; rules and what to keep: skill `ticket-writing` § 🧪 *Tests belong to a behaviour*.
- Name each finding with `file:line`, the command and the sha (skill `software-design` § 2). "Not found" holds only as far as you searched.

## 5. Act: delete vs reuse

| Finding | Action | Who |
|---|---|---|
| Pure dead code (orphan, unused, test-only, dead skeleton, backup) | **one deletion PR per repo**, compile/analyze/tests of the touched crate or package green | Claude when the owner ordered the sweep; otherwise a `class:mechanical` ticket |
| Second way of one job | delete it once the kept way has run live; until then its entry point calls the kept function and the ticket stays open (skill `one-way` § 4). Two bodies today ⇒ a design + ticket | Claude designs; worker builds |
| Duplicate implementations | design the one home (helper, seam, package) per skill `software-design`, then a migration wave: one ticket per file, or one checklist ticket where the repo is at the 20-issue cap | Claude designs; workers build |
| Vendored copy of another repo | switch imports to the package, then delete the copy in the same PR; diff the files that differ first — they are local edits that must move upstream | ticket |
| Anything touching the 4 BLOCK groups, migrations, `DO_NOT_TOUCH` areas | stop and ask the owner | owner |

Never delete in a primary clone; use a worktree from `origin/<default>`. A deletion PR needs green CI, and a review when it touches logic other parts use (skill `review-and-merge` § 2).

## 6. Report

Per repo: a table of the seven categories (count, M = measured or S = sampled, `file:line` examples), the jscpd numbers split test/production, the top file pairs, then three lists: **deleted (PR)**, **reuse tickets**, **needs the owner**. End with `งานต่อเนื่องที่เสนอ`.
