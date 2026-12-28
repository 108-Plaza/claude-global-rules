---
name: lane-controllers
description: |
  Playbook for running a lane as a controller of controllers: a top controller opens one sub-controller session per
  feature branch, each sub-controller fans the work out as one-function tickets to workers, and the merger lands one
  PR per feature on main. Use it when you are a lane or sub-controller, when the owner says "open a controller for X",
  "dispatch by function", "how many controllers / workers", or when planning, staffing, reviewing or closing a feature branch.
---

# Lane controllers: one controller per branch, one function per worker

Owner's orders, 2026-10-18, xchange (BE controller session claude/c81c8986):
- *"การจ่ายงานเป็น ฟั่งชั่น"* (dispatch by function; design `108-agent-queue/docs/design/function-dispatch.md`);
- *"คุณต้อง มี agent controller มารับงาน"* · *"คุณคือคนคุม agent controller อีกที่"* (you supervise agent controllers);
- *"คุณต้องแยก คนคุมงาน แต่ละสาขา เพื่อคุม การจ่ายฟั่งชั่น"* (one controller per branch);
- *"มันจะทำงาน จนจบ"* · *"แล้วปิดมันไป"* (each runs to the end, then is closed);
- *"ต่อไป คุณต้องเสนองาน แบบ นี้ มี controller กี่ คน ใข้ worker กี่คน"* (every proposal states controllers × workers);
- *"เพื่อให้ งาน สำเร็จ อย่างมีประสิทธิภาพ"* · *"ทำคุ่มือ การทำงานไว้ ด้วย"* · *"เพื่อให้ คนอื่น ทำตาม"* (write this down so others follow it).

## 1. Roles

| Role | Who | Does | Does not |
|---|---|---|---|
| Owner | — | business rules, migration approvals, deploy | — |
| Lane controller | one Claude session per lane | picks the next feature; opens a sub-controller session per feature branch; gives it orders; rules on cross-branch conflicts; brings owner decisions in one batch; checks main after each merge; closes finished sub-controllers | dispatch, review or merge inside a sub-controller's branch |
| Sub-controller ("AG controller &lt;X&gt;") | one session per feature branch | the design, checking the skeleton, function tickets, dispatch, review, merge into `feat/<x>`, early full suite, the `feat/<x>` → main PR | merge into main; touch another branch's files without agreeing the order |
| Merger | one session per repo | merges into main (single PRs and `feat/*` PRs), one CI run each, merge commit | review its own work |
| Worker | **Gemini** session (owner 2026-10-18: *"งาน ระดับ ฟั่งชั่นต้องให้ Gemini รับงานไปนะ"*) | one function, its own test only, PR into `feat/<x>`. Setup-fix tickets from the early full suite count as function tickets too | take an unpinned ticket; edit provided tests |

The lane controller hands work over with a handoff on the lane's notice issue (first line `> claude/<id> — handoff (<X>)`), then stops acting on it.

🔴 **Function tickets go to Gemini.** The controller's own fork takes one only when no worker can take it now. The controller designs and checks; a **Claude worker** writes the skeleton and the up-front tests; Claude reviews. That keeps the controller's quota for judgement and puts the volume work on Gemini.

A lane that Grok controls, or a ticket Grok opened: Claude writes the contract and reviews.

## 2. A sub-controller's life

1. **Created by the lane controller** (`start_session`, fresh): its brief names the tickets, the rulings in force, its done line,
   the owner-approval points, and the other sub-controllers whose workers and files it must not take.
2. **Announces itself** on the notice issue and re-measures every row of its brief (a brief is a snapshot).
3. **Skeleton commit on `feat/<x>`** from `origin/main`, written by a Claude worker from the controller's design and checked by the controller: every new type and signature, `todo!()` bodies, every `mod` / registry line,
   the up-front tests. It must compile; the provided tests must fail at the `todo!()`; today's tests must still pass.
4. **Function tickets, all released at once**: one function per ticket, or one file when the queue's whole-file lock forces it.
   Base and PR target `feat/<x>`. Done line = that function's provided test green.
5. **Review a function whose logic other parts use** (skill `review-and-merge` § 2, **Which PRs**), with only its tests; a must-fix of ≤30 lines is fixed by the reviewer (rules `f629c7a`).
   Merge into `feat/<x>` with a merge commit; close the ticket by hand (aq#960: no `pr_head` for non-main bases).
6. **Full suite on `feat/<x>` early** (Mac Studio), as soon as the core lands — not at the end. Every setup red becomes a ticket in the next wave.
7. **`feat/<x>` → main**: one PR, one CI run, runners switched on first, merged by the merger. The lane controller watches main's CI.
8. **Final report** on the notice issue; the lane controller archives the session.

## 2a. Contract first, waves by call graph (owner 2026-12-09)

Owner, RPB deposit-gate lane: *"worker มีเยอะแยะ จ่ายงานระดับ function ให้ทำโดยมี สัญญาที่ชัดเจน"* · *"คุณต้อง ออกแบบ กำหนด กรอบ ให้ คนเขียน ให้แคบ มากที่สุด"* ·
*"ไปจ่ายเป็น งานใหญ่ มันมีโอกาสเขียน ออกนอกกรอบ สูงมาก เพราะ worker ไปคิดเอง"* · *"worker test งานตัวเองระดับ ฟังก์ชัน · คุณเทส ภาพรวม"* ·
*"คุณจ่ายงานได้ไม่จำกัด · ไม่ต้องรอ ใบไหน เสร็จ"* · *"ยกเว้นมีการ เรียก ข้าม ฟังก์ชัน … ที่ยังไม่ได้สร้าง"* · *"คุณก็จ่ายงานที่มี คนเรียกใช้งานก่อนกลุ่มแรก · มันก็จะไม่ติด"* ·
*"ทำเป็นมาตรฐานการทำงาน"* · *"งานใหญ่ ขนาดไหน ก็เสร็จใน ไม่กี่ชม ถ้าทำแบบนี้"*.

**Why:** a worker given a whole feature designs it itself and writes outside the frame; the controller, who designed the whole, sees every
duplicate and every seam. A function whose callees are not written yet cannot be tested by its worker, so it waits; anything else waiting is waste.

**The controller designs the contract; a Claude worker writes it as the skeleton:**
- the controller first: the class diagram, the design doc, and the list of types, signatures and tests;
- then the Claude worker, on one ticket, adding nothing the design does not name:
- every new type, every signature with a `todo!("<ticket>")` body, the `mod`/registry lines, the non-logic rewiring and the mechanical deletions;
- the failing tests that are the spec, one or more per function, each naming its ticket; a helper two tickets would need goes in the skeleton;
- compile it, run the new tests (they fail at the `todo!`) and today's tests (still green).
- The controller checks it against the design and merges it into `feat/<x>`. A later finding in it is fixed by the Claude worker in a follow-up commit; it does not hold the function tickets.

**A function ticket is one body in one file:**
- File scope = that one source file; the test files are not the worker's.
- Line one of *What to build*: "edit only the body of `<fn>` in `<file>` — replace the `todo!()`; any other function, type, file, `mod` line,
  dependency or signature change = stop and comment on the ticket".
- A `Reuse:` list of the exact existing functions to call (`path:line`), so nobody writes a second copy.
- Done line = its own tests green, run by the worker at once, commands and exit codes in the PR body. The whole affected set runs on `feat/<x>` before it goes to main.

**The feature branch is set up first and every ticket of the feature merges into it** (owner 2026-12-09 *"เราควรตั้ง branch ที่เราจะทำ แล้ว merge เข้าไว้ก่อน เข้า main"* ·
*"เราไม่ควร merge main จนจะ ทำ feature ที่เราต้องการสำเร็จ"*):
- Create `feat/<x>` before the first ticket goes out; every ticket of the feature, migrations included, has base and PR target `feat/<x>`, never main.
- Never merge main into `feat/<x>` while the feature is being built; main moving is not a reason. Conflicts with main are resolved once, in the `feat/<x>` → main PR.
- **Main gets the feature once, only after it is proven** (owner *"เราเทส แน่ใจ แล้ว ว่า งาน ทำงานได้ถูกต้องแล้ว ค่อย merge main ที่เดียว"*): every function merged, the controller's full suite on `feat/<x>` green, and the feature's end-to-end behaviour checked. Then one `feat/<x>` → main PR.
- A ticket that turns out to need code only main has stops and comments with the exact `file:line`; the controller decides.
  **Why:** merging main mid-feature changes every open function PR's base, voids its verdict and adds conflicts nobody asked for.

**Waves by call graph:**
1. From the skeleton, list for each function ticket the other *unwritten* skeleton functions its body calls.
2. **Wave 1 = every ticket whose list is empty** (the functions others call: rules, queries, mappers). Release and dispatch all of them at once, no cap.
3. A ticket whose list is not empty carries `Blocked by #<callee tickets>` and is dispatched **the moment its last callee merges into `feat/<x>`** —
   not at the end of a wave, not after its siblings.
4. Nothing else blocks: not a sibling, not a review backlog, not another ticket's CI. Merge each function as it passes; the controller
   runs the whole `feat/<x>` suite after each merge round and turns every red into a ticket in the next wave.
5. A cycle in the list is a design defect: break it in the skeleton (split a function or move the shared step into a helper in the skeleton).

## 3. Dispatching a function ticket (until `POST /v1/dispatch` exists)

1. Pick a worker: idle pane (no spinner line just above the input box, and the box is a bare `>`; the footer `esc to cancel` shows whenever any background task runs, so it is not a busy signal, measured 2026-10-21), right model (`gemini-helium-medium`), not held by another sub-controller (`GET /v1/snapshot`).
2. One `gh issue edit`: `ready` + `class:` + `assign:<kind>/<id>`.
3. Send the order. Prefer `POST /v1/dispatch`: the queue pins, leases and generates the order, and the worker **must not claim** (skill `tq-worker` § 📨, owner 2026-10-21).
   Only for an order sent as a message: ponytail line · software-design line (skill `queue-controller`) · **wait ~90 s for the pin to sync, then claim once** with `"assigned_only":true` · heartbeat loop ·
   new folder · branch from `origin/feat/<x>` · only the ticket's file · only the item-1 command · PR `--base feat/<x>` · `pr_open` ·
   then wait for the next order. **No standing claim, and never `/v1/next` again** (owner 2026-10-30). A standing claim takes the next pinned ticket before its dispatch, even while the pane is busy: gemini/jam-3 and jam-4 did this to xchange#5688 and #5689 on 2026-10-30.
4. Within 10 minutes check `GET /v1/ticket/...` shows `leased`. Not leased ⇒ read the pane; a claim sent before the pin synced
   returns `not_pinned` and the worker stops — tell it to claim once more.

## 4. Proposing and reporting work

Every plan to the owner is a table:

| Lane | Controller | Workers (count, machine, model) | Done when |
|---|---|---|---|

plus the totals against the workers really free now (count the panes), and the owner decisions in one batch.
Report each round: busy ÷ usable workers, what merged, what is stuck and why, what the owner must decide.

## 5. Traps seen on 2026-10-18

- A ticket cut "file-sized" grew to 20+ files once a worker measured it (BK-11, OR-7): when a worker's stop report lists many
  out-of-scope files, that is a feature, not a ticket — give it a sub-controller.
- Two sub-controllers can need the same file (OR-7 `domain/account/` vs RBAC): the later one waits, agreed on the notice issue; the lane controller rules if they can't agree.
- A provided test written before an owner decision may pin the old decision (the C1b test listed import rows after "no import"): the
  controller restates the test on `feat/<x>`, the reviewer fixes the code, both cite the owner's words.
- A red batch: fix and re-run only the failed tests; never push to re-run the whole suite (owner: *"ไม่ใช่ รันใหม่หมด"*).
- Migrations: write and merge only with the owner's approval; deploy is a separate order. Renumber with `scripts/migration-slot.sh next` right before `pr_open`.
