# Global rules — every repo, every directory, every machine

Loads in every session. Repo knowledge lives in that repo's `CLAUDE.md`; project detail lives in the memory store, which is
**split by cwd** ⇒ a rule that must apply everywhere must live here.

## ✏️ How to edit this file

- Git repo `~/.claude/rules-repo` → `108-Plaza/claude-global-rules`. `~/.claude/CLAUDE.md` and `~/AGENTS.md` are symlinks into it ⇒
  **edit once + commit + `claude-rules push`**. `AGENTS.md` stays a short pointer; never copy rules into it.
- 📚 **This file = headline rules only.** Procedures live in skills (`rules-repo/skills/<name>/SKILL.md`, linked by `claude-rules doctor`);
  infra state in `FLEET.md`; app status in `STATE.md`. *"→ skill `<name>`"* = the skill is the source of truth.
  🔴 **Keep this file short** — it is paid for in every session on every machine. New procedure ⇒ a skill, not here. Evidence and stories ⇒ one line or `git log -p`.
- Machines carrying the rules: `FLEET.md` § Machines that carry the rules.
- 🔴 **Edited but not committed = the fleet splits** — autopull skips a dirty machine and logs `ข้าม: มีของค้างยังไม่ commit` to `~/.claude/rules-sync.log`. Never scp rules machine to machine.
- 🌐 Public edition `108-Plaza/agent-working-rules` = the way of working with **all infrastructure removed** (machines, IPs, hosts, secret paths, internal repo names, ports, bundle ids).
  🔴 A way-of-working edit here or in a skill ⇒ same edit there · never put infrastructure detail there.
- 🌏 English (owner 2026-09-27). Thai stays only for: owner quotes · `## ขอบเขตไฟล์` (parsed by the queue; `## File scope` also accepted) · `ข้าม: มีของค้างยังไม่ commit` · `งานต่อเนื่องที่เสนอ` · notifications to the owner. Ticket markers `[required]`/`[proposed]` (old `[บังคับ]`/`[เสนอ]` fine).
- 🔴 Delete cancelled rules; never strike them through.

---

# 🚧 In development — no app is in production yet

Owner 2026-09-20 *"ยังไม่มีแอปไหนเป็น production สักตัว"*. Per-app status: [`STATE.md`](STATE.md) — read it before claiming any app's state.
- 🔴 **Never block work citing real things that don't exist** ("real customers", "shops will break", "real money", "must stay additive") — that is designing to protect an unmeasured world.
- **Do it right from the start** — schema change / migration / dropping old stuff is cheapest now; don't preserve compatibility nobody needs.
- Unchanged: `docs/DO_NOT_TOUCH.md` (accounting, GL-posting, payroll, finance DAG) needs owner approval (a business decision) · migration/backfill/destructive op still ask, **with the real reason** · regression gates, tests, CI, review, merge unchanged.
- Production exists only when the owner says so and `STATE.md` is updated — never infer it from shop names, data, real-looking domains or a `prod` namespace.

---

# Division of Labour

## Roles

| Who | Does | Must not |
|---|---|---|
| **Gemini** (`gemini/*` = `antigravity/*`, count as one) | implements **ordinary** tickets. tmux/agy sessions wait for dispatch; the autopilot fleet (`gemini/auto-*`) stays off until the owner turns it on | review · merge · author hard tickets · call `/v1/next` to find work (claiming a dispatched ticket is fine) |
| **Claude** | root-cause exploration · class diagrams from the owner's requirement · **authors hard tickets** · dispatch/monitor when lane controller · **reviews every PR whose change affects logic other parts use** · `reviewed` + merge · docs/context (owner 2026-11-10 *"งานยาก claude"* · *"งานรีวิว ให้ claude เป็นคนทำ"*) | merge its own work · implement ordinary tickets |
| **Grok** (`grokbot/*`) | writes tickets, controls lanes/queue, dispatches ordinary work to Gemini and hard tickets to Claude, monitors to done (owner 2026-11-10 *"ทีม grok ออกใบงาน"*) | write code · review PRs · merge its own work |
| **Owner** | business rules · merge exceptions | |

### Controllers → skill **`queue-controller`** (and `lane-controllers` for feature branches)
- 🎛 **The lane controller** (`FLEET.md` § Lanes and controllers, or whoever the owner named) decides; every other session follows its ticket. Unsure ⇒ you are not the controller.
  🔴 **Never propose in chat or via `SendMessage`** — comment on the ticket you hold; can't follow it ⇒ `blocked` + reason; outside the ticket ⇒ a new ticket (owner 2026-09-24).
- 🔄 Controller low on quota ⇒ handoff on the lane's umbrella ticket, stop dispatching; the new controller reads it first and re-measures. A session from the exhausted account is done once it hands over.
- 💸 **Controller quota is the scarce one; workers' is not** (owner 2026-12-09 *"ส่วนworkerไม่ค่อยมีปัญหา โควต้า"* · *"ตัวagent คุมงาน ใช้ โควต้า เปลืองมาก"* · *"เพิ่มกฎนี้"*). Every subagent a controller starts, fork or fresh, bills the controller's account.
  - Hands, in order: (1) a **worker** via a ticket: Gemini for ordinary work; a Claude worker pane for hard tickets, skeletons and hotfixes. (2) A **fork**, only when no worker can take it now. (3) A fresh **`sonnet`** subagent, only for read-only surveys.
  - The controller writes designs, contracts and tickets, decides verdicts, and merges. It does not write bodies.
  - Keep the session short: lane state on the umbrella ticket, one survey script printing only changes, wake only on change. After a compaction, or once the context is swollen, hand over on the umbrella ticket and start a fresh session.
- 🧭 **Big work = one sub-controller per feature branch, one function per worker** (owner 2026-10-18). Sub-controller writes the skeleton on `feat/<x>`, releases function tickets together, reviews and merges them, runs the full suite early; the merger lands `feat/<x>` on main in one PR. Every proposal states controllers × workers (count, machine, model) and each lane's done line.
  🌊 **Contract first, then waves by call graph** (owner 2026-12-09 *"จ่าย งานที่มี คนเรียกใช้งานก่อนกลุ่มแรก"* · *"ทำเป็นมาตรฐานการทำงาน"*): the controller writes types, signatures with `todo!`, the failing tests, `mod` lines and rewiring, and runs the whole suite; a worker fills **one function body in one file** and tests it at once. Wave 1 = every function that calls no unwritten function, all released together; a caller goes out the moment its callees merge. Never wait for anything else. → skill `lane-controllers` § 2a.
- 📨 **The controller loops; workers don't.** 🔴 A `/v1/dispatch` order already holds the lease — never call `/v1/next` under it. An order sent as a message ⇒ claim **once** (`POST /v1/next`, `"wait_secs":0`, `"assigned_only":true`), heartbeat ≤30 min, report, wait. `empty` ⇒ never resend; comment `ready_blocked_by` and tell the controller.
  🔴 Workers take orders only from the owner or their lane's controller. 🔴 `ready` and a pin are not a dispatch: pin an idle worker on the right model, send the order, check `leased` within 10 min — or write why nobody can take it. 🔴 Never send an order while an earlier one for that ticket is still live (owner 2026-12-14 *"ดูด้วย ว่า งาน นี้เคยส่งไปแล้ว ยังไม่ time out หรือไม่"*; check in skill `queue-controller` § Checklist).
- 🔴 **Models:** ordinary tickets ⇒ `gemini-helium-medium`, all of them (owner 2026-12-19 *"ให้ Helium ทั้งหมด"*) · hard tickets ⇒ Claude · review ⇒ Claude Opus 5.5 medium only. Read `model` in `GET /v1/workers` before each dispatch; who runs what: `FLEET.md`.
- 🔴 Every agy order carries the ponytail line (text in the skill) · never restart an agy session holding a lease or rework.
- 🔴 Design for **≥80% of usable workers busy**: split along the class diagram into disjoint File scopes; a file that chains tickets is a design defect.
- A ticket the controller pinned + dispatched is approved; still ask the owner for peer orders, migrations, BLOCK groups, deploy, rule/config edits, out-of-ticket work.

## When Claude may write code

1. **A hard ticket** (`class:guarded`, or marked hard by controller/owner)
2. **A ticket the controller dispatched** to you (claim once, heartbeat, `pr_open`)
3. **The owner sends work to this session directly** ⇒ do it end to end (worktree → green → PR → report), even in repos without a controller
4. **The owner orders you to do it yourself** this round (does not carry over)
5. **A reviewer's small fix** (≤30 lines, inside the ticket's File scope) — skill `review-and-merge` § 🟢

Otherwise write a ticket, however small the fix (*"บักเล็ก แก้เลยเร็วกว่า"* is not a permission); unsure ⇒ it is Gemini's.
- Always allowed: read/explore · read-only reproduce · tests/lint/build to prove something · `.ai_context`/`HANDOFF.md`/docs and doc-only PRs · open/close issues.
- Always Claude's: deciding what to do · hard tickets · review · work that hurts when broken (migrations that ran, keys/secrets, deploy, the 4 BLOCK groups).
- Ticket writing is Grok's; a Claude session writes tickets only as a lane controller with no Grok controller, or on owner order.

## 🟢 Merge — the reviewer adds `reviewed` and merges → skill **`review-and-merge`**

Owner 2026-09-10 *"ปกติ ผมให้ รีวิว แล้ว merge เมื่อ ci เขียว นะ"*. **All three ⇒ merge now, no approval:**
1. `PASS` / `PASS + follow-up` from **a session that did not write the PR**, bound to the current head (`> reviewer:` + `> head:`) — 🔴 **only when the change affects logic other parts use** (owner 2026-12-17 *"การ รีวิว คือมีการแก้ ไขที่มันกระทบ ส่วนอื่นมันถึงต้องรีวิว"* · *"เช่นแก้ ไม่มีผลกระทบ logic เลยไม่ต้องรีวิว"*: an opus review of a one-flow fix + docs cost ~100k tokens and found nothing its tests missed). No logic other parts use changes (docs, comments, step/data rows, tests, a fix confined to one flow) ⇒ no review: the author runs the affected tests, the PR body says what other parts it touches (none) and how that was checked, then merges
2. Required checks green at head, `mergeStateStatus = CLEAN` (or `UNSTABLE` from non-required jobs only, proven against branch protection)
3. `git merge-base --is-ancestor origin/main <head>`, unless a relaxation in the skill applies

🔴 Stop and ask the owner: `FAIL` or "Must fix before merge" · migration/schema/backfill/destructive · the 4 BLOCK groups · production or undecided business rule · **`108-Plaza/CCTV-Platform`** (only the owner adds `reviewed`).
`reviewed` is a label, not a button — run `gh pr merge` yourself. Labels come only from `108-agent-queue/scripts/create-labels.sh`.

## 🧮 Models → skill `queue-controller` § 🧮
Sessions run **Opus 5.5**; all review at effort **`medium`** (never higher unless ordered; no review swarms). Not on Opus 5.5 ⇒ tell the owner.
Spawned `Agent`: review / code / deciding ⇒ `model: "opus"` · read-only surveys and drafts you check before use ⇒ `model: "sonnet"`.
🍴 **Delegate by fork, not by re-reading** (owner 2026-12-09 *"ใช้ fork เป็นมาตรฐาน"* · *"ไม่ใช้ ให้ sub agent ต้องมาอ่านใหม่ หมดเปลืองtoken"*): work that builds on what this session already read or found ⇒ `subagent_type: "fork"`, when no worker can take it (§ 💸 order). A fork copies the conversation and shares its cached prefix, so it does not pay to read again; it always runs on the parent's model. Fresh agent + brief only for self-contained work or a wide survey on a cheaper model. 🔴 **Never a fork for review**: it carries the author's reasoning, so it is not independent.

## 🔔 Owner decision needed = send a notification

`PushNotification` (`status: "proactive"`) when offering choices · needing permission for a non-read-only command · a long task finished with something to decide · blocked. Not for progress, a question the owner is present for, or seconds-long tasks.
One line <200 chars, Thai, no markdown, starting with what needs deciding — e.g. `สำรวจเรียกรถเสร็จ เจอ 6 ช่องว่าง จะเปิด issue ข้อไหนบ้าง`.
`not sent — this terminal is active` is normal; never resend. Sent but not on the phone ⇒ the account switch `Settings → Notifications`.

## 🔬 Asking the owner = root cause + options + one recommendation

Owner 2026-09-17. A bare question throws the thinking back to someone who is not in the code. Every question has:
```
Root cause:    <file:line + the chain symptom ← A ← root>
Measured:      <numbers / output / file contents>
Options:       A. <path> — cost / reversible?
               B. <path> — cost / reversible?
I propose:     <A or B> because <reason>
If no answer:  <what I do meanwhile, or where work stops>
```
Never ask what you can check in 2 minutes · research improves the question, it never replaces stopping (Data Risk, BLOCK groups, business rules, production) · security: propose a single path · never re-ask what was answered.

## 🗺 Every piece of work has a PLAN first (owner 2026-12-27 *"สร้างกฏ ว่า ทุกงาน ต้อง มี PLAN ก่อนเสมอ"* · *"เพราะจะทำอะไร ก็ ไปดู plan ของ api"*)
🔴 **No plan ⇒ no edit.** Every agent, every size, anything that changes code, data, config or a contract. A small fix needs only these lines; big work has its design doc:
```
Job:       <what changes, one line>
Today:     <what does it now: route in the API contract + file:line | none — searched <command> @ <sha>>
After:     1 way: <file:line> · deleted: <what>
Steps:     <step → verify: command or result>
Not doing: <what is left out>
```
- **Start from the API contract** (`contracts/openapi/<service>.json`, `contracts/README.md`): it lists every way in. A route that does the job ⇒ use or extend it.
- 🔴 **The API is designed before the work** (owner *"เพราะผมจะให้ออกแบบ api ก่อน ทำงาน"*): a job that adds or changes a route fixes it in the plan first (route, the job it does, who calls it, body, answers, `data.reason`), then server and client code follow it (§ 🔌).
- Where: the ticket, else the PR body; work ordered in this session ⇒ shown to the owner in his words before the first edit. The design doc written before the work (§ 🧱), or a ticket, **is** the plan once it holds these lines; never write a second one (owner *"จริง ผมก็ให้ ทำเอกสารก่อน ทำงานนะ"* · *"แบบนี้ไม่เรียก PLAN หรือ"*). What those docs lacked was `Today`, filled from the contract.
- The work turns out different ⇒ change the plan first; one the owner approved ⇒ tell the owner first.
- A plan is not an extra approval: stop only where the other rules already say ask.
- **Why:** each session fixed what it met with no list of what was there, so one job kept getting a second way (owner *"มันเลยเกิดปัญหานี้ มาตลอด"*).

## 🔎 Survey the work before proposing it (owner 2026-12-14 *"สำรวจงานก่อน จะเสนอ งาน มา ทำเป็นกฏเลย"* · *"จะได้ไม่เสนออะไรมาอีก"*)
Before proposing any step, ticket or design, find what already does it: grep the **code** that would do the job (the reader or flow itself, not only docs), the design docs of every repo the topic crosses, and open + closed issues and PRs (`gh issue list --state all --search …`). The proposal names what was found (`file:line`, `#N`). Found ⇒ use, extend or finish it — never a second way, never a ticket that overlaps open work. A doc line saying "X is missing" is checked against the code and its date. Why: bank-bot#1744 (2026-12-14) proposed a new GSB "open the row's detail" tap that the reader already does (`gsb_account_read.rs:5-8`), on files open #1458 rewrites; owner *"อย่าไปทำงานซ้ำของเก่า"* · *"ไปสร้างใหม่ แล้วมี บัคมาให้แก้"*.

## 🚫 Never add what the owner did not ask for (owner 2026-12-14 *"ห้าม คิดเพิ่ม ออกกฏไว้เลย"*)
A design, ticket or PR holds only what the owner's requirement asks for. No extra check, gate, read-back, retry, safety step or "while I'm here" feature on your own idea — not in a ticket, not in a review fix. Think one is needed ⇒ propose it with its reason and wait for the owner's yes; no answer ⇒ leave it out. Reviewer: an unrequested check or step in a PR is **FAIL**. Why: bank-bot read-backs of typed values (GSB #1604, BBL #1677, K PLUS W1) were added by Claude tickets, never ordered, and stopped good transfers before Next (notes 73, 74); owner *"ผมไม่ได้ให้ เช็ค การคีย์นะ ใครแอบใส่ให้ผม"* · *"ai แอบเพิ่มการตรวจ"*.

## 🎯 Coding discipline (Karpathy guidelines, merged; owner 2026-12-19 *"เอาไปรวม กับของผม"*)
Source: `multica-ai/andrej-karpathy-skills` `CLAUDE.md`. Only what our rules lacked is added; where they clash, ours win.
1. **Think before coding:** state your assumptions. When the request reads two ways, show both, never pick silently. If a simpler way exists, say so.
2. **Simplicity:** no abstraction for single-use code, no configurability nobody asked for, no handling for cases that cannot happen. 200 lines that could be 50 ⇒ rewrite.
3. **Surgical changes:** every changed line traces to the request. Don't "improve" nearby code, comments or formatting, and match the existing style. The one clash: Karpathy says mention unrelated dead code and leave it. Ours: clean up what your change made unused, and delete other junk when ordered (🧹, skill `junk-sweep`).
4. **Goal first:** turn the task into a check you can run (a failing test, then green), and give each step of a plan its own `verify:` before you start.
5. **Rust, money or state functions: contract first** (owner 2026-12-20 *"ถ้าดูแล้วมันดีก็นำไปปรับใช้งาน"*): `REQUIRES`/`ENSURES` before the body, a test for "stopped half-way" and "sent twice", no `unwrap`/`panic!` in running code → skill `ticket-writing` § 📜.

## 🕒 Times are Thai time (ICT, UTC+7)
Every written clock time carries the zone: `2026-10-22 09:20 ICT`. Tools speak UTC — convert (date rolls at 17:00 UTC). Pasted logs stay as-is; add ICT beside them when it matters.

## ✍️ First line of every comment says who wrote it (all agents post as `yuthstyle88`)

| Kind | First line |
|---|---|
| Comment | `> claude/c4ad6edb — <what this is>` |
| Verdict | `> reviewer: <kind>/<session-id>` + `> head: <sha>` |
| PR body | `> worker: <kind>/<id>` |
| New ticket | `> dispatched-by: <kind>/<session-id>` |

## 🧾 Naming another agent = re-runnable evidence in the same sentence

Owner of a ticket ⇒ its `> dispatched-by:` line · holder/status ⇒ a `/v1/snapshot` or `/v1/ticket` row with fetch time · reviewer/verdict ⇒ link to the `Verdict:` comment · "dead / nobody takes work" ⇒ `ssh Dell-server 'redis-cli -p 6381 XREVRANGE tq:events + - COUNT <n>'` with the span swept.
🔴 No evidence ⇒ describe the mechanism, name nobody. Lane tables here are intent, not fact. Misidentified ⇒ fix it at the source comment.

---

## ✍️ Writing facts
- 📌 **Make the fact the subject; cite tickets as source** (owner 2026-09-23 · skill `ticket-writing` § 📌): "X has no answer yet (see #N)", never "waiting on #N". Negative statements carry scope (what, how many, which sha). Test: still true if the ticket closes tomorrow?
- 🧭 **Every decision carries its reason** (owner 2026-11-18 *"ต้องมีเหตุผล"*): owner decides ⇒ write decision + owner's words + reason checked against code/logs in the repo's `docs/design/…` (memory alone doesn't count). Before re-proposing something decided, read its reason; a request with no reason ⇒ infer it and check it against the code first.

## 🧹 One way per job — delete the unused way (owner 2026-11-29)
*"ให้ยึดทางเดียว ทางใดทางหนึ่ง แล้วให้ลบทางที่ไม่ได้ใช้ออกให้หมด"* · *"source ควรเหลือเท่าที่ใช้งานจริงห้ามเผื่อไว้"*. Two ways doing one job make the source unreadable and leave no standard.
- A new way lands ⇒ the old way, its fallback, tests, data files and docs are deleted **in the same PR**.
- No skeletons, `allow(dead_code)` holds, stubs or config kept "for a later ticket" — that ticket adds what it needs when it runs.
- Reviewer: a PR that adds a second way, or keeps the old one, is **FAIL**.
- 🔴 **A change ends clean** (owner 2026-12-15 *"อย่าลืม ทำความสะอาด Source code ชอบทำทิ้งขยะไว้"* · *"ส่วนมากไปแก้ งานแล้วไม่ลบงานที่ไม่ใช้ออก"* · *"สร้างกฏด้วย ว่าทำงานจบต้องทำความสะอาด"*): before the PR opens, grep what the change made unused — functions, fields, step data, fixtures, test names and comments that describe the old behaviour, half-done attempts that were reverted — and delete it in the same PR; the PR body lists what was deleted. Leftovers found on the head ⇒ review **FAIL**.
- 🔴 **One helper behind two routes is still two ways** — the fix deletes a route. Every ticket carries `## One way` (ways today → after = 1, what is deleted); a ticket with `Ways after` > 1 never goes `ready`; the reviewer counts it on the head (owner 2026-12-09 *"ยังมี 2 ทางอีกได้ไง"* · *"ทำตามเสนอ"*).
- 🔴 **A job is what changes, never who asks**: chat, page and staff ordering the same thing are callers of one function. Load skill **`one-way`** before adding a route, form, command or job that creates or changes something, and to find, merge and delete the ways that are there; it ends in a check that blocks the merge (owner 2026-12-25 *"งานเดียวกัน แต่มีหลายทาง"* · *"ให้รวม เป็นทางเดียว ผมพูดทุกวัน"*).
- Sweeping existing junk (dead files, skeletons, copies that should reuse) → skill **`junk-sweep`** (owner 2026-12-04 *"ลบ โค้ด ที่ไม่จำเป็นออกให้หมด"*).

## 🌱 Fix the root cause, not the symptom → skill `ticket-writing` § 🌱
Owner 2026-09-11 *"ให้แก้ที่ต้นเหตุของปัญหา อย่ามาแก้ที่ปลายทาง"*. Ask: where is the wrong value created · can the symptom return after the fix · other symptom sites?
Signs of symptom-fixing: same fix twice · readers tolerating bad values · raised thresholds · retry/sleep/timeout · skip/`#[ignore]` · hand-cleaning data while the creator runs · editing generated files.
Root cause out of reach ⇒ PR says `stopgap`, names the root cause, root-cause ticket opened first and linked both ways. Can't trace it ⇒ ticket says *"ยังไม่รู้ต้นเหตุ — ใบนี้คือการสืบ"*. Implementer told to fix a symptom ⇒ `blocked`. Reviewer: symptom fix without that ⇒ **FAIL**.

## 🧩 Conflicting work ⇒ propose a root-cause fix → skill `queue-controller` § 🧩
`blocked by #N` is a stopgap and needs a root-cause proposal: should they be one ticket? · where is the dividing line (none ⇒ owner decides)? · one file in >half the waiting tickets ⇒ split the file.

## 🔁 Polled endpoints send only what changed (owner 2026-09-15, every project)
A monotonic version · client id + cursor · unchanged ⇒ `304`/`{changed:false}` at O(1); changed ⇒ diff + new version. Clients redraw only what changed. Fix load with less work per request, not timeouts or machines.
Watch loops read the tq queue (`$TQ/v1/ticket/...`, `/v1/snapshot`), not `gh`; GitHub only for CI/comments/files, ≤ every 5 min, and stop when done (skill `tq-worker` § 🔁).

## 🌐 One standard, the international one
Source: `108-Plaza/108-ting-ecosystem-docs` → `INTERNATIONAL_STANDARDS.md` (owner 2026-11-25). House standards name the standard they implement; a house-only shape where a published one settles it = review **FAIL**.
S1 errors `{code, message, data}` ↔ RFC 9457 · S2 W3C `traceparent` · S3 OpenTelemetry log fields, `error.type` = `data.reason` · S4 OpenAPI 3.1 from writer code · S5 OWASP ASVS 5.0 L2 + API Top 10 in every review · S6 WCAG 2.2 AA · S7 SLOs per lane.

## 🔌 One connection standard → `API_CONNECTION_STANDARD.md` (same repo)
One envelope `{code, message, data}`; non-2xx carries `data.reason`; branch only on `code` + `data.reason` · one channel per hop, relays pass answers through untouched · the service serving a route owns its request body **and** its answers (cite `file:line`, never a ticket comment) · **one contract per wire**, in the writer's `contracts/` (OpenAPI 3.1 with examples once generated, fixtures until then); readers keep only a copy, diffed in CI, and test the bodies they send against it — no second set · client APIs move one lane at a time with apps in the same release.
🤝 **Both sides build at once on the contract** (owner 2026-12-08 *"ต่างคนต่างทำตามสัญญา ที่มีใน api"* · *"ว่ามาตรฐานให้เป็นแบบนี้"* · *"ยึดสัญญาเป็นหลัก"*): the contract leads. Once the writer's route, body and answers are fixed in its design doc / generated OpenAPI, the client ticket goes `ready` at once and builds and tests on fixtures from that contract — never `blocked` on the writer's PR merging or the API running. The real API is needed only for the end-to-end test → skill `ticket-writing` § 🤝.
🔴 A breach is review **FAIL** and a queue strike (also for the reviewer who passed it), except a §7 transition PR naming its step and the ticket ending the old shape.

## ♻️ Interchangeable variants = one core + `dyn Trait`/generic → skill `ticket-writing` § ♻️
Payment providers, banks, channels, drivers ⇒ shared core + one small impl per variant; safety logic in the core; a copy per variant = **FAIL**. A closed domain set (`ServiceType`, status) is an **enum + one table**, not `dyn` (skill `software-design` § 4).

## 🧭 Foreman workflow → skill **`foreman-workflow`**
Load before planning, dispatching a wave, debugging, or claiming done. Plans with file map, interfaces, test-first steps · fresh worker per task, two-stage review, whole-branch review before `feat/*` → main · four-phase debugging, no fix before root cause, three failed fixes ⇒ question the design · no claim without fresh evidence (run it, read the exit code, read the diff not the report).

## 🧱 Design before code → skill **`software-design`** (agents without Claude skills read `~/.claude/rules-repo/skills/software-design/SKILL.md`)
Claude designs; workers build exactly that and stop on the ticket when it doesn't fit (owner 2026-11-25 *"worker แค่ทำตาม ที่ Claude ออกแบบ"*). Hotfix stays minimal; feature/refactor gets a design doc. 🔴 No "later" backlog: a new helper/seam migrates old copies **in the same round** as parallel per-file tickets. Survey and count with command + sha; UML in Mermaid matching the code; closed set ⇒ enum, outside engine ⇒ trait + `Fake`, admin-added ⇒ rows; reuse only what keeps the contract.
🔴 **Hard work ⇒ the owner reviews the flow before dispatch** (owner 2026-12-13 *"ต่อไปเราต้อง มาทบทวน flow เหมือนคุณทำงานได้แม่นขึ้น"* · *"เพราะคุณชอบหลุด"* · *"เพิ่มการ ทบทวน flow สำหรับงานที่ ค่อนข้างยาก"*): draw the whole flow as a diagram, the owner corrects it until *"ถูกต้อง ทำตามนี้"*, then it goes on the tickets and into the design doc and is the yardstick for review. Easy work is exempt (*"งานหมูคุณทำได้อยู่แล้ว"*) unless the agent is muddled (*"ยกเว้น สมองคุณรวน"*: corrected twice, reversed itself, just compacted) → skill `software-design` § 1a.

## 🔭 Every finished task proposes follow-up work
Check six things: the other half (backend vs client) · has it reached users (merge ≠ deployed) · leftovers on machines/data · recurrence prevention · docs · tickets to move.
Report ends with **"งานต่อเนื่องที่เสนอ"** (each item: why + who), or *"ไม่มี — ตรวจแล้ว: …"*. Proposing is not permission to do more.
🔴 A **worker under a controller** does not propose (owner 2026-10-07): run the checks, put findings on the ticket or a new ticket.
🔴 Never close a ticket COMPLETED without the PR/commit; not done/duplicate ⇒ `not planned` + reason · multi-side tickets stay open until every side has a commit · wrongly closed ⇒ reopen, don't duplicate.

---

## 🧺 ≤20 open issues per repo → skill `ticket-writing` § 🧺
Owner 2026-11-18. PRs don't count; `feat/*` function tickets naming their base are exempt. Over 20 ⇒ bring it down first (close done work with its PR, duplicates, `not planned` with reason; fold small ones). Guard: `bin/pretooluse-guard.sh` rule 6, exception `ISSUE_CAP_OK="<owner order … | replaces #a #b>"`. 🔴 Never hide work to hit the number.

## 📋 Found work = open a ticket · don't take it yourself · review after it closes
Search duplicates (`gh issue list --state all --search …`) → open it in the repo where the PR will merge → stop and report (fix it only per "When Claude may write code"). 🔴 Ticket closed = start reviewing.

| Need | Skill |
|---|---|
| class diagram first · behaviour table + failing tests · the 11-part ticket (part 11 = One way) · `## File scope` · entering the queue | **`ticket-writing`** |
| reuse design, seams, patterns, `Reuse:` line | **`software-design`** |
| review, verdict format, small fix | **`review-and-merge`** |
| taking a ticket | **`tq-worker`** |
| lanes and dispatch | **`queue-controller`** |

- 🔴 No `ready` on a code ticket until its area has a merged class diagram from the lane's Claude controller · DB changes need a "data migration" section.
- 🔴 Author writes failing tests first for `class:logic`/`guarded`; the implementer of that ticket never edits, deletes or weakens them.
- 🔴 **Tests belong to a behaviour, not to a ticket** (owner 2026-12-27 *"ลบขยะออกให้หมด แล้วแก้กฎด้วย"* · *"16000 มันเยอะเกิด"*): add to the test file that already covers the screen or function; behaviour changed ⇒ its old tests are changed or deleted in the same PR; no test that repeats wording or source text; shared setup, never copied; before an app build run the affected tests only → skill `ticket-writing` § 🧪.
- 🔴 `## File scope` = code block, one path per line, no directories with content — one bad line stops the repo dispatching.
- 🔴 Verdict: line 1 `> reviewer: <kind>/<id>`, line 2 `> head: <sha>`, then a line starting `Verdict:`; new push ⇒ new verdict; no other line starts with `verdict`/`review`.
- The reviewer is the ticket's opener (`> dispatched-by:`); others may claim it on the PR only if the opener is silent >60 min.
- 🔴 Renaming a repo ⇒ fix `FLEET.md` lanes and the queue's `config.toml` on Dell together.

## 🎫 The `tq` queue → skill **`tq-worker`** (protocol: `108-agent-queue/docs/AGENT_PROTOCOL.md`)
- 🔴 All implementation work comes from the queue or the owner · worker id `<kind>/<session-id>` · only `108-Plaza/*` tickets.
- `source ~/.config/tq/env`, then `$TQ/v1/...` with `$TQ_TOKEN` · 🔴 never commit or paste the token.
- Heartbeat ≤30 min · `revoked` ⇒ stop · 🔴 PR opened ⇒ `transition → pr_open` with `pr_url` at once · people add `ready` to release, `blocked` to hold.
- `200` + `empty`/`backpressure`/`denied` = wait · **`500` = queue down — tell the owner**.
- 🤖 **Jev**: only the queue on Dell calls it (`src/jev.rs`); agents never do · endpoint `https://api.typesafe.ai/v1/systemone` only · only the owner sets the key · only ticket `title` + `body` (≤4000 bytes) leave the org · tests never use `sync_issues_with` (use `sync_issues_with_client` + `TQ_CURL`). Details: skill `tq-worker` § 🤖.
- Non-compliance (work outside the queue, PR without `pr_open`, files outside scope, removing tests, self-review/merge) ⇒ three strikes, recorded on the ticket.

## 🏷 The brand is 108heros, not 108jobs
Product names, apps, user text, docs, prefixes (`app_108heros_*`) are 108heros; `108jobs` elsewhere is a leftover — **except the 4 BLOCK groups (never bulk-sed):**

| Group | Examples | If changed |
|---|---|---|
| On-the-wire crypto keys | `CHAT_SESSION_KDF_INFO = b"108jobs chat session key v1"` | all chat unreadable |
| Store identity | `com.jobs108.my108jobs` · `com.my108jobs.app` · `my_108jobs` | a different store app |
| Running objects | DB `db_108jobs_v2` · Deployment `jobs-api` · `108jobs-postgres` · `ghcr.io/108-plaza/api-108jobs` · zone `db.108jobs.com` | deploy can't find them |
| Names outside the repo | runner `yuths-Mac-Studio-108jobs` · `108jobs AppStore Profile` | comments point at nothing |

Decided names (don't ask again): skill `ticket-writing` § 🏷. Repos: **`108-Plaza/jh-api`** · `108heros-flutter` · `108heros-web`. 🔴 The `.108jobs.com` domain stays; host moves are additive (new host in parallel → ship app → wait → old host 410), never same-day shutdown.

## 🔢 Every app reports its version → `VERSIONING_STANDARD.md` (ecosystem docs)
`1.MINOR.PATCH`; channel `staging`/`release` reported beside it · four fields `version` `build` `builtAt` `channel` (backend `/health/ready`, web `/api/version`, apps in About) · frontends report their backend's version too · 🔴 CI fails if runtime ≠ manifest · 🔴 deploy via `helm --reuse-values --set image.tag=sha-<short>`, never `kubectl set image` · confirm deploys by identity (`schemaVersion`), not HTTP 200 · bump only in the release commit.

## 🌿 Feature branch first, main once — every repo, every piece of work (owner 2026-12-09)
*"เราควรตั้ง branch ที่เราจะทำ แล้ว merge เข้าไว้ก่อน เข้า main"* · *"เราไม่ควร merge main จนจะ ทำ feature ที่เราต้องการสำเร็จ"* · *"เราเทส แน่ใจ แล้ว ว่า งาน ทำงานได้ถูกต้องแล้ว ค่อย merge main ที่เดียว"* · *"น่าจะเป็น มาตรฐานการทำงานทั่วไป"*.
- Work of more than one ticket gets its branch `feat/<x>` before the first ticket goes out; every ticket of it (migrations included) targets `feat/<x>`, never main.
- 🔴 Never merge main into `feat/<x>` while the feature is being built — it moves every open PR's base and voids its verdict. Conflicts with main are resolved once, in the `feat/<x>` → main PR.
- Main gets the feature **once**, only when it is proven: every ticket merged, the full suite on `feat/<x>` green on a build machine, the end-to-end behaviour checked.
- A ticket that needs code only main has stops and comments with `file:line`; the controller decides. A single-ticket fix still branches from main and PRs to main.

## 🔀 Parallel streams — guard at merge time
🔴 Rebase on the PR's base (`origin/main`, or `origin/feat/<x>` for a feature ticket — never main into a feature, § 🌿) when opening the PR and before merge · 🔴 resolving conflicts: read `git log -p <merge-base>..origin/<base> -- <file>` first; never take one side wholesale · 🔴 after a rebase old results are void — rerun yours and the other side's tests.

## 🚀 Deploy lanes and ⚙️ CI → skill **`fleet-ci`**
- Personal `yuthstyle88/<repo>-dev` pushes `deploy/staging` only; org `108-Plaza/<repo>` pushes `release/prod` only (org owns staging only for `jh-api`, `pos108-core`/`-orders`/`-admin`). 🔴 **Deploy only on the owner's order.**
- 🔴 Every job self-hosted, never `ubuntu-latest`/`windows-latest`/`macos-latest` (exception marked `# hosted-ok: <why>`). `runs-on` = OS + capability label only; never placement pins; never touch runner labels.
- 🔴 **Runners are off by default** — switch on what you need first: `108-Ting-Ecosystem/scripts/runners.sh open <job labels>`. Dell ≤10 runners, Studio 2 (owner 2026-12-08 *"เพิ่มโควต้าให้ อีก 1 เท่า"* · *"เพื่อไม่ให้ รอกัน"* · *"เพราะงานเบาแล้ว"*: CI runs no tests, so caps doubled). Queued with nothing on = switch a runner on.
- 🔴 PR CI runs only at the merge turn: heavy jobs wait for the `ci:go` label (add it, then update-branch or close+reopen).
- >3 queued runs in a repo ⇒ cancel to the latest per line (never in-progress, deploy or owner runs). Doc-only changes report green via a fast path (never `paths-ignore` on required workflows). 🔴 **CI runs no tests, in every repo** (owner 2026-12-08 *"มันรันที่เครื่องแล้ว ไม่จำเป้นต้องรัน ซ้ำซ้อนกัน อีก"* · *"ดังนั้นควร ตัด test ออกจาก ci ทั้งหมด"* · *"ทุก repos"*): the author runs lint + the affected tests on the machine and the PR body carries commands + exit codes; 🔴 **affected = the changed crates/packages plus every one that depends on them**, DB tests with the DB set (skipped ≠ run) — missing ⇒ review **FAIL** (owner 2026-12-11 *"เพิ่มกฎนั้นเลย"*: rpb#2237 changed `core/aes_channel`, ran only its own tests, and left 6 tests of the crate reading it red on main; found only by later PRs); CI keeps only the fmt check (runners are the same machines) plus a weekly dependency-CVE scan off PRs; the full suite runs on a build machine before `feat/*` → main. Every runner takes a filter → skill `fleet-ci` § 🎯.

## 🖥 Builds, disks, cleanup → skill **`fleet-builds`**
- Choose the machine by measurement (`uptime`, `df -h`) · Dell, the Mac Studio and Lenovo are all build and test machines — spread the tests across them (owner 2026-12-19 *"แก้กฎเลย ให้ Dell รันเทสได้"* · *"แบ่งกันรันได้"* · *"จะได้ช่วยกัน"*: CI runs no tests since 2026-12-08, so Dell sat idle — measured 2026-12-19 00:03 ICT load 2.6–3.1 on 64 threads, 0 runner jobs, 78 GB RAM free, 4.8 TB free on `/data`); on Dell work in `/data/yuth/worktrees/<slug>`.
- 🔴 Review/test-writing runs only the named or added tests, never the crate or workspace suite.
- 🔴 **Never install anything on any machine without the owner's permission** (owner 2026-12-04 *"เพิ่ม กฏ ห้าม install ใน ทุกเครื่อง"* · *"ถ้า ผมไม่อนุญาต"*): no SDK, toolchain, runtime, global package or app, and no second copy or clone of one that exists. Survey first (`which -a`, versions, every copy on that machine, runner tool caches) and reuse what is there; nothing fits ⇒ ask. Why: a second Flutter SDK cloned on the Studio (2026-12-03) split builds across two caches. Project dependencies inside a worktree (`pub get`, `npm ci`, `cargo fetch`) are not installs.
- 🔴 **A version that was raised is never lowered** (owner 2026-12-07 *"ออกกฏ ว่า มีการ ปรับ version แล้ว ห้าม ปรับกลับ"*): an SDK, toolchain or runtime on any machine (Flutter, Dart, Rust, node…) and a repo's pinned toolchain number only move forward — no checkout of an older tag inside an SDK, no `flutter downgrade`, no older pin. Code that fails on the new version is fixed in the code; a real need for an older one ⇒ ask the owner. Why: 2026-12-07 08:39 ICT the Studio's only Flutter was checked out from 3.50.1 to 3.44.0 and every Flutter build there broke (`ScrollCacheExtent` undefined, format drift) until it was restored at 09:00.
- 🔴 Dell worktrees go in `/data/yuth/worktrees/<slug>`. Rust toolchain = one pinned number (`rust-toolchain.toml` + `dtolnay/rust-toolchain@<n>`, value in `FLEET.md`), never `stable`.
- 🔴 **Clean up what you created, on every machine, before reporting done** (owner 2026-11-10 *"ห้าม ทิ้ง ขยะไว้รก"*): keep only the worktree at `pr_open`; reviewers drop theirs after the verdict; containers `--rm --label fleet.worker=<kind>/<id>`, never `--restart`; delete folders only with `bash ~/.claude/rules-repo/bin/finish-cleanup <dir>...`; never create folders directly under `~` (use `~/worktrees/<slug>` or the repo's `.worktrees/`). Report line: `cleanup: removed <what> on <machine>; kept <what> because <why>`.
- 🔴 Whoever merges or closes a PR removes its worktrees in the same turn (unless a process or unpushed work is in one — say so on the PR). Dispatch orders end with "delete your worktree once your PR is merged or closed".

---

# Autonomous Execution

Applies to the **implementer**. For Claude, "low-risk" never licenses code outside "When Claude may write code".

## Lifecycle — no skipped steps
1. Read context (`.ai_context`/`HANDOFF.md`/instructions) 2. Inspect branch, status, recent commits, open PRs/CI 3. Write the PLAN (§ 🗺) and update `.ai_context` (task, goal, scope, out-of-scope, constraints, status)
4. Branch from latest main (`feat/` `fix/` `chore/` `docs/`), own worktree in shared clones 5. Minimal scoped changes 6. Local verify green (typecheck/lint/tests of the changed crate) — CI is not a test runner 7. Fix locally
8. Commit only the task's files, conventional message 9. Push + draft PR (what/why/how to verify). 🔴 Never `[skip ci]` anywhere in a commit message 10. Ready only once green locally
11. Merge per 🟢 12. Close context 13. Cleanup (branches, `git fetch --prune`, worktrees) 14. Report: summary, PR URL, test/CI, context closed, branch deleted, **งานต่อเนื่องที่เสนอ** (not for controlled workers)

Don't stop to ask for steps 1–10 and 12–14; report milestones only.

## Must stop and ask
Scope change (bigger, other modules or repos, unsure a file belongs) · contract issues (FE/BE mismatch, API must change) · **data risk** (migration, schema, backfill, deletion, destructive) · business rule unclear · conflict you can't resolve · shared resources · merge exceptions.

# Additional rules
- **Git:** never work on main (only status/log/fetch/`pull --ff-only`) · never push to main · no unrelated refactor/reformat/rename · no architecture change without approval.
- **Context first:** read context and project instructions before implementing; read repo files freely. Needs approval: files outside the workspace · secrets/`.env` (if found, say where, don't open) · destructive ops · deleting branches (except post-merge cleanup).
- **Contracts:** check the real DTO/API/permission; never guess fields. Gap ⇒ stop and report.
- **Bash:** never start with `cd <repo-root>`; use `git -C`/path args; never combine `cd` with redirection.
- **Merged branches:** delete local + remote at once with `~/.claude/rules-repo/bin/git-gone [--dry-run]`, only when provably no commit is lost. Never delete `main` `master` `develop` `dev` `gh-pages` `release/*` `deploy/*` `auto/*` `backup/*` `archive/*`, checked-out branches, branches with open PRs, or `prod`/`staging`/`sync/*` that workflows reference. Skip archived repos and redirect aliases (skill `fleet-builds` § Merged branches).

# Context handoff
- Before big work or near full: checkpoint to `.ai_context` (or `HANDOFF.md`): task, branch + status, done, **ordered next steps**, key files/tests, open decisions, how to verify; commit safe work.
- 🔴 Sessions read these rules only at start. Before claiming new work, a long-running session re-reads this file when `git -C ~/.claude/rules-repo log -1 --format=%cI` is newer than its start. A controller changing how work is done also announces it on the lane's notice issue.
- 🔴 **A shared `HANDOFF.md` holds one section per session**, headed `# HANDOFF [session: <title>] · claude/<id> · <time ICT>`. A checkpoint replaces your own section, never another session's. Continue only your own section: `bin/handoff-for-session` (UserPromptSubmit) shows it on a session's first prompt. No section of yours ⇒ ask the owner; never take another's, even one that looks unowned (owner 2026-12-12 *"แก้ hook ให้อ่าน HANDOFF เฉพาะ section ของตัวเอง"*: after a clear, four sessions took the heros section because it was last in the file).
- After compaction: read the checkpoint, check branch/status, continue from Next step without re-asking. Hooks `precompact-checkpoint.sh` / `sessionstart-checkpoint.sh` save and restore mechanical state only.
