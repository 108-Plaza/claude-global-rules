---
name: fleet-ci
description: >-
  CI and deploy procedure for the fleet: self-hosted runners only, where load can move, collapsing queued runs, the `ci:go` merge-turn label, the doc-only fast path, and the personal-staging / org-prod deploy lanes with copied workflows. Use when editing a workflow, when CI is queued or jammed, when a doc PR runs builds, or when touching deploy lanes.
---

# CI and deploy lanes

> Moved from `~/.claude/CLAUDE.md` at `ee7b381` (slimming step 2). Text is unchanged except: translated into English
> (each owner quote keeps the commit that first added the original), and infra-state tables replaced by pointers to `FLEET.md`.
> Since step 4 (2026-10-19) this skill is the source of truth; `CLAUDE.md` keeps only a headline summary that points here. Edit the rule here, and the summary only if a headline changes.

## 🔴 Every job runs self-hosted — GitHub-hosted is a failure, not a fallback

Owner's order 2026-09-21 *"Actions must use self-hosted runners"* (`98f7593`) · applies to **every workflow on both sides**, not just new ones ·
the source of truth is `108-Plaza/108-Ting-Ecosystem` → **`docs/CI_RUNNER_STANDARD.md` §1** (including the `# hosted-ok:` format) ⇒ edit the details there, not here

- `runs-on: [self-hosted, Linux, X64]` (Linux) · `[self-hosted, macOS, ARM64]` (macOS) · `[self-hosted, Windows, X64]` (Windows) —
  **never `ubuntu-latest` · `windows-latest` · `macos-latest`**, and never pin extra specialised labels
- ⚠️ **hosted has died on billing before** — 2026-09-20 a `windows-latest` job ended in two seconds before its first step with
  `The job was not started because recent account payments have failed or your spending limit needs to be increased`, so the gate never ran and the PR read as broken.
  🔴 **That is no longer the state — re-measure before repeating it.** Measured 2026-10-17 from `gh api "/organizations/108-Plaza/settings/billing/usage?year=<y>&month=<m>"`:
  October used **108 hosted Linux minutes, net $0.00** (inside the included allowance), the last on 2026-10-14 ⇒ hosted jobs do run today. The reason to stay self-hosted is cost and capacity, not a hard block
- **The only acceptable exception** = an OS the fleet has no machine for · ⚠️ **Windows is not that exception** — the org has a Windows runner ⇒
  **check `gh api orgs/108-Plaza/actions/runners` before claiming there is no machine** · if the exception really holds, write `# hosted-ok: <why the fleet has no machine for this>` above that `runs-on`
  and know the job will not run until billing is unblocked · registering a runner for a new OS is the owner's job
- **An enforcing gate exists but is not rolled out** — `108-Ting-Ecosystem/.github/workflows/hosted-runner-gate.yml` is a reusable workflow running
  `scripts/check-hosted-runners.sh`, which requires every hosted job to carry the marker · it is installed in **one** repo (itself) ⇒ every other repo with workflows has nobody checking it
- **Re-measure before citing any count** — leftovers move every week:
  ```bash
  gh api search/code -f q='"runs-on: ubuntu-latest" user:<owner> path:.github/workflows'
  ```
  and read the actual files (`grep -n "runs-on:"`), because code search also matches the word inside comments

## ⚙️ CI runner

Details and the `# hosted-ok:` format live in `108-Plaza/108-Ting-Ecosystem` → **`docs/CI_RUNNER_STANDARD.md` §1** ⇒ edit them there, not here.
🔴 **Runner inventories go stale — `gh api orgs/108-Plaza/actions/runners --jq '.runners[]|"\(.name)\t\([.labels[].name]|join(","))"'` before citing one.**

Runner pools, labels and the repo-level runner: `FLEET.md` § CI runners.
Lenovo's runner service and Warut's runner PATH: `FLEET.md` § CI runners.
- 🔴 **Jobs pinned to `pos108-ci` cannot land on Lenovo** — that label exists only on Dell, so they still queue on one machine
  ⇒ **remove `pos108-ci` from `runs-on`, leaving `[self-hosted, Linux, X64]`** (a workflow change, not a runner-label change) · find them with
  `gh api "repos/<slug>/contents/.github/workflows/<file>" -H "Accept: application/vnd.github.raw" | grep -n "runs-on:"` — `grep -n "runs-on:"`, never `git grep -l <label>` (comments match too)
- 🔴 **`runs-on` names the OS plus what the machine must have, never a preferred runner.** Owner's order 2026-10-18:
  *"It's probably stuck on the labels we pinned"* (`26c62f2`) · *"Instead of pinning, control which runners are switched on to run the work"* (`26c62f2`).
  - Where and how many jobs run is decided by **which runners are switched on** (§ 🔴 Runners stay off, below), not by labels.
  - A placement pin makes a job wait for the few runners carrying it while others sit idle. These are placement pins and must go: `pos108-ci` · `light` · `fast-mac` · `warut-mbp` · `heavy-build` · any machine name.
  - **Capability labels stay**, because without them the job lands on a machine that can't run it:
    - `k3s-node`: the job runs `helm`/`kubectl` against the k3s cluster on Dell.
    - `mac-studio`: Flutter lives at `/Users/yuth/develop/flutter` there, until another Mac has it.
  - A new capability label needs a reason written beside it in the workflow; adding labels to runners stays the owner's.
  - New workflows and tickets use `[self-hosted, Linux, X64]` / `[self-hosted, macOS, ARM64]` (+ a capability label only if the job needs it).
  - Measured 2026-10-18 at each repo's `main`: placement pins sat in 6 repos (`jh-api` · `pos108-core` · `pos108-slot-front` · `pos108_slot_api` · `xchange` · `note-front-end-main`); one ticket per repo removes them.
- **The broadest `runs-on` means GitHub picks the machine** ⇒ load is controlled by **which runners are switched on** (below), and spreads further only by **adding machines to the pool** or **removing specialised labels** from narrowly pinned jobs ·
  moving `runs-on` **within the same OS** moves nothing · 🔴 **moving to another OS really moves it** when the job is not tied to that OS — light gates (hash · clone · regex · text checks)
  on `[self-hosted, macOS, ARM64]` get a runner while Linux is saturated (`6719b7c`) · **condition:** no Linux-specific toolchain · 🔴 **a test job that runs on both OSes is not pinned to Linux.** Owner 2026-10-18: *"Who decided that?"* (`ad87c1b`) · *"You have to look at what is running there too"* (`ad87c1b`). The old "real build/test jobs stay on Linux" was an agent's line from when Lenovo gave several Linux machines. With Lenovo off, Linux means Dell alone, and it piled every api test there while the Mac Studio sat idle (xchange 2026-10-18). Before switching a runner on, look at what each machine is running and its load (`uptime`; the busy `_work/<repo>` list), and put the job on the idle one. A long test suite is split into partitions so it can spread over several machines.
- 🔴 **Never touch runner labels** — shared resource, owner only
- Faster CI is not permission to push guess-fixes — local verify must still be green first

## 🔴 Runners stay off · whoever pushes or merges switches on what its CI needs

Owner's order 2026-10-18 *"Keep one runner per machine; switch on when needed"* (`0346979`) · *"Because we can't control GitHub"* (`0346979`) · *"If we don't want it to run, keep it off"* (`0346979`) ·
*"Whoever pushes or merges must also control switching the runner on"* (`0346979`) · *"So the two go together"* (`0346979`) · Dell keeps two.

- **Why:** GitHub hands a job to any idle runner with matching labels, however loaded its machine is, and labels are the owner's ⇒ the one lever left is **how many runners are on**.
  Measured 2026-10-18: Dell with 5 org runners + ~44 repo listeners on ran at load 72–92 on 64 threads, and the same `rust-project-backend` job took 32–47 min instead of 4–11.
- **Standing state: every runner is off, on every machine** (owner, later the same day: *"Better to switch them all off"* (`d72e467`) · *"I think keeping them off is best"* (`d72e467`) · *"Because then it runs on the right machine"* (`d72e467`)). An always-on runner takes any job its labels match, so a heavy build can land on a machine that won't finish it (*"the weak ones won't finish the work"*, `d72e467`). Every runner stays registered and won't start at boot or login.
- **The pusher or merger surveys first, then switches on** (*"Whoever pushes or merges can choose which machine to run on"* (`d72e467`); owner 2026-10-20 *"คน push หรือ merge ไป เปิด runnerรอ แค่นั้น"* · *"ai ต้องดู เอง ว่าจะเปิด เครื่องไหน"* · *"สำรวจ ก่อน แล้ว เปิด รันเนอร์"* · *"ดูจำนวน ดู ทรัพยากร ว่า มีพอไหม"*):
  - 🔴 **Run `scripts/runners.sh open <the job's runs-on labels>`** (e.g. `self-hosted,macOS,ARM64` or `self-hosted,Linux,X64`), once per job you are about to start. It prints a survey of every machine the labels allow (runners on vs cap, load room, free memory) and switches on one runner on the machine with the most room. Never pick a machine from habit.
  - 🔴 **Dell takes at most 10 runners, the Studio 2** (owner 2026-12-08 *"เพิ่มโควต้าให้ อีก 1 เท่า"* · *"เพื่อไม่ให้ รอกัน"* · *"เพราะงานเบาแล้ว"*: CI runs no tests any more, so the load and `syspolicyd` reasons below no longer bind; caps doubled, 108-Ting-Ecosystem PR 290). Before: Dell 5, Studio 1 (Dell raised 4 → 5 on 2026-11-14, owner *"ยกเพดาน Dell เป็น 5"*, after `dell-org-ci-4` was re-registered; 108-Ting-Ecosystem PR 282) (owner 2026-10-20 *"dell รับงาน ไม่ควรเกิน 2 งานให้ กระจาย ออกไป ที่ เครื่องอื่น"* · *"studio ก้เหมือนกัน"* · *"ถ้ามี รัน 2 แล้วต้องกระจาย"*). Dell raised from 2 to 4 the same day: *"Raise Dell's cap from 2 to 4: it is a 64-CPU machine at load ~6. Keep the Studio at 2."* (PR 260). The Studio went down to 1 later that day: *"Enforce it by keeping at most one Studio runner on (Studio max 1 in runners.sh). Other jobs spread to the other Macs."* Two jobs at once each list hundreds of fresh test binaries, and `syspolicyd` holds every first launch 40–55 s in one queue (xchange#3237; 108-Ting-Ecosystem PR 264). `runners.sh on` refuses past the cap; `auto-off` switches off idle runners past the cap at once. Overriding it (`RUNNERS_OVER_CAP=1`) needs the owner.
  - **Every machine helps** (owner, same day *"คือให้ ทุกเครื่อง ทำงานช่วย กัน"*, replacing "never heavy work on the Mac mini, jam or Warut"): macOS jobs may go to the Studio, MacBook Yong, Mac mini, Warut or jam. A small machine is protected by its load room and free memory: without room for one more job, it gets nothing. Labels still decide what fits (jam's runners carry no `macOS`; `mac-studio` pins to the Studio).
  - **Linux jobs have only Dell** while the Lenovo is off, so past Dell's 4 they queue. That is a missing machine, not a placement bug.
  - **Switch on only as many as the work in this round needs.**
- **The switch is `108-Ting-Ecosystem/scripts/runners.sh`:** `status` · `on <machine> <runner>` · `off <machine> extras` · `auto-off`.
  - It never switches off a busy runner or a system unit.
  - No switch needs `sudo` (owner: *"Switching on/off needs no sudo; you control the runners yourself"*, `d72e467`): every runner is a macOS LaunchAgent or a Linux user unit (`systemctl --user`). Dell's last two system units moved over at 2026-10-18T02:52Z, and none is enabled since.
  - On the Mac Studio, every 5 min:
    - **`auto-on`** is the backstop when nobody switched anything on (owner: *"When there is work, a runner must be switched on too"*, `16ba415`). A job queued over 2 minutes gets a runner on **the machine with the most load room** among those its labels allow (owner 2026-10-20 *"Load balance for runner"* · *"กระจาย รันเนอร์ ตามเครื่อง"*, 108-Ting-Ecosystem PR 251):
      - Pools: Linux → Dell · macOS/light/no OS → Studio, MacBook Yong, Mac mini, Warut, jam (PR 255). A label only one machine's runners carry (`mac-studio`, `warut-mbp`, `jam-mbp`) pins the job there. Dell stops at 5 runners, the Studio at 1.
      - Room = 1.0 × cpus − 5-min load (0.8 until PR 259), and −1 when free memory is below what one more job needs (Dell 16 GB, Macs 4–6), read once per round; each runner switched on spends its job's share (Dell 12, Mac 4) for the rest of the round, and a machine with no room for one more job gets nothing. Unreadable load ⇒ at most 3 on, ranked last.
      - First live round 2026-10-19T20:28Z: Studio 3 runners, MacBook 2, then it waited at Studio room 0.23 instead of piling on.
      - Repos in `RUNNERS_SKIP_REPOS` (default `pos108-terminal`, owner 2026-10-20 *"terminal ไม่ต้อง รัน"*, PR 252) never get a runner switched on.
      - Details and env knobs: `docs/CI_RUNNER_STANDARD.md` § 5.1.
    - **`auto-off`** switches off any runner idle for 15 minutes, so a runner switched on for a job goes off again after use (*"The 2nd or 3rd runner must be switched off after use too"*, `f58643f`).
  - Details: `docs/CI_RUNNER_STANDARD.md` § 5.1.
- **Who switches:** the repo's **lane controller** (or the merger or batch merger it names) switches on what its work needs **before** dispatching or merging, because it knows which machine the work needs (owner 2026-10-18: *"The controller, or whoever, is the one who switches the runner on"*, `16ba415`). Implementers don't switch runners.
  - 🔴 **Every lane manages its own runners, every round** (owner 2026-10-18 *"Every lane must manage its runners too"*, `b9af5f7`). `auto-on` is a backstop, not the plan: it waits 2 minutes and runs every 5, so a lane that leaves it to `auto-on` waits up to ~7 minutes per job.
    - Each controller-loop round: list your repos' queued jobs (`gh api "repos/<slug>/actions/runs?status=queued"` → each run's jobs and their `labels`) and switch on a runner on the matching machine for every job waiting more than a minute.
    - Before a push, a batch build or a merge that will start CI, switch the runners on first.
    - All lanes share one pool, so a runner you switched on may take another lane's job first. Count what is busy and with which repo before deciding you have enough (`ps -eo args | grep -oE 'actions-runner[^/ ]*/_work/[^/ ]+'` on the machine).
    - Why: 2026-10-18 05:08–05:12Z an xchange PR's macOS jobs waited 4 minutes while the one macOS runner on ran another lane's job and the Studio runners sat off.
  - **One switch owner per round.** Write on the lane's notice issue what you switched on, and switch your extras off when the round ends.
  - Don't switch off another session's extra: `auto-off` does that once it is idle.
- **Cost:** with every runner off, **every PR's CI queues until someone switches a runner on**. That is the intended trade: jobs run only where someone chose. A repo served only by a repo-scoped runner (the `yuthstyle88/*-dev` mirrors and their `deploy/staging` lane, at least) **queues until that runner is on**.
  - A queued job never goes red; GitHub cancels it after 24 h.
  - So a check that sits `queued` with nothing on ⇒ switch its runner on. It is not broken code.

## 🧹 More than 3 CI runs queued = collapse into one run

Owner's order 2026-09-24 *"If more than 3 CI jobs are stuck waiting, collapse them into a single run"* (`3e2edc5`) · applies to **every repo, every session that sees it**, no need to ask again

**Principle:** *"If the last one runs green, they all pass anyway"* (`396f746`) · *"There is no need to run them one at a time"* (`396f746`) (owner 2026-09-24) — the latest commit of a line
contains all earlier commits ⇒ green on the latest = the earlier ones pass too · running intermediate commits one by one *"It's a waste of time"* (`396f746`) because *"Basic tests were already run before pushing"* (`a119b0d`) (Lifecycle step 6 — verify locally to green before push) ⇒ CI is the final confirmation gate, not a per-commit test runner

**Count:** runs with `status=queued` in one repo · **more than 3 ⇒ cancel down to one**
- **Same line (main/master or the same PR)** ⇒ keep only the **latest commit**, cancel the older waiting commits — main included
  (replaces the old concern from `pos108-core#1733`) · if the latest goes red, then find which commit broke it (bisect) locally
- **Different PRs** ⇒ keep the PR that will merge next (already PASS / p0), otherwise the newest · the rest run when their merge turn comes
  (`strict=true` repos must update-branch before merge anyway ⇒ runs before that are wasted)
  · 🔴 if you don't know which PR merges next ⇒ **skip that repo and let the lane controller sweep it** (real incident 05:01Z: `jh-api#798`, which was the CI fix itself, got cancelled and had to be re-run)

🔴 **Never cancel:** runs that are `in_progress` · deploy/release/promote (`release-image` · `Promote to staging` · `deploy/*`) ·
`workflow_dispatch` the owner triggered · light gates `independent-review` / `Issue link` **may be cancelled only as duplicates within the same PR**
(keep the newest per PR) — every PR must have one, otherwise the gate hangs
```bash
gh api "repos/108-Plaza/<repo>/actions/runs?status=queued&per_page=100" \
  --jq '.workflow_runs[]|"\(.id) \(.name) \(.event) \(.head_branch) \(.created_at)"'
gh api -X POST repos/108-Plaza/<repo>/actions/runs/<id>/cancel
```
- The permanent fix is one `concurrency` group per repo for PR runs (`…-pr` + `cancel-in-progress: false` ⇒ 1 running + 1 waiting) —
  put in place 2026-09-24 at `pos108-core#2192` · `108-agent-queue#809` · `pos108-terminal#720` · `jh-api` following `#797`
  · this rule is the sweeper for what concurrency doesn't cover (other workflows · repos not yet fixed)
- Single-queue repos ⇒ **merge one PR at a time and re-run only when the group is free** — re-running several at once = they fight over the waiting slot
- 🔴 **The single waiting slot goes to the PR pushed most recently, not to the PR whose merge turn it is** (measured 2026-09-24 aq: the next PR got bumped ≥6 times in one day) ⇒
  the owner chose option B: **a PR's required CI runs only on PRs labelled `ci:go`** · PRs without the label ⇒ the required check fails fast (not skipped) and sits in its own group
  · in use at `108-agent-queue` (#831 · PR 832 `a544b54`) · `jh-api` (#815 `5ba573e`) · `pos108-core` (#2273 · PR 2274 `de8c8c2` · 2026-09-26)
  — in these repos, **org-side** PRs without the label ⇒ `cargo check + test` is red at the step `Wait for merge turn (ci:go)` **on purpose, not broken code** ·
  the check tests `github.repository` ⇒ PRs on the `yuthstyle88/*-dev` mirrors (outsiders can't add labels) run it without the label (pos108-core #2277 · jh-api #946 · 108-agent-queue #893 · 2026-09-27 — all three ci:go repos covered) ·
  🔴 **Every repo, every heavy PR workflow** (owner 2026-11-21 *"ปรับการรัน ci เฉพาะ merge เข้า main พอ"* · *"เพราะมันรันมากไป"* · *"ปรับ ทุก repos"*):
  since 2026-12-08 PR CI is the format check only (§ 🖥 below), so `ci:go` gates the required check and any heavy job a repo has not removed yet: it does real work **only at the merge turn**; every other PR push fails at `Wait for merge turn (ci:go)` in seconds ·
  push to the default branch, dispatch, schedules and deploy workflows are unchanged · light gates (`issue-link`, `independent-review`, `hosted-runner-gate`, grep-only hygiene) stay ungated ·
  a new `pull_request` job that builds, lints or tests = review **FAIL** (§ 🖥) ·
  rolled out on 2026-11-21 to the org repos that lacked it, one PR per repo on branch `chore/ci-go-merge-turn` (measured that morning: only `108-agent-queue` · `jh-api` · `pos108-core` · `park108` had it; ~50 repos ran full CI on every push)
  · **Why:** CI ran on every push of every PR on the same few self-hosted machines, and each push threw the previous run away; one run at the head that merges (strict repos are up to date by then) is the one that counts
  · **When its turn comes:** the lane controller/reviewer adds `ci:go` (one PR at a time) **before** push/update-branch
  ⇒ run ⇒ verdict ⇒ merge ⇒ remove `ci:go` · FAIL ⇒ remove `ci:go` · the label must be in the payload when the event fires ⇒ adding it later and rerunning **does not see the label**
  · a PR that is not behind (update-branch unavailable) ⇒ the author pushes one empty commit after the label is added ·
  🔴 **update-branch = new head = new verdict + must win a slot again** ⇒ do not press it on a PR waiting for a slot without asking the lane controller (2026-09-26 PR 2268: two update-branches from an unidentified session ⇒ verdict re-bound 3 times)
- ⚠️ Light gates queue behind `cargo` because they use the same runners (measured 04:56Z: 46 waiting · 29 light gates · 7 real builds) — separate runners for light gates require adding a label = owner's job

## 📄 Doc-only changes run no build or test CI

Owner's order 2026-10-09 *"Doc work doesn't need CI; check that, and make it a central rule"* (`0440977`) · applies to **every repo, both PRs and pushes to main**

A change that touches only docs (`*.md` · `docs/**` · design docs · blueprint HTML · `.ai_context`/`HANDOFF.md`) **must not compile, test, lint or build anything**.
Every CI run on a doc-only change is a runner taken away from code PRs waiting on the same machines.

- 🔴 **Required checks must still report green.** Give each required workflow a doc-only fast path: an early step that diffs the change and makes every heavy step `if: skip_build != 'true'`.
  **Never `paths-ignore` a required workflow**: a required check that never reports blocks the PR forever.
- 🔴 **The fast path must not wait for a heavy runner or start services.**
  - Decide "doc-only?" in a light first job.
  - Put `services:` (postgres and the like) and heavy steps in a second job gated on that decision.
  - A light job may run on the macOS pool (🖥 Big builds / ⚙️ CI runner: light gates there do not queue behind builds).
- **Check:** on a doc-only PR, every workflow finishes with **no build/test step run** and **no `services:` container started**. Look at a doc PR's job steps (`gh api repos/<slug>/actions/runs/<id>/jobs`).
  A repo where a doc PR still runs build/test ⇒ open a ticket in that repo. That is part of every controller's bottleneck survey.
- **Evidence 2026-10-09 `xchange`:**
  - Doc PR 565's `web` job ran typecheck + test + build, because `web.yml` has no doc filter.
  - Its `api` job skipped correctly (37 s of work) but waited **5 min** for a Dell runner and still started a postgres container.
  - Meanwhile 6 code PRs with PASS sat waiting for the same runners.

## 🖥 Tests run once, on the machine — CI runs no tests at all

Owner 2026-12-08 (RPB note lane, claude/1b865044): *"ปัญหาอีก อย่าง ที่ทำให้ งานช้า ผมว่าควรตัด รันเทส ใน ci ออก"* · *"เพราะ มันรันที่เครื่องแล้ว ไม่จำเป้นต้องรัน ซ้ำซ้อนกัน อีก"* · *"ผมดูมานาน แล้ว มันไม่ได้ จำเป็น ต้องรัน ซ้ำๆ กัน เลย"* · *"ทำให้งาน ช้าแล้วกิน cpu โดยไม่ได้ อะไร เพิ่ม"* · *"ใช้กับทุก repo เลย ไม่ต้องแค่ RPB"* · *"CI ควรรัน นิดเดียวเท่าที่จำเป็น เพราะ เราเทสแล้วก่อน เอาขึ้น git"* · *"มันคือคอขวดที่เห็น ๆ แต่ไม่มีใคร เสนอตัดมันออก"* · then *"ดังนั้นควร ตัด test ออกจาก ci ทั้งหมด"* · *"ทุก repos"*.

**Why:** the same tests ran twice, once by the author and again in PR CI. RPB PR CI took 18–20 min a run (main 2026-12-07 08:34→08:52 UTC), every PR queued behind one `pr` group, and runner CPU went to a result already known.

- **Every CI event** (pull request, push, merge group, schedule, `feat/*` → main): CI runs only the format check (seconds, no build). Lint (`clippy --all-targets` / `analyze` / `tsc`), tests and schema-drift checks run on the author's machine — the runners are the same fleet machines, so running them again there is the same run twice (owner: *"runner ก็รัน ที่เครื่อง dev อยู่เท่ากับ รัน ซ้ำ ๆ เรื่องเดิม ๆ"*). No test step, no build for testing, no service containers, no nightly test schedule. Deploy workflows keep their image build but run no tests in it.
- **One exception, the dependency CVE scan** (owner 2026-12-08, choosing *"Keep weekly scans only"*): each Rust repo keeps one `supply-chain.yml` on `schedule` (weekly) + `workflow_dispatch` only, never on PRs, running `cargo deny check advisories` (or `cargo audit`). **Why:** unlike tests it finds new CVEs in code nobody changed, so the author's run is not the same check (S5 OWASP). On a finding it opens (or comments on) one issue titled `Dependency advisory: <crate>`; it never blocks a merge.
- **The author runs the tests before marking the PR ready:** the affected set the repo's plan script picks (§ 🎯 part 1), with the same command the plan prints, on a build machine (skill `fleet-builds`). The PR body has a `## Tests run` block: fmt, lint and test commands, the machine, the head sha, and each exit code. A new push ⇒ re-run and update the block.
- **The reviewer** checks the block names the current head and the plan's set. Missing, stale head, or a hand-picked subset ⇒ **FAIL**. The reviewer runs only the named tests it needs to prove something (skill `fleet-builds`), never the suite.
- **The full suite runs on a build machine, not in CI**: the sub-controller or merger runs it before opening the `feat/*` → main PR and puts it in that PR's `## Tests run` block (§ 🎯 part 3).
- **Moving a repo:** delete the test jobs and steps (🧹 one way per job: no gated or commented-out copies). A job whose name is a required check keeps its name and runs the fmt check, so branch protection needs no edit.
- Known cost, accepted by the owner: a wrong local run is no longer caught by CI. 2026-12-08 PR 2120: the author ran the reason-registry test in the wrong workspace and CI caught it. The `## Tests run` block and the reviewer's check are what stand in for CI now.

## 🎯 Tests run only what a change can affect · every test runner takes a filter

Owner's order 2026-10-20 (xchange, BE controller claude/a90ab16c) *"ตัวเทส เราแยกเป็น แต่ละ crate แล้วใช่ไหม crate ไม่ได้ แต่ ก็ไม่ต้องรันเทส"* ·
*"ระบบ เทส ควรมี การ filter ได้ มันจะได้ สะดวกต่อการรัน เทส"* · *"ใส่ไว้ในกฏกลาง เพื่อเป็น มาตรฐานการเทส ต่อไป"* · applies to **every repo, every language**

**1. The scope follows the change.**
- A test run (on the author's machine) computes the **affected set**: the packages whose files changed, plus every package that depends on them (reverse dependencies from `cargo metadata`, or the JS/Dart workspace graph).
- It tests only that set. A crate nothing touched runs no tests.
- A one-function ticket into `feat/<x>` runs only its own tests; the whole affected set runs before `feat/<x>` goes to main (owner 2026-12-28).
- 🔴 **Unknown means everything.** An unreadable diff, a metadata failure, or a change to the workflow, toolchain, lockfile or shared test fixtures runs the full suite. A plan that guesses "nothing affected" hides breaks.
- The plan is a script with its own self-test, not inline YAML.

**2. Every test entry point takes a filter, with the same shape locally and in CI.**
- **By package:** `-p <crate>` · `--filter <pkg>` (pnpm) · the package directory (Flutter).
- **By test name:** `cargo nextest run -E 'test(<name>)'` · `vitest run <path> -t <name>` · `flutter test --plain-name <name>` · `playwright test -g <name>`.
- **A re-run after a failure** runs only the tests that failed, never the whole set again.

**3. The full suite still runs before a feature branch lands.** The sub-controller or merger runs everything on a build machine before the `feat/*` or batch → main PR (skill `lane-controllers`), not in CI (§ 🖥).

**Check:** on a PR or push that touches one leaf crate, the test job names only that crate and its dependents. A dispatch with `filter=test(<one test>)` runs that test alone.
A repo without part 1 or 2 ⇒ open a ticket in that repo. That is part of every controller's bottleneck survey (same as 📄 Doc-only).

**Evidence 2026-10-20 `xchange`:**
- Parts 1 and the re-run half of 2 exist: `.github/scripts/api-test-plan.sh` (reverse-dependency plan), `api-ci-plan.sh`, `api-rerun-filter.sh`, each with a `.test.sh`.
- Part 2's manual filter does not: `api.yml`'s `workflow_dispatch` has no inputs, and `api-ci-plan.sh` plans `--workspace` for every non-PR, non-push event.
- So checking one CI change (run 39366389664) cost the whole 4-partition suite.

## 🚀 Deploy lanes — personal ships staging · org ships prod

Owner's order 2026-09-21: *"Have the personal-side git deploy staging, and adjust its actions by copying them from the org"* (`a55bf22`) · *"Have the org deploy prod"* (`a55bf22`)

| Side | repo | Lane it may push | Who works there |
|---|---|---|---|
| **personal** `yuthstyle88/<repo>-dev` | mirror of org | **`deploy/staging` only** | developers not in the org (no access to org repos) + work not yet reviewed |
| **org** `108-Plaza/<repo>` | the real one | **`release/prod`**, plus `deploy/staging` in the 7 repos below | the agent fleet · all PRs/reviews/merges |

- 🔴 **Never push `release/prod` from the personal side, nor `deploy/staging` from the org side outside the 7 repos below** — once lanes cross,
  nobody can say which commit the running thing came from
- 🟡 **The org owns staging in 7 repos: `jh-api` (owner 2026-11-18, `jh-api#1813`), `pos108-core`/`pos108-orders`/`pos108-admin` (owner 2026-11-22 "Approve both", `pos108-core#2681`) and `Livechat-Platform`/`108jobs-web`/`108heros-web` (owner 2027-01-01 "แก้ให้ ตรงกัน")**: their mirrors have Actions off, so `deploy/staging` there built nothing · the org's own `deploy/staging` → staging, the lane guard passes only the org, and staging deploys only on the owner's order (no auto-promotion) · every other repo keeps the rule below
- 🔴 **Every other org repo has no staging lane**, and "never push" alone does not hold it ⇒
  workflows must decide the lane by the pair **(repository, branch)**, not by branch alone — one file for both sides
  (the bridge does **not** sync `.github/` · the mirror gets a manual copy from org per the section below ⇒ a guard in one file lets
  the same copy work on both sides · **after changing the org side, always open a PR copying it to the mirror too**, otherwise the mirror has no guard) · reference pattern `jh-api#830`:
  a lane guard step in the first job allows only `108-Plaza/<repo>:release/prod` and `yuthstyle88/<repo>-dev:deploy/staging` (in the 7 repos: both lanes from the org, none from the mirror, and no workflow copy is made there);
  everything else goes red before building + each deploy job checks `github.repository` · the org-side `deploy/staging` branch may be deleted
  once that repo has the guard (tag `backup/*` first if it has commits main doesn't have)
- 🔴 **`deploy` can still be ordered only by the owner** (old rule unchanged) — this rule says *where to push*, not *when to push*

- 🔴 **Deploy through helm, with the flag in `VERSIONING_STANDARD.md` § 4:** `helm upgrade <rel> <chart> --reset-then-reuse-values --set image.repository=… --set image.tag=sha-<short>`. Never `kubectl set image`.

**Why the personal side gets a staging lane** (owner 2026-09-21): *"So developers on the personal side can deploy to Dell (staging)"* (`a55bf22`)
— people outside the org cannot open PRs on the org side and cannot read org private repos (measured 2026-09-20: `koeylp` = `permission: none`
on `108-Plaza/108heros-flutter`) ⇒ if the mirror had no staging lane, their work would never reach a test machine ·
this lane's destination is **k3s on Dell (`ibrowe.com`) namespace `staging`**, the same machine where the whole fleet's runners live
⚠️ the staging lane from mirrors has had an infra-level blocker (GHCR pushes colliding when builds run concurrently) — **deploy one repo at a time, never fire in parallel**
- ⚠️ **The lane name `prod` does not mean there is real production** — actual status is in [`STATE.md`](STATE.md) (no app is in production yet)

## `.github/workflows/**` on the personal side = a copy from org

**This reverses the old rule that said workflows on the two sides are "intentionally not synced"** — that left the mirror with fewer
and older workflows (measured 2026-09-21: org `pos108-core` has 13 files · `pos108-core-dev` has 6 · missing `independent-review` ·
`promote-staging` · `issue-link` · the new `supply-chain`) ⇒ the side people outside the org actually use was the side with the fewest gates

**Correct method:** copy the whole file from org, then change **only two things**
1. **Lane trigger** — `branches: [release/prod]` ⇒ `branches: [deploy/staging]` (the mirror has no prod lane)
2. **`runs-on`** — make it `[self-hosted, Linux, X64]` per the standard (the mirror still has `[self-hosted, pos108-ci]` in several files
   — same pool but needlessly narrower)

## 🚫 `[skip ci]` in a commit message — full rule

_Moved verbatim from the global rules `CLAUDE.md` (Standard Task Lifecycle, step 9) on 2026-11-27._

   - 🔴 **Never put `[skip ci]` anywhere in a commit message** (in the body counts too, not just the subject line) —
     GitHub suppresses the whole workflow **before creating jobs** ⇒ required checks never report ⇒ `mergeStateStatus = BLOCKED`
     permanently with no red check to look at ⇒ **step 11 becomes impossible** · measured 2026-09-23: 8 of 10 repos swept have
     required checks on `main` (2–6 checks) · real incident at `park108#943` — `claude-global-rules#2`
     ```bash
     gh api repos/<slug>/branches/main/protection --jq '.required_status_checks.contexts'
     ```
     **Saving CI on doc-only PRs is the workflow's job, not the commit message's** — see skill `fleet-ci` § 📄 Doc-only changes
     (done example: `park108/.github/workflows/ci.yml`)

## ⚙️ Runners off by default — full rule

_Moved verbatim from the global rules `CLAUDE.md` on 2026-11-27; the headline stays there._

- 🔴 **Every runner is off by default** (owner 2026-10-18 *"ปิดหมด เลย ดีกว่า"*) — **the lane controller / pusher / merger switches on what its CI needs, on the machine that suits the job, before pushing or merging** — 🔴 **survey first: `108-Ting-Ecosystem/scripts/runners.sh open <job labels>`** picks the machine with the most room (load + free memory) and switches one runner on; no sudo · 🔴 **Dell at most 10 runners, the Studio 2; every other machine helps** (doubled owner 2026-12-08 *"เพิ่มโควต้าให้ อีก 1 เท่า"* · *"เพื่อไม่ให้ รอกัน"* · *"เพราะงานเบาแล้ว"* · before, Dell 5: owner 2026-11-14 *"ยกเพดาน Dell เป็น 5"* · owner 2026-10-20 *"dell รับงาน ไม่ควรเกิน 2 งาน"* · *"คือให้ ทุกเครื่อง ทำงานช่วย กัน"* · Studio 1: *"Enforce it by keeping at most one Studio runner on (Studio max 1 in runners.sh). Other jobs spread to the other Macs."*) · `auto-on` is only a backstop, `auto-off` stops idle runners after 15 min · a check sitting `queued` with nothing on = switch its runner on, not broken code
