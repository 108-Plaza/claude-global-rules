---
name: one-way
description: Eliminate jobs that are done through more than one channel or way (กำจัดการทำงานเดียวแต่มีหลายช่องทาง): find them all, merge each to one way, delete the others, and add a check that turns red when a second way comes back. Counts by effect (who writes the row, moves the money, calls the outside system), not by similar-looking code, so it finds what duplicate-code tools miss. Works in any project and language. Use before adding a route, form, page, bot command or job that creates or changes something, when the owner says งานเดียวทำหลายทาง, ทางเดียว, ห้ามสร้างซ้ำ, ซ้ำซ้อน, หลายช่องทาง, one way, second way, or asks whether something is done in several places, and after a new channel (web, chat, mobile, partner) was added to an existing system.
---

# One way per job: eliminate the other channels

Owner 2026-12-25: *"ผมพูดถึงการสร้าง งานเดียวกัน แต่มีหลายทาง"* · *"ผม กำชับ ว่าห้ามสร้างแต่ยังคง สร้าง จะแก้อย่างไร"* · *"ให้รวม เป็นทางเดียว ผมพูดทุกวัน"* · *"สร้าง skill นี้ด้วย เพื่อนำไปใช้ กับโปรเจ็ค อื่น"* · *"skill กำจัด การทำงานเดียว แต่มีหลาย ช่องทาง"*.

The result is fewer ways, not a list of them: survey (§ 3) → decide (§ 4) → merge and delete (§ 4) → check (§ 5) → report (§ 6). A survey alone is half the job.

**Why:** two ways of one job check different things. A fix lands in one and the bug stays in the other. A written rule did not stop it: the agent that knew the rule still added a second way, because it counted a new *caller* as a new *job*. So this skill counts by effect and ends with a check a machine runs.

Copied text, dead files and skeletons are skill `junk-sweep`. This skill is for ways that do not look alike.

## 1. A job is what changes, never who asks

| Same job, one way | Different jobs |
|---|---|
| A withdrawal ordered from chat, from the web page, from the staff form | A withdrawal and a deposit |
| A password set by the customer and by staff | Setting a password and locking an account |
| A row found by a file upload and by an API pull | Recording a payment and refunding it |

- Different **forms** and screens are fine. They are callers. What must be one is the function that writes, and the route when the callers can share it.
- One helper behind two routes that do the same is still two ways: delete a route.
- A caller's own rule (only staff may go below the minimum) is a value given to the one function: an enum of callers with one `match`. It is not a second function.

## 2. Before adding anything

Answer these on the ticket or to the owner, before the first line of code:

```
Job:          <what changes, in one line, without naming who asks>
Ways today:   <N>: <file:line of each>   (the command that counted them)
Ways after:   1: <file:line>
```
`Ways after` above 1 ⇒ stop and ask the owner. A new caller of an existing job adds **no** new writer.

## 3. Survey: count by effect

Work on a fresh `origin/<default branch>` and write down the sha. Read earlier surveys first and re-check their open rows.

1. **List the effects**, not the features:

   | Effect | What to grep |
   |---|---|
   | A record is made | the insert into each main table, and the callers of the insert function |
   | A status changes | every write of the status column, every caller of the status function |
   | Money or stock moves | every writer of the balance and of the ledger rows |
   | An outside system is told to act | every call of the client: bank, payment, messaging, robot |
   | Someone is told | every push, mail and chat sender |
   | An approval is filed or decided | every writer of the approval table |
   | A secret or a login changes | every setter of the password, every lock and log-out |

2. **For each effect, list the callers up to the entry point** (route, job, page, bot command). `scripts/one-way-check.sh --count '<regex>'` prints the places with tests left out.
3. **Name the job of each place**, by § 1. Two places with one job are two ways.
4. **Write what differs** between the ways: checks, limits, lock, transaction, notice, log. A difference is either a caller's rule or a bug that exists in one way only.
5. **Measure real use** before calling a way unused. Use all three: callers in every client repo, the server's request log (say since when), and rows made in the database in the last weeks. "Not found" holds only for what was searched.

## 4. Decide each row

| Finding | Do |
|---|---|
| No caller, no use | delete it, with its tests, contract and docs |
| Both in use, same job | merge into the way with the most checks; the others become callers |
| The other way has a rule the kept one lacks | the kept one gains it first |
| Switched off on purpose | leave it, and write who decided |
| Looks alike, another job | leave it, and write why, so nobody reports it again |

- Never delete a working way before the new one has run live. Until then the old entry point calls the new function; there are never two bodies.
- The ticket stays open until the old way is gone. "Later" without that open ticket is not allowed.
- Reviewer: a second body, or an old way kept after the new one has run live, is **FAIL**.
- Merging never changes what the user sees unless the owner said so. List the kept behaviour, one row per caller, and give each row a test.
- Deleting something other people may call, or changing a rule, needs the owner's yes.

## 5. The check that keeps it so

A rule in a document is read once. Add a check that fails:

```bash
scripts/one-way-check.sh one-way.txt     # copy the script into the project
```
`one-way.txt` has one line per job: `job | regex of the write | path=count path=count`.
```
# One job, one way. A new place here needs the owner's yes first.
make a withdrawal   | insert_withdrawal\(   | src/withdraw/make.rs=1
move a balance      | SET balance           | src/wallet/move.rs=1
```
- It fails when the write shows up in a new file, more times than listed, or no longer where listed.
- Run it where a merge is blocked: the required CI check. It is a text search and takes about a second. A test that only runs on the author's machine is not enough.
- See it go red once: add a second write, run it, take it out again. The script reads tracked files, so `git add` a new file first; untracked, it looks green.
- A job that still has two ways is listed with both places and the words `TWO WAYS` in its job name, so it is not forgotten. No comment behind a line: it breaks the counts.
- A way that was deleted and must not come back is listed with `none` in place of the counts.
- After a change to the script run `scripts/one-way-check.test.sh`.
- A type is stronger than a search where the language allows it: make the insert private to the one module, or let it take a value only the one checker can create.

## 6. Report to the owner

One table by job, in the owner's words, most risk first: job, how many ways today, what differs in effect, what to do. Then what is already one way, in one line. Then one question. No function names in the table.

## 7. Mistakes already made

- Counted "ordered from chat" and "ordered from the page" as two jobs ⇒ four extra note makers in three days.
- Filled the "One way" part of a ticket by hand, counting only the new ways ⇒ it said 1 while four existed.
- Searched for similar text ⇒ missed ways that share no line.
- Shared a helper and kept both routes ⇒ the two routes drifted again.
- Wrote the check as a test nobody was forced to run.
