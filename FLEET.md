# FLEET — what is where today

Infra state for the agent fleet: machines, sessions, accounts, lanes, runners, toolchain and disk layout.
`STATE.md` answers a different question (is any app in production? no). This file answers "what is where today".
It syncs to every machine through `108-Plaza/claude-global-rules`, the same way as `CLAUDE.md` and `STATE.md`.

**Everything here is a measurement, not a rule.** Each table carries a `measured:` line (date and source)
and the command that re-measures it. Older than you can trust ⇒ re-measure before you act on it, and update the table.

> **Migration status (steps 1 and 4 of the plan in `108-Ting-Ecosystem/docs/proposals/global-claude-md-slimming.md`):**
> these tables are a pure move from `CLAUDE.md` at `ee7b381`, translated to English. `CLAUDE.md` still carries
> pointers to these tables since step 4 (2026-10-19), so **this file is the only copy: edit it here.** (The repo-name
> aliases still appear in one line of `CLAUDE.md` § Merged Branch Auto-Cleanup; change both if they move.)

Owner quotes are translated into English. The commit ref after each one is where the original first appears in
`CLAUDE.md` (`git log -p <sha> -- CLAUDE.md`).

---

## Machines that carry the rules

measured: as recorded in `CLAUDE.md` § ✏️ How to edit this file (last changed in `ee7b381`, 2026-10-17); Lenovo off since 2026-10-09.
Re-measure: on each machine, `git -C ~/.claude/rules-repo log -1 --format=%h` and `tail -3 ~/.claude/rules-sync.log`; compare with `git ls-remote https://github.com/108-Plaza/claude-global-rules HEAD`.

| Machine | ssh | Pulls updates itself |
|---|---|---|
| MacBook · Mac Studio · Mac mini | `macstudio` · `macmini` (user `yuth`) | LaunchAgent `com.108ting.claude-rules-autopull` |
| Dell (`ibrowe.com`) | `Dell-server` | cron `*/15` |
| Warut's MacBook (`waruts-MacBook-Pro`, user `warutjantabut`, installed 2026-10-22 for `finish-cleanup`) | `warut` (direct from Mac Studio) | LaunchAgent `com.108ting.claude-rules-autopull` |
| **Lenovo — WSL2 on `DESKTOP-ENCHS4F`** (user `worker`) | `pos108-lenovo`, **reachable only from Mac Studio** | cron `*/15` (read-only deploy key id `164563018`) |

- 🔴 **Every machine fetches the rules over HTTPS, with no key:** `remote.origin.url = https://github.com/108-Plaza/claude-global-rules.git` (the repo is public). Only the push URL (`remote.origin.pushurl`) keeps an SSH key, for the machine where the rules are edited. Why: on 2026-10-23 the repo listed 0 deploy keys and the MacBook's GitHub SSH key was refused, so Dell and the Mac mini stopped syncing at `e703f3d` (10-21) and the MacBook at `bd03839`, each logging `fetch ไม่ผ่าน`. The owner chose HTTPS fetch (option A) the same day; it was set on the MacBook, Dell and the Mac mini. A new machine sets the same two URLs.
- **Lenovo uses its own deploy key** (`~/.ssh/id_ed25519_rules`; the repo's `core.sshCommand` points to that key), so the remote is `git@github.com:`, not https.
- Lenovo's ssh lands in **cmd.exe**, not WSL: call through `bash -s` or `bash -c "…"` (single quotes don't work; cmd doesn't strip them). There is **no sftp**, so `scp` cannot get in; send over stdin only.
- `legion-utd-1` (`legion-utd-1.tail7c0676.ts.net`, 100.98.93.83, ssh alias `legion`, user `kplay`) is a different machine: **Windows 11 (10.0.26300)**, no rules installed. ssh works from the MacBook (checked 2026-11-29) and lands in cmd.exe; run scripts with `ssh legion '"C:\Program Files\Git\bin\bash.exe" -s' <<'EOF'`. It has **no GitHub access** (both gh tokens invalid), so send code as a git bundle over ssh stdin. It has Flutter 3.47.1 at `D:\flutter`, Visual Studio 18 and nasm at `C:\Users\kplay\tools\nasm`. The owner named it for the Note 2 Windows release build (2026-11-29 *"legion-utd-1.tail7c0676.ts.net ใช้เครื่องนี้"*); recipe on `note-front-end-main#558` (comment 7247838740). In Git Bash use `/c/Windows/System32/tar.exe` for zips (Git's tar reads `C:` as a host).

## Implementer sessions per machine

measured: as recorded in `CLAUDE.md` § 🎛 (last changed 2026-10-17). The table there is marked *what is intended, not what is running*.
Re-measure: `tmux ls` (or `screen -ls` on Warut's MacBook) on each machine, and the pane's last line for the model: `tmux capture-pane -p -t <s> | tail -1`. Or read `model` per worker from `GET /v1/workers`.

**Workers by model — switched to Gemini Helium 2026-12-19 18:05 ICT (owner 2026-12-19 *"ปรับ model agy ใช้ งานgemini ตัวใหม่"*):** every `~/.config/tq/agy-models` line on Studio, Dell, Mac mini and Warut says `gemini-helium-medium` (old files kept as `agy-models.bak-20261219`). Switched with `/model` and read back from the pane: Studio `agy-1,2,3,4,5,8,9,10,11,13,14` · Dell `gemini-1..6` (5 and 6 were on Claude Opus 5.5; the queue refuses `gemini/*` as reviewers, *"only claude/grok/grokbot workers review"*) · Warut `agy-1..5`. Warut's account fails `agy usage` with *"not eligible for Antigravity. Verify your account"* (18:13 ICT), so test one order there before relying on it. Not switched: Mac mini has no agy session up · jam did not answer ssh, so its file still says Hydrogen. Queue auto-dispatch matches the model by `TQ_DISPATCH_MODEL_MECHANICAL` / `TQ_DISPATCH_MODEL_LOGIC` (default `hydrogen`; set to `helium` since 18:11 ICT by the drop-in `tq.service.d/dispatch-model.conf` on Dell). agy 1.6 shows no number in the name ("Gemini Helium"), which the presence reporter reads since `108-agent-queue` PR 1229 (`d1b98eb`); Warut runs a hand copy of that script, patched the same way. A later model switch changes the drop-in in the same round, after `/v1/workers` shows the new name. Re-measure from `/v1/workers` before relying on this line.

| Machine | Reach · sessions · worker id | Must know |
|---|---|---|
| **Dell** | `ssh Dell-server` · tmux `gemini-1..6` · `gemini/pool-N` · cwd `/data/yuth/worktrees` | The big Linux machine: k3s, CI and the DBs live here too. |
| **Mac Studio** | `ssh macstudio 'zsh -lc "…"'` · tmux `agy-1..10` · `gemini/studio-N` · cwd `~/worktrees` | ⚠️ `~/worktrees` holds other sessions' worktrees ⇒ the message must order the worker to create its own folder and touch no existing one. `agy-14..16` are gone (2026-10-16 reboot) ⇒ tickets still pinned to them must be re-pinned by the lane controller. Not the autopilot `auto-studio01..04` (plists renamed `*.off-20261010-owner`). |
| **Mac Studio (Claude)** | tmux `claude-1..5` — 🔴 **since 2026-10-22 on the tmux server `-L xc`** (`tmux -L xc send-keys -t claude-N …`): the long-lived default tmux server kept a stale login after the owner re-logged ibrowe108, so every Opus call there answered "weekly limit" while a fresh server worked (measured 01:35 Studio time). After any account re-login, restart Claude sessions on a **fresh** tmux server; never kill the default one (agy-* live there) · `claude --dangerously-skip-permissions --model claude-opus-5-5` · cwd `~/108-Ting-Ecosystem` | Same `tmux send-keys` / `capture-pane` as agy. |
| **Mac Studio (MAI Code 2)** | tmux `copilot-1..10` on the default server · `copilot/studio-N` · `copilot --model mai-code-2 --reasoning-effort medium --allow-all` · cwd `~/worktrees/copilot-N` | 🔴 No `copilot-*` pane was up on 2026-12-19 18:13 ICT, after the Studio rebooted at 17:18; nothing restarts them. Before that, up since 2026-11-21 (`1..6` 11:43, `7..10` 15:47 ICT). Takes **half of the ordinary tickets** in every lane (owner 2026-11-23 *"การ จ่าย งาน ปรับเปลี่ยน เป็น ใช้ MAI code 2 50%"*). Copilot CLI 1.0.114, logged in as yuthstyle88. Not kept alive by the agy keeper. All ten are in the Studio `presence.map` (`6..10` since ~14:0x ICT 2026-11-23, `1..5` since 16:49 ICT 2026-11-25, owner *"เพิ่มเลย"*), so they take `/v1/dispatch` like agy and tq-deliver types `/clear` before every order (`copilot/studio-1..10` `mai-code-2` in `/v1/workers`, measured 09:52Z 11-25). Dispatch through `/v1/dispatch`, not order files: on 11-24/25 `copilot-1..5` ran ~30 h sessions with no `/clear` (context up to 781k tokens) and used about half of all MAI credits. Quota: Copilot Max 20,000 AIC/month, no overage, resets on the 1st (`gh api copilot_internal/user`). Traps and split: skill `queue-controller` § 🧮 MAI. |
| **Warut's MacBook** | `ssh warut-mbp "screen -S agy-N -p 0 -X stuff \$'<message>\r'"` · `screen`, not tmux · `agy-1..6` · `gemini/warut-N` · cwd `~/worktrees` | **Not the fleet's machine.** 10 cores ⇒ light work; heavy Rust goes to Dell/Studio. Reach it from the Mac mini or the MacBook, **not from Studio** (the alias does not resolve there; go `ssh macmini 'ssh warut-mbp "…"'`). Read output with `screen … -X hardcopy /tmp/a.txt`, then `tr -cd "\11\12\40-\176" < /tmp/a.txt \| tail -30`. Cancel a turn with `stuff $'\e'`. |
| **Mac mini** | `ssh macmini 'zsh -lc "…"'` (its Tailscale route drops; from the home LAN use `macmini-lan` → `192.168.1.68`) · tmux `agy-1..5` · `gemini/mini-N` · cwd `~/worktrees` | M1 · 8 cores · 16 GB ⇒ **light work only**, no whole-workspace Rust. Runs **Flash** ⇒ `class:mechanical` only. node defaults to Homebrew v26, which breaks jsdom ⇒ the message must order `source ~/.nvm/nvm.sh && nvm use 24` before any `npm`. Auto-restart: the agy keeper below. |
| **Lenovo** (WSL2) | ⚠️ **off since 2026-10-09** · when back: `ssh macstudio 'ssh pos108-lenovo "bash -s"'`, then `tmux send-keys …` on stdin · `agy-1..2` · `gemini/lenovo-N` | Reachable only from Mac Studio. ssh lands in cmd.exe ⇒ send scripts over stdin; no sftp, so `scp` cannot get in. For the owner to watch: `ssh -t macstudio 'ssh -t pos108-lenovo "wsl -e tmux attach -t agy-N"'`, exit with `Ctrl-B D`, **never Ctrl-C**. Does not recover after a WSL/Windows restart. ⚠️ The agy on Lenovo's **Windows** side is not a worker (toolchain does not match the fleet; dies when ssh drops). |

Auto-restart and machine notes (same source, same date):

- **agy session keeper**: `~/.local/bin/agy-sessions-up.sh`. It starts only missing sessions and never restarts a live one, and it starts each session **on the model in `~/.config/tq/agy-models`**. That file has one line per session, `<n> <model id from agy models>`, for example `4 gemini-3.8-flash-medium`; a session with no line starts on agy's default. Change a session's model there and in the pane (`/model`); otherwise the next restart puts the old model back. Measured 2026-10-21 ~03:45Z (`cat ~/.config/tq/agy-models` on each machine):

  | Machine | Kept alive by | Log | `agy-models` |
  |---|---|---|---|
  | Studio | LaunchAgent `com.108plaza.agy-sessions` (at login and every 5 min), tmux; keeps the Gatekeeper/Terminal hand-off | `~/Library/Logs/agy-sessions.log` | 1–14 Helium |
  | Warut | LaunchAgent `com.108plaza.agy-sessions`, screen | `~/Library/Logs/agy-sessions.log` | 1–5 Helium |
  | jam | LaunchAgent `com.108plaza.agy-sessions`, screen; starts agy with `env -u GEMINI_API_KEY -u GOOGLE_API_KEY` | `~/Library/Logs/agy-sessions.log` | 1–5 Hydrogen (2026-11-17; not reached 2026-12-19) |
  | Dell | cron `@reboot` + `*/5` (added 2026-10-21; crontab backup `~/.cache/crontab.bak-202610210246`), tmux `gemini-1..6`, `flock` so runs never overlap, cwd `/data/yuth/worktrees` | `~/.local/state/agy-sessions.log` | 1–6 Helium |
  | Mac mini | LaunchAgent `com.108plaza.agy-sessions` (added 2026-10-21 on the owner's order), tmux `agy-1..5`, cwd `~/worktrees`; tq-deliver stays on cron | `~/Library/Logs/agy-sessions.log` | 1–5 Helium (no session up) |

  The previous script on each Mac is kept beside it as `agy-sessions-up.sh.bak-20261021*`.
- **Order delivery (`/v1/dispatch`):** every worker machine runs the delivery agent, installed 2026-10-21 on the owner's order: Studio, Dell, the Mac mini, Warut and jam. Each runs `~/.local/share/tq-deliver/tq-deliver.sh` (copied from `108-agent-queue` `6893e0f`, 2026-10-21 04:37Z, with #1088's fix: paste as one block, "delivered" only when the pane goes busy, token never on curl's argv; `lib/tq-http.sh` and `lib/deliver/{mux,pane}.sh` beside it; `~/.local/bin/tq-presence.sh` is now a wrapper that execs `~/.local/share/tq-deliver/tq-presence.sh`; the previous copy is kept as `tq-deliver.bak-<stamp>`) in a session named `tq-deliver`, and keeps its cursor in `~/.cache/tq-deliver/cursor`. `~/.local/bin/tq-deliver-up.sh` starts the session when it is missing.
  **Auto-sync since 2026-12-01 07:01 ICT** (owner *"Deploy both now"*, lane controller claude/0e7e660c, 108-agent-queue#1169, design `docs/design/fleet-agents-sync.md`): on **Studio, Dell and the Mac mini**, `tq-deliver-up.sh` runs `tq-deliver.sh` from the sparse checkout `~/.local/share/tq-agent/repo/scripts/`, and `~/.local/bin/tq-presence.sh` execs `tq-presence.sh` from there. Each `tq-deliver-up.sh` run also calls `fleet-agents-sync.sh` (log `~/.cache/tq-agent/sync.log`). It moves the checkout to a new `main` only after the merging PR's required checks are green and the selftests pass on the machine, at most every 15 min. tq-deliver then restarts itself (#1157). Nothing is copied by hand on these three any more. Previous keepers: `tq-deliver-up.sh.bak-20261201` and `tq-presence.sh.bak-20261201`. `~/.local/share/tq-deliver/shim/` (Dell only) is still put first on PATH. Re-measure: `git -C ~/.local/share/tq-agent/repo log -1 --format=%h`.
  **jam** has no `gh`, so its sync cannot pass the CI gate. It got a hand copy of `main` `0268154` (cksum `1648441466`) into `~/.local/share/tq-deliver/` on 2026-12-01 07:02 ICT, with the previous files in `backup-20261201/`. Moving it to auto-sync needs `gh` installed and logged in there (owner). **Warut** was unreachable again (ssh timed out 2026-12-01 ~07:02 ICT) and still runs the copy from before `8ff8b74`.

  | Machine | Session | Kept alive by | Log |
  |---|---|---|---|
  | Studio | tmux | `agy-sessions-up.sh` (LaunchAgent `com.108plaza.agy-sessions`) | `~/Library/Logs/tq-deliver.log` |
  | Dell, Mac mini | tmux | cron `@reboot` + `*/5` (crontab backup `~/.cache/tq-deliver/crontab.bak-20261021`) | `~/.cache/tq-deliver/deliver.log` |
  | Warut | screen | `agy-sessions-up.sh` (LaunchAgent `com.108plaza.agy-sessions`) | `~/.cache/tq-deliver/deliver.log` |
  | jam | screen | LaunchAgent `com.108plaza.tq-deliver` | `~/.cache/tq-deliver/deliver.log` |

  Each agent polls with its own raw `hostname`; the queue canonicalises it (108-agent-queue#1079, live since build `2e07989`, 2026-10-21 02:32Z). The per-machine `shim/hostname` stopgap was removed the same day, and each agent restarted; verified that every machine polls with its raw name and gets the same orders as its canonical one.
- **jam** (`ssh jam`, user `Direwolves`) has 5 Gemini 4 Argon sessions in screen, `agy-1..5`, worker ids `gemini/jam-1..5`, cwd `~/worktrees`, ponytail installed. Its presence reporter `~/.local/bin/tq-presence.sh` (a copy of Warut's) runs from LaunchAgent `com.108plaza.tq-presence`, and its map `~/.config/tq/presence.map` was added 2026-10-21. LaunchAgent `com.108plaza.agy-sessions` → `~/.local/bin/agy-sessions-up.sh` restarts a missing session (at login and every 5 minutes). agy trusts `~/worktrees` (the owner answered the folder-trust prompt on 2026-10-21; recorded in `~/.gemini/antigravity-cli/settings.json`). Without that trust, a new session stops at the prompt while presence still reports it `free`. **Load cap (owner 2026-10-21, option A):** five agy workers building Rust at once took jam to load 64 on 14 cores, and it dropped off the network ~05:50–06:14Z. So `~/.cargo/config.toml` sets `[build] jobs = 3` for every cargo run as `Direwolves`, including the CI runner `jam-org-1`, and `~/worktrees/.metadata_never_index` keeps Spotlight out of the build folders. Undo either by deleting that file. 🔴 **Dispatch cap (owner 2026-10-21 *"ทำตาม เสนอ"*): at most 3 jam workers busy at once.** jam is also a `heavy-build` CI runner (`jam-org-1`). Before dispatching to a jam worker, count the `gemini/jam-*` rows in `GET /v1/workers` that hold a ticket in `leased` or `rework`. If that count is already 3, pick a worker on another machine.
- **Who can reach do-sgp1** (xc-v3 host, `152.42.247.83`, as root): the owner's MacBook (alias `do-sgp1`, `~/.ssh/id_rsa`) and, since 2026-10-21, the Mac Studio (`~/.ssh/id_ed25519`, added by the owner; no alias, so use `root@152.42.247.83`). Dell cannot reach it. xc-v3 deploys run by hand per `xchange/deploy/README.md` §3, because the §3a `release/prod` lane has no secrets set.
- Studio also has `com.108plaza.claude-sessions` for `claude-1..5`. Since 2026-10-16 Studio comes back by itself after a reboot (FileVault off + auto-login).
- **A reboot kills every running turn** ⇒ re-check the panes before assuming a dispatched ticket is still being worked.
- The agents run only while that user is logged in ⇒ to drain a session for good, lower the script first, or it returns within 5 minutes.
- **tq env:** Warut, Lenovo, Studio and the Mac mini all have `~/.config/tq/env` (`TQ` + `TQ_TOKEN`), so they can claim and heartbeat. **Never put an autopilot token (`TQ_AUTOPILOT_*`) on Warut's machine**; the owner removed the one that arrived with it.
- **gh on Warut's machine is logged in as `yuthstyle88`**, although the machine is not the fleet's, and git uses that token (can clone and push private repos). To remove: `gh auth logout -h github.com -u yuthstyle88` and `git config --global --unset-all credential.https://github.com.helper`.
- **ponytail** (5.3.2) is installed for agy on Mac Studio, Dell, the Mac mini and Warut. Its `AGENTS.md` sits in each agy workspace: Studio, Mac mini and Warut `~/worktrees/AGENTS.md`; Dell `/data/yuth/worktrees/AGENTS.md`. Sessions restarted for it on 2026-10-17 (16:43–16:56Z): Studio `agy-1/2/3/5/6/7/9`, Dell `gemini-2..6`, Mac mini `agy-1..5`, Warut `agy-2/3/5`. Measure the others with `/skills` (expect `8 skills`, including `ponytail:ponytail`).

## Autopilot fleet

measured: as recorded in `CLAUDE.md` § 🎛 (stopped 2026-09-25, owner: *"Fix it so Gemini does not pull from the queue itself"* (`fbb2791`)).
Re-measure: Studio `launchctl print gui/$(id -u)/com.108plaza.tq-autopilot.gemini`; Dell `systemctl --user list-units 'tq-autopilot@*'`; `git grep -n assigned_only origin/main -- scripts` in `108-agent-queue`.

| Where | Unit | State |
|---|---|---|
| Studio | LaunchAgent `com.108plaza.tq-autopilot.gemini` | `launchctl disable` |
| Dell | `tq-autopilot@dell01-03` | `systemctl --user mask` (`disable` is not enough: dell03 restarted 12 s after stop) |
| MacBook | `gemini/auto-macbook01-04` | stopped by the owner |

It may return only in dispatch-only mode (takes only tickets pinned `assign:gemini/auto-<id>` exactly). Queue side merged at `108-agent-queue` `9766ada`. Turning the fleet on or off belongs to the owner.

## Accounts and quota

measured: as recorded in `CLAUDE.md` § 🎛 and § 🔁 Watch loops (2026-10-17).
Re-measure: agy `/usage` in an idle session (names the account and both model groups; this is the authority). `grep -h 'authenticated successfully as' ~/.gemini/antigravity-cli/cli.log` can show an older login, and on 2026-10-21 it misnamed the Studio's account; never open the token files. `gh auth status` and `gh api rate_limit --jq .resources.core` for GitHub.

🔴 **On the Mac Studio, `agy` started from a plain ssh shell is not signed in** (measured 2026-11-13: it stops at *"You are currently not signed in"*). Over ssh the login keychain is unreachable (`security list-keychains` shows only `System.keychain`). Start it inside the existing default tmux server instead (`tmux new -s <name> agy`), which was born from the GUI. Never pick a login method on that screen: every agy on the machine reads the same `~/.gemini/antigravity-cli/antigravity-oauth-token`.

| Account | Used by | Notes |
|---|---|---|
| agy `yutjan50` | Dell `gemini-3..6` (`/usage` 2026-11-13 09:41 ICT; `gemini-1..2` held tickets and were not measured), although the owner closed it for agent use on 2026-10-21 (*"yutjan50 ปิด"*) | Weekly Gemini quota 55% left on 2026-11-13, resetting 2026-11-14 ~13:35 ICT. 🔴 **The controller about to dispatch to a session restarts it first** (owner 2026-10-21 *"ใครจะจ่ายงานให้ มันก็ รีสตาร์ท ใหม่"*): it confirms in `GET /v1/workers` that the worker holds no ticket, restarts the session, and checks the account in `/usage`. A session holding a ticket is restarted only after that ticket ends. |
| agy `xc.team.th` | **Mac Studio** `agy-1..5,8..11,13,14` (restarted onto it 2026-11-13 10:08 ICT on the owner's order *"restart gemini ใน studio เพื่อให้ มันใช้ account ใหม่"*; `agy-2` at 10:11 ICT on *"restart agy-2 ด้วย"*, idle but still holding the `jh-api#1676` lease) · Mac mini + jam (last measured 2026-10-21; both offline on 2026-11-13) | Weekly Gemini quota 97.6% left on 2026-11-13 10:09 ICT, resetting 2026-11-14 ~12:55 ICT. The restart also put `agy-1,2,3,8,11` back on Argon, because the Studio's `~/.config/tq/agy-models` lists 1–14 as Argon. |
| agy `ibrowe108` | Warut's MacBook (not measured since 2026-10-21) | Weekly Gemini quota 19% left on 2026-11-13 09:41 ICT, resetting 2026-11-14 ~07:00 ICT. Quota is per account, per model group (Gemini vs Claude/GPT), shared by every machine on that account. A `respawn-pane` on the Studio kept loading the old account from the keychain; `tmux kill-session` followed by `agy-sessions-up.sh` loads the new one. |
| GitHub `ibrowe108` | Dell's `gh` and git (since 2026-10-17) | Org member, Write; owner's second seat replacing UTD888. Own 5,000/h REST quota. Switch back with `gh auth switch -u yuthstyle88`. Added with `~/gh-add-user.sh` because Dell's keyring hangs `gh auth login`. |
| GitHub `yuthstyle88` | every other machine | One 5,000/h REST quota shared by the whole fleet. |

Model per session: a restarted agy opens on the model in `settings.json`, and `/model` rewrites that default (the last switch on a machine wins). On 2026-10-16 Dell `gemini-4..6` went to Flash for mechanical work and `gemini-1..3` stayed on Argon; on 2026-10-17 both model tables were found stale (Dell `gemini-4..6` and Mac mini `agy-3..4` were not on the model recorded). Always read the pane.

## Lanes and controllers

measured: as recorded in `CLAUDE.md` § Lanes and dispatch (last changed 2026-10-17, `dc24675`). This table is to be replaced by the queue's own register when `108-agent-queue#955` (`POST/GET /v1/lanes`) lands.
**Every lane, from 2026-11-23:** where a row below says "Gemini" for ordinary tickets, half of those tickets go to MAI Code 2 (`copilot/studio-N`) instead (owner *"การ จ่าย งาน ปรับเปลี่ยน เป็น ใช้ MAI code 2 50%"*; skill `queue-controller` § 🧮 MAI).
Re-measure: the lane's notice issue (e.g. `xchange#564`) for the latest controller announcement; `GET $TQ/v1/lanes` once it exists.

**Top controller over every lane:** `claude/4a5e39a5` (MacBook session "Main AG"), from 2026-12-09 ~10:30 ICT. Owner in that session: *"คุณคือคน คุมงานทั้งหมด"* · *"รับคำสั่งจากผม"* · *"โดยมี เจ้าของงานคุม เลน ของตัวเอง"*.
- Chain: owner → top controller → each lane's controller (table below) → workers.
- It watches who is doing what across every lane (owner: *"คอย ดูว่าใครทำอะไร"*), reading `GET /v1/snapshot`, `/v1/workers` and `/v1/lanes` and reporting only changes.
- The top controller acts only on owner orders given in its own session. It does not dispatch, pin, review or merge inside a lane; it hands work to that lane's controller on the lane's notice/umbrella ticket.
- Each lane controller still runs its own lane and decides inside it. **Why:** two dispatchers in one lane collide on files (the heros row below).

| Lane | Default implementer | Controller (Claude) handles only |
|---|---|---|
| **pos** | Claude + Gemini | all `pos108-*` · tq lane `pos` = `pos108-core` + `pos108-orders`, controller `claude/1791bc16` (session "POS 108 core"; owner 2026-11-21 *"ยืนยัน คุมเลน pos"*, pos108-core#2645 issuecomment-7059565430); sub `claude/d53580ab` for `feat/heros-delivery-bridge` (jh-api#2089) |
| **heros** | first come, first served (ordered 2026-09-09) | `jh-api` · `108heros-web` · `108heros-flutter` · `jh-client` · legacy 108jobs-line repos. **One controller for the whole lane:** `claude/90ed96ca` (MacBook session; owner 2026-12-13 ~21:1x ICT in that session: *"รับเลนเลย"*, takeover jh-api#2464 issuecomment-7673813438, registered in `GET /v1/lanes/heros`; before it `claude/f4b7b694` / `claude/d8bb51d1` (session "108Heros") and `claude/7b9a6672` — full list in the lane's `history`). One controller, not two: owner 2026-12-08 08:3x ICT *"คุณมาคุม เลน"*, choosing one controller over splitting pickup/vehicle work to `claude/7bc28198`. Reason: two controllers dispatching into the same jh-api files (`crates/db/src/enums.rs`, `source/ride_option.rs`) only found each other through dispatch `conflict`s (#2511 vs #1955). Other sessions in this lane take orders from this controller, not from a relayed "manager" ruling. |
| **park** | **Gemini** | `park108` · `esp32-io-node` (door board firmware for park108#813; owner 2026-10-01: *"Put it in the park lane"* (`9cc19f1`)) |
| **sell** | first come, first served | `108-sell` (formerly `pos108-sell`; owner renamed it 2026-09-21: *"Because it sells every product we have"* (`c1e8151`)). **Its own lane, not pos's**, because the storefront sells every product, not just POS. Controller not yet assigned; the owner orders per round. |
| **broker** | **Gemini** (owner 2026-10-07: *"Switch dispatch to Gemini, and tell every session"* (`53b7e73`)) · review: the controller `claude/4a6b8284` and the Claude sessions it dispatches (the MacBook sessions titled "Broker coding" and "Broker system review" (`3480dfb`), plus its fork) | `Broker-Platform`: central broker/referral system for every 108 product (owner 2026-10-07: *"You are this lane's controller"* (`3480dfb`)). Controller `claude/4a6b8284` (MacBook session titled "AG broker system"; owner 2026-10-15: *"Come back and control the broker lane again"* (`9b9efc8`), approved for the rules the same day; took back over from `claude/eb72d565`, which held it 2026-10-09 → 10-15). Design `docs/design/broker-platform.md`. |
| **xchange** | **Gemini** (owner 2026-10-07: new implementation work goes to Gemini). 🔴 **First call on every Gemini 4 Argon worker in the fleet** (owner 2026-11-04 ~12:10 ICT): see § Argon priority below | `xchange`: currency-exchange desk v3. Controller `claude/5edf7bb5` (MacBook session continuing "AG xchange" after the account switch; owner 2026-10-10: *"Continue AG xchange"*, approved for the rules the same day: *"Go with what you proposed"* (`7b24540`); took over from `claude/608dff`). |
| **recognize** | **Gemini**: `class:mechanical` to Flash, `class:logic`/`guarded` to Argon (§ Argon priority still applies) | `Recognize-Platform`: the document reader (Thai ID card, passport MRZ, slips; AI-reader service design `docs/design/ai-reader.md`, #150). Controller `claude/26818c31` (MacBook session in `~/IdeaProjects/108-Ting-Ecosystem`) since 2026-12-17 17:52 ICT (owner in that session: *"A: รับคุม lane เลย"*; take-over `Recognize-Platform#188` issuecomment-7803557976, `GET /v1/lanes/recognize`). Before it: `grokbot/d046bf5f` (2026-11-10, source #246; silent in `tq:events` after 2026-11-22 13:39 ICT; its #226 sub row stays) and `claude/056f5605` (owner 2026-11-06 *"ใช่ คุมเลนนี้"*). Registered as tq lane `recognize`; notice issue `Recognize-Platform#188`. Before it: the xchange BE controller `claude/1656900d` (owner 2026-10-16, `cbdeb0e`). Deploy on do-sgp1, secrets and the public name stay with the owner. The queue syncs only repos listed in `config.toml` on Dell; check that `Recognize-Platform` is there before releasing a ticket. |
| **bank** | **Gemini** on Mac Studio (Dell is usually overloaded) | `bank-bot` · `ScreenLink` (ESP32 finger firmware + config page; its engine now lives in bank-bot). Controller `claude/6d320509` (MacBook default-profile session "Bank bot"; owner 2026-12-05 10:11 ICT *"รับงานต่อเลย"*, take-over `bank-bot#576` comment 7430871143, `GET /v1/lanes/bank`; before it `claude/2176f24a`, `claude/1b23bbd8`, `claude/794692b6`, `claude/ae2b6351`, `claude/273c1667`, `claude/6b140eb5` — the full list is the lane's `history`). Earlier controller `grokbot/ff50728e` ("Shared Chrome Controller"; on 2026-11-07 at 14:45 ICT the owner ordered in the Grok Bot chat *"รับช่วงเป็น controller ของทั้ง 3 เลนแทน claude เดิมเลย"*, recorded on `bank-bot#576` comment 6704079227, the `source` of tq lane `bank` (`GET /v1/lanes`); confirmed by the owner on 2026-11-09 ~18:35 ICT in the MacBook "Bank bot" session: *"ให้ Grok คุมต่อ"*). Claude sessions in this lane do not dispatch, pin or merge on their own; they act on owner orders given in their own session and leave the dispatch call to the controller. ScreenLink sub-controller `claude/b127cf0a` (MacBook default-profile session "Screen link", from 2026-12-05 10:10 ICT, take-over `bank-bot#576` comment 7430807989; registered in `GET /v1/lanes/bank` `subs` 2026-12-05 10:45 ICT; before it `claude/55df96ec`, `claude/4084ec5a`): ScreenLink repo rows and its tickets; bank-lane dispatch still goes through the controller. Earlier controllers: `claude/d919a933` (2026-11-04 → 11-07; handover reply `bank-bot#576` comment 6706735732), `claude/5cf5856b`, `claude/9dac387b`, `claude/8903011f`, `claude/6946048e`, `claude/820fae`, `claude/92890b0a`, `claude/20daac6e`, `claude/c4ad6edb`. `ScreenLink` is not in the tq queue ⇒ dispatch directly, no claim. Real transfers, DB migrations, deploy and secrets stay with the owner. |
| **payment** | **Gemini**: `class:mechanical` to a Flash session (Mac mini `agy-1..5`), `class:logic`/`guarded` to Argon (Dell `gemini-1..6`, Studio `agy-1..10`). **Measure the pane before dispatching**: both model tables were stale on 2026-10-17. | `Payment-Platform`: the payment gateway service (SCB · KBank · 2C2P · Beam; Beam payment links are design `docs/design/beam-payment-link.md`). Controller `claude/35b9e3f8` (owner 2026-10-17: *"Go ahead and control the Payment-Platform lane"*, approved for the rules the same day: *"Add the payment lane to the rules table"* (`dc24675`)). **The only repo in the fleet with `cargo audit (dependency CVEs)` as a required context** ⇒ a new advisory turns every PR here `BLOCKED` with no PR at fault (2026-10-17: 9 vulnerabilities, fixed by #170/PR 171; the fleet-wide picture is `108-Ting-Ecosystem#236`). `strict = false` ⇒ the merge-base check is the only guard. Real money moves through this service: migrations, provider keys and deploy stay with the owner. |
| **168pay** | **Gemini**, and **the Mac mini's five sessions `gemini/mini-1..5` belong to this lane first** (owner 2026-10-21 *"ยก MINI ให้ 108pay ไปเลย"*). Later the same day (~16:02Z, XC FE session claude/e92db6) the owner added *"เอา mini มาใช้่เลย"*, so xchange may also pin a mini worker whose `/v1/workers` row holds no ticket. 168pay ready work comes first; this lane's controller sets their models in the mini's `~/.config/tq/agy-models`). Ordinary tickets: **MAI Code 2 and Gemini Helium, half each** (owner 2026-11-17 / 2026-11-23); hard tickets to Claude. Pick workers by name, not `"worker":"auto"` (on 2026-10-21 `auto` picked `gemini/jam-1`, whose pane sat at agy's first-run folder-trust prompt). | `108-Plaza/168pay` (moved from `yuthstyle88/168pay` 2026-10-21): merchant pController `claude/6f8a82b0` (Claude Desktop profile A, MacBook) since 2026-11-29 07:02 ICT (owner, in that session: *"Take over"*; relayed by claude/1b23bbd8 with the owner's *"Take over เลย ผมปิด เชสชั่นก่อนไปแล้ว"*), recorded at `168pay#1` issuecomment-7247833793 and registered in `GET /v1/lanes/168pay`. Before it: `claude/1b23bbd8` (2026-11-29, issuecomment-7247748111), `claude/7fe26d2b` (2026-11-27, handoff issuecomment-7247467531), `claude/22a7acec` (2026-11-23), `claude/b3ba8899` (2026-11-18), `claude/89d5f7a6` (2026-11-04, owner *"รับงานต่อ  yutjan50@gmail.com 168Pay"*, issuecomment-6623807686), `claude/ec009b8a` (2026-10-31, issuecomment-6535947470) and `claude/68bb0e3f` (owner 2026-10-21: *"https://github.com/yuthstyle88/168pay คุณคุมงานเลนนี้"*); the full list is the lane's `history` in `GET /v1/lanes/168pay`. Decisions on `168pay#1`: real gateway, the Rust API is the only backend, migration `0002` hashed keys approved. Real money is the goal: provider keys and deploy stay with the owner. |
| **note** | **MAI Code 2 and Gemini Helium, half each** (owner 2026-11-23) for ordinary tickets; hard tickets to Claude | `rust-project-backend` (Note 2 BE, "RPB") only. Controller `claude/1b865044` (Claude Desktop profile A, MacBook; owner 2026-11-29 06:4x ICT in that session: *"take over งานที่ profile B"*; it also took over the feat/accounting-split sub-controller role from claude/b6e15094), announced on `rust-project-backend#1327` (comment 7247628816) and registered as tq lane `note` (`GET /v1/lanes/note`). Before it: `claude/fe9afc0b` (2026-11-23 23:55 ICT to 2026-11-27 09:18 ICT, handoff `#1327` comment 7208012253), `claude/1b865044` (from 21:58 ICT, no handoff), and `claude/0e83e639` (handoff `#1327` comment 7104090469), which held it since the owner's *"Split per repo"* (comment 7033009592). Staging (RPB native on the DO host via `rpb-native.sh`), the SMS token, migrations and deploy stay with the owner. |
| **note-fe** | **MAI Code 2 and Gemini Helium, half each** (owner 2026-11-23) for ordinary tickets; hard tickets to Claude | `note-front-end-main` (Note 2 FE, Flutter) only. Controller `claude/31bd26e6` (MacBook session in `~/IdeaProjects/108-Ting-Ecosystem`, "Note 2 FE") since 2026-12-18 11:49 ICT (owner in that session: *"คุม Note 2 FE"* · *"สานงานต่อ"*; takeover `note-front-end-main#185` issuecomment-7830544200, after `claude/f675bcdc` held it 2026-12-18 09:06–11:49 ICT, issuecomment-7827677008), registered as tq lane `note-fe` (`GET /v1/lanes/note-fe`; earlier holders are its `history`). Until the Copilot plan resets, ordinary tickets go to agy only (owner 2026-12-18 11:39 ICT *"งั้นเราใช้ agy ไปก่อน"*). No feature branch is open: `feat/receive-yearly` and `feat/bo-alert` are on main (measured 2026-12-18). Earlier holders `claude/23843d67` (2026-12-13 to 12-15), `claude/bf710e6e` (2026-12-07 to 12-11, takeover comment 7474812607), `claude/31bd26e6` (2026-12-05 to 12-07, handed off on quota), `claude/6708312e`, `claude/bf710e6e`, `claude/31bd26e6` (2026-11-20 to 12-04). Both note lanes share the rpb↔FE contracts (e.g. the one-book pull's 409s, rpb#1710 ↔ FE#495/#464): each controller tells the other when its half is dispatched or merged. Deploy of the Mac/Windows app stays with the owner. |
| **line-bot** | **Gemini** on Mac Studio (borrowed Studio Flash, owner 2026-11-03 *"ยืม Studio Flash"*); `class:logic` to Argon when one is free | `108-Plaza/line-bot`: the LINE OA bot (headful Chrome on chat.line.biz) on DigitalOcean `152.42.194.189` beside bank-bot, talking to rpb note-backend-v2 over the AES channel. Controller `claude/2a7b9d0a` (MacBook session in `~/IdeaProjects/108-Ting-Ecosystem`) since 2026-12-13 21:1x ICT (owner in that session: *"Take over line-bot"*), after the handoff from `claude/ccae336c` to profile B (`line-bot#49` comment, 21:04 ICT, owner order relayed by claude/b24bb3e8). Takeover recorded on `line-bot#49` (comment 7673793964) and registered as tq lane `line-bot` (`GET /v1/lanes/line-bot`). Before it: `claude/ccae336c` (2026-12-12, comment 7643440226), `claude/766c08ca` (2026-12-08, owner *"ให้เซสชันนี้คุมเลน line-bot แทน"*, comment 7520121152), `claude/758b4b48`; the full list is the lane's `history`. Deploy (`release-image.yml deploy=true`), every sudo step on the host, the LINE account and notification secrets stay with the owner. Host traps: memory `line-bot-cloud-host-traps`. |
| **tg-bot** | **Gemini**: `class:mechanical` to Studio Flash (`gemini/studio-3` used 2026-11-05), `class:logic`/`guarded` to Argon (`gemini/pool-2` used); tg-bot has `assign:` labels for only some workers, so pick a worker that has one (`gh label list -R 108-Plaza/tg-bot`) | `108-Plaza/tg-bot`: the casino-agent bot (gclub, sbobet, ufabet, …) that rpb note-backend-v2 and note-scheduler call over the AES channel. Runs on DigitalOcean `152.42.194.189` as user `tgbot` from `/srv/tgbot` (`127.0.0.1:5036` → `https://tg-bot.aoa24.com`); the old staging copy on note-tg (`~/tg-bot-staging`) is the fallback. Controller `claude/61971c20` (MacBook session; owner 2026-11-05 ~17:4x ICT in that session: *"ทำตาม เสนอ"* to registering the lane), recorded on `tg-bot#274`, registered as tq lane `tg-bot` (`GET /v1/lanes/tg-bot`). Images: `release-image.yml` (`workflow_dispatch` on `main`) pushes `ghcr.io/108-plaza/tg-bot:sha-<7>`; the DO host pulls as user `tgbot` (classic `read:packages` login stored there, 2026-11-05). Deploy and every sudo step on the DO host stay with the owner. Traps: memory `tg-bot-on-do-deploy-and-gclub-login-traps`. |
| **108matcher** | **Gemini**: `class:mechanical` to Flash, `class:logic` to Argon (§ Argon priority still applies); `class:guarded` is authored by Claude | `108-Plaza/108matcher`: PromptPay QR P2P deposit/withdraw n:n matching (Rust backend under `backend/`, frontend under `frontend/`). Controller `claude/b4df4ca8` (MacBook, Claude-B profile, session in `~/IdeaProjects/108-Ting-Ecosystem`) since 2026-11-20 11:50 ICT, on the owner's order to move every lane to the Claude-B profile (*"ให้ แต่ session ที่ import main take over"* · *"งานใน เลนของตน"*), announced on `108matcher#305` (comment 7030758584); approved for the rules in that session (*"Update FLEET.md"*). It took over from `claude/f95667b7` (handoff `108matcher#305` comment 7030448959), which held the lane from 2026-11-16 (owner *"take over เลย"*, comment 6913748210) and took it over from `grokbot/d046bf5f`. Registered as tq lane `108matcher` (`GET /v1/lanes/108matcher`). `main` has no branch protection, so a PASS verdict plus green Backend and Frontend runs is the only guard. Backend CI starts a throwaway `initdb` cluster per job (no Docker, owner's rule in #99), so a Linux runner that takes it needs PostgreSQL server binaries under `/usr/lib/postgresql/*/bin`. Migrations, deploy and real money stay with the owner. |
| **accountzing** | **MAI Code 2 and Gemini Helium, half each** (owner 2026-11-23) for ordinary tickets; hard tickets to Claude | `108-Plaza/AccountZing-Platform`: the platform ledger (settlement, distributor payables, payroll GL). Controller `claude/baf45d26` (MacBook session in `~/IdeaProjects/108-Ting-Ecosystem`; owner 2026-11-28 ~09:00 ICT in that session: *"คุณเป็นคนคุม เลนนี้"* · *"ทำงานต่อได้"*), announced on `AccountZing-Platform#73` (comment 7231713574) and registered as tq lane `accountzing` (`GET /v1/lanes/accountzing`). `main` has no branch protection, so a PASS verdict plus green runs is the only guard. `docs/DO_NOT_TOUCH.md` (ledger integrity), migrations, Payroll go-live config and the pos108 cutover stay with the owner. |
| **smart-farm** | **MAI Code 2 and Gemini Helium, half each** (owner 2026-11-23) for ordinary tickets; hard tickets to Claude | `108-Plaza/Smart-Farm`: ESP32 boards → MQTT → Rust (Axum) API → Flutter dashboard, with pump/valve control on a real field. Controller `claude/b4482f26` (MacBook session in `~/IdeaProjects/108-Ting-Ecosystem`) since 2026-12-13 21:10 ICT (owner in that session: *"เตรียม เข้าเป็น เจ้าของ เลน"* → *"Smart Farm"* → *"Approve all 4"*), announced on notice issue `Smart-Farm#54`, registered as tq lane `smart-farm` (`GET /v1/lanes/smart-farm`), and added to the queue's `config.toml` on Dell the same day. No controller before it. `main` requires `Backend (Rust)` + `Frontend (Flutter)` with `strict = false`. Deploy to the `ibrowe.com` k3s host, migrations, MQTT certs/secrets and anything that drives real pumps or valves stay with the owner. |

### A worker account out of quota ⇒ its work moves to MAI Code 2 (owner 2026-11-29)

Owner, 2026-11-29 ~09:3x ICT, in the 168pay controller session `claude/6f8a82b0`: *"accountไหน ชน โควต้าให้ ย้ายไป MAI CODE 2"*.

- **Trigger:** an agy pane shows `Individual quota reached … Resets in <n>h` (agy `/usage` names the account; `GET /v1/workers` carries `account`).
- **Do:** each lane's controller moves its tickets leased or pinned to that account's workers to a free MAI Code 2 worker (`copilot/studio-6..10` via `/v1/dispatch`), and pins nothing new on that account until the reset. The ticket gets a comment naming the account, the reset time and the new order.
- **Measured 2026-11-29 09:3x ICT:** `xc.team.th` (Mac mini `gemini/mini-1..5`) is out until ~2026-12-04; `ibrowe108` (Studio) and `yutjan50` (Dell) show no quota error.
- **`xc.team.th` is switched off** (owner 2026-11-29 ~09:4x ICT, same session: *"xc.team.th ปิดให้หมด"* · *"ย้ายไป MAI CODE 2"*): Mac mini tmux `agy-1..5` killed and LaunchAgent `com.108plaza.agy-sessions` disabled (undo: `launchctl enable gui/$(id -u)/com.108plaza.agy-sessions`, then `launchctl kickstart`). `tq-deliver` and `tq-presence` still run. Turning it back on is the owner's call. **2026-12-03 06:5x ICT, owner again *"xc.team.th ปิดให้หมด"*:** jam (`gemini/jam-1..5`, account xc.team.th) had restarted at its 2026-12-02 11:34 ICT boot through its own LaunchAgent. Its screens `agy-1..5` were quit, 5 leftover `agy` processes were killed by PID, and `com.108plaza.agy-sessions` is disabled on jam. The agy lines in `presence.map` on Mac mini and jam are commented out (backup `presence.map.bak-20261203`), because a worker id left in the map still showed as `free` in `GET /v1/workers` with no session behind it. On 2026-12-02 an order to `gemini/mini-3` was lost that way (`pinned_unclaimed`, 168pay#284). `tq-deliver` still runs on both machines. Undo: uncomment the map lines, `launchctl enable` + `kickstart` the agent.
- **Unchanged:** never restart a session holding a lease; hard tickets still go to Claude.

### Argon priority: xchange first (owner 2026-11-04)

Owner, 2026-11-04 ~12:10 ICT, in the xchange controller session `claude/608dff`: *"ให้ xchange ได้ Argon ก่อน"* (xchange gets Argon first), then *"warut Jam mini dell studio"* (on every machine), then *"แก้ FLEET.md ให้ทุกเลนรู้"* (write it in FLEET.md so every lane knows).

- **Covers:** every Gemini 4 Argon worker on every machine: `gemini/studio-*`, `gemini/pool-*` (Dell), `gemini/jam-*`, `gemini/mini-*` and `gemini/warut-*`. For Argon sessions it overrides "mini belongs to 168pay first" (row above), and it opens the Dell pool workers to xchange.
- **The rule:** before you dispatch to a free Argon worker, read `GET /v1/snapshot` for `108-Plaza/xchange` tickets in `ready` that are waiting for an Argon worker.
  - If one is waiting, leave the worker to xchange: pick another, or tell the xchange controller.
  - If none is waiting, dispatch as usual.
- **Unchanged:**
  - Never take or restart a worker that holds another lane's lease or rework (`holding` is set in `GET /v1/workers`).
  - The jam cap still applies: at most 3 `gemini/jam-*` busy at once.
  - No builds on Dell. An xchange order to a `pool-*` worker builds on the Mac Studio.
  - **Exception, owner 2026-11-05 (bank lane session, answer "Narrow tests on Dell"):** Dell cannot reach the Mac Studio. Measured 2026-11-05: `macstudio` does not resolve from Dell, and `100.84.133.23` times out. So a `pool-*` worker may run, on Dell under `/data/yuth/worktrees/`, **only** the ticket's named test filters plus `cargo fmt --check` and `cargo clippy`. Never the whole suite, never a release build. Every dispatch order to a `pool-*` worker says this.
  - Warut is a light machine, so give it small single-crate tickets.
  - Flash workers are not covered.
- **Lasts:** until the owner says otherwise. When it ends, delete this subsection; never strike it through.

Repos with no lane owner (ask the owner before dispatching, unless the owner sent the work directly): `108-platform-services` · `108-agent-queue` · media/livechat/tixtox.

Queue config: the repos the queue syncs are listed in `/home/yuth/108-agent-queue/config.toml` on Dell (**not in git**; only `config.toml.example` is).
Re-measure: `ssh Dell-server 'grep -A40 "^repos" /home/yuth/108-agent-queue/config.toml'`.

## Branch protection: `strict` per repo

measured: 2026-09-24T01:33Z (`claude-global-rules#3`), as recorded in `CLAUDE.md` § 🟢 merge.
Re-measure: `gh api repos/<slug>/branches/main/protection --jq .required_status_checks.strict`.

| `strict` | Repos |
|---|---|
| `true` | `park108` · `jh-api` · `108-agent-queue` |
| `false` | `pos108-core` · `pos108-store` · `pos108-admin` · `pos108-orders` · `108-sell` · `Payment-Platform` (from the lanes table, 2026-10-17) |

## Repos with the independent-review gate

measured: 2026-09-18, as recorded in `CLAUDE.md` § 3. Verdict format.
Re-measure: `gh api repos/108-Plaza/<repo>/contents/.github/workflows/independent-review.yml --jq .name` per repo.

| Has `.github/workflows/independent-review.yml` | Does not |
|---|---|
| `pos108-core` · `pos108-store` · `pos108-admin` · `pos108-orders` · `108-sell` (named `pos108-sell` when measured) · `pos108-terminal` · `park108` · `jh-api` | `108-agent-queue` · `108-platform-services` |

## Repos with the `ci:go` merge-turn label

measured: 2026-09-26/27, as recorded in `CLAUDE.md` § 🧹 More than 3 CI runs queued.
Re-measure: `gh api repos/108-Plaza/<repo>/contents/.github/workflows/ci.yml -H "Accept: application/vnd.github.raw" | grep -c ci:go`.

| Repo | `ci:go` | Where it landed |
|---|---|---|
| `108-agent-queue` | yes | #831 · PR 832 `a544b54`; mirror exemption #893 |
| `jh-api` | yes | #815 `5ba573e`; mirror exemption #946 |
| `pos108-core` | yes | #2273 · PR 2274 `de8c8c2` (2026-09-26); mirror exemption #2277 |
| `park108` · `pos108-admin` · `pos108-store` · `pos108-terminal` | no (count = 0) | — |

PR-run `concurrency` groups were put in place 2026-09-24 at `pos108-core#2192` · `108-agent-queue#809` · `pos108-terminal#720` · `jh-api` following `#797`.

## CI runners

measured: as recorded in `CLAUDE.md` § ⚙️ CI runner (Lenovo runners added 2026-09-27, owner: *"Add the Lenovo runners too"* (`d4e67d7`); Lenovo off since 2026-10-09).
Re-measure: `gh api orgs/108-Plaza/actions/runners --jq '.runners[]|"\(.name)\t\([.labels[].name]|join(","))"'`; repo-level runners with `gh api repos/<slug>/actions/runners`.

| Pool | Runners | Labels |
|---|---|---|
| Linux — Dell `ibrowe.com` | `dell-org-108plaza` · `dell-org-ci-1..4` (`ci-4` re-registered 2026-11-14 as id 90 after GitHub deleted it) | `self-hosted,Linux,X64,pos108-ci` (+`dell-org-ci`) |
| Linux — Lenovo | `lenovo-org-ci-1..2` | `self-hosted,Linux,X64` |
| macOS/ARM64 | `studio-org-1..6` · `mbp-org-1..2` · `macmini-org-1..2` · `108-Ting-Ecosystem-R2` | `self-hosted,macOS,ARM64`; `heavy-build` on `studio-org-*`, `mbp-org-1` and the Dell runners (xchange `api` tests run on `[self-hosted, heavy-build]`) |
| macOS/ARM64 — Warut's MacBook | `warut-org-1..2` | `+ fast-mac`, `warut-mbp`; both also `heavy-build` (owner added 2026-10-21, so they take xchange `api` tests) |
| macOS/ARM64 — jam (M4 Max, 14 cores, 36 GB) | `jam-org-1..2` (`~/actions-runner-light-1..2`) | `self-hosted`, `jam-mbp`, `light` (no `macOS` label); `jam-org-1` also `heavy-build` (owner added 2026-10-21). Rust 1.98.1, nextest, pg17 and node 24 are on the runner PATH; **no docker** |
| Windows | `lenovo-org-win-1` | `self-hosted,X64,Windows` |

- `ibrowe-pos108-2` is a **repo-level** runner of `pos108-core`; it does not appear in the org list.
- Lenovo's two Linux runners are a systemd service (`actions.runner.108-Plaza.lenovo-org-ci-{1,2}.service`, enabled + active) and recover when WSL comes up. ⚠️ Not resilient to a Windows reboot: Windows does not start WSL by itself, and the Task Scheduler entry (`wsl.exe -d Ubuntu-24.04 -e true` at logon) has not been made. Manage from cmd.exe: `wsl -u root -e bash -c "systemctl restart actions.runner.108-Plaza.lenovo-org-ci-1"`.
- Warut's runners read their PATH from `~/actions-runner-warut-org-N/.path`, not a shell profile; a new tool means editing that file plus `launchctl kickstart -k gui/$(id -u)/actions.runner.108-Plaza.warut-org-N`. Its `cargo-nextest`/`cargo-deny` are **newer than Studio's** ⇒ a job red only on `warut-org-*` ⇒ suspect the version first. It is a LaunchAgent (`svc.sh`), so it takes jobs only while Warut is logged in and the machine is awake. `~/actions-runner` there is a runner for a personal repo; do not touch it.
- The `pos108-ci` label exists only on Dell.
- `macmini-org-2` was added 2026-10-20 (owner: *"ทำตามที่เสนอ"* (do as proposed), on the proposal of a second runner for the Mac mini's spare room). It is a copy of `macmini-org-1`: `~/actions-runner-org-macmini-2`, runner 2.337.0, the same labels (`+ fast-mac`), group `108-Ting-Ecosystem`, the same `.env`/`.path`. Verified on a real job: xchange `changes` Succeeded 08:03–08:04:57Z. Off by default like every runner.
- **Linux has only Dell** (5 org runners `dell-org-108plaza` + `dell-org-ci-1..4`, cap 10 since 2026-12-08, owner *"เพิ่มโควต้าให้ อีก 1 เท่า"*; only 5 are registered) while the Lenovo is off: on 2026-10-20 `ssh pos108-lenovo` timed out and `lenovo-org-win-1` was offline. Every Mac is ARM64, so none can take `Linux, X64` jobs.

Hosted-runner billing: measured 2026-10-17 from `gh api "/organizations/108-Plaza/settings/billing/usage?year=<y>&month=<m>"`: October used **108 hosted Linux minutes, net $0.00** (inside the included allowance), the last on 2026-10-14. On 2026-09-20 a `windows-latest` job had died on a billing block.

## Build machines

measured: as recorded in `CLAUDE.md` § 🖥 Big builds (owner 2026-09-27: *"Send part of the work to Lenovo too"*; Lenovo off since 2026-10-09).
Re-measure: `ssh macstudio 'df -h /System/Volumes/Data | tail -1; uptime'` and `ssh macstudio 'ssh pos108-lenovo "bash -s"' <<< 'df -h /; uptime'`.

| Machine | Suited for |
|---|---|
| **Mac Studio** (20 cores · 128 GB) | Whole-workspace `cargo build/test/clippy` for `pos108-*`, `jh-api`, `park108`, `108-platform-services`; anything needing macOS/arm64 (Xcode, bundle, Apple-bound code). Tailscale `macstudio` (100.84.133.23); `macstudio-lan` works only on the same LAN. |
| **Lenovo** (WSL2 · i9 16 threads · 62 GB · 1 TB) | The idle-disk choice for heavy Rust **when it is on**. Has the Rust toolchain, node 24, cmake, docker, psql, systemd; re-measure versions when it comes back. |
| **MacBook** | A few crates at a time. |
| **Mac mini** (`Mac-mini-khxng-ai-01` · 100.100.204.107) | `park108` model measurement only: the models and the 244-image plate set live there and must never leave it (PDPA). Worktrees under `~/park108-src/.worktrees/`. |
| **Warut's MacBook** (`warut-mbp`) | Not a fleet machine: no build work without the owner's order. |
| **Dell** (64 threads · 125 GB · `/data` 6 TB) | Builds and tests (owner 2026-12-19 *"แก้กฎเลย ให้ Dell รันเทสได้"*: CI runs no tests since 2026-12-08, so Dell sat idle — measured 2026-12-19 00:03 ICT load 2.6–3.1 on 64 threads, 0 runner jobs, 78 GB RAM free, 4.8 TB free on `/data`). Worktrees in `/data/yuth/worktrees/<slug>`. `rust-project-backend` DB tests: `/data/yuth/worktrees/dell-db-test.sh <worker-id> <cargo args>`. |

Folder layouts differ; never copy a path between machines. Studio: `~/108-Ting-Ecosystem/Commerce-Platform/pos108/{core,terminal}`, `JH-Platform/Api`, `parking/park108`. MacBook: `pos/`, `heros/`, `parking/`.

## Rust toolchain

measured: 2026-10-17, as recorded in `CLAUDE.md` § 🖥 Big builds (owner 2026-10-17: *"That is, pin it to a version but keep it working"* · *"Because a fixed version won't break"* · *"But it must be the same number everywhere"* (`0f859df`)).
Re-measure: `rustc --version` on each machine; in each repo `cat rust-toolchain.toml` and `grep -rn "rust-toolchain@" .github/workflows`.

| Item | Value |
|---|---|
| Fleet pin | **`1.99.1`** (rustc/cargo 1.99.1 on the MacBook, Mac Studio and Dell) |
| Install | `rustup toolchain install 1.99.1 --profile minimal -c clippy -c rustfmt` |
| Exception | `heros/api`'s fmt **step** uses nightly (`.rustfmt.toml` uses `imports_granularity`, `group_imports`) with `RUSTFMT` pinned to the nightly binary |

Not yet following the pin (measured 2026-10-17):

| Repo | State |
|---|---|
| `pos/core` · `pos/terminal` · `heros/api` · `platform/services` · `platform/media` · `pos/livechat` | `channel = "stable"` |
| `parking` | pinned to a **different** number, `1.98.0` (install `1.98.0` as well until fixed) |
| `pos/agent-queue` | no toolchain file |
| CI | `@stable` in core/terminal/media; `@master` in `heros/api` |

## Flutter toolchain

measured: 2026-12-06 18:57 ICT. The owner, 2026-12-04: *"ให้มีอันเดียว"* · *"อัพเดทเป็น เวอร์ชั่น stable"*; 2026-12-06: *"อัพเดท flutter บน Dell เป็น 3.50.1"* · *"บันทึก FLEET.md ได้เลย"*.
Re-measure: `flutter --version` on each machine; on Dell `ssh Dell-server 'bash -lc "readlink -f ~/.local/bin/flutter; flutter --version | head -1"'`.

| Machine | Flutter | Where |
|---|---|---|
| MacBook | **3.50.1** stable (`ae9b586f34a`) | `~/develop/flutter`, the only copy (repo `CLAUDE.md` § Local traps) |
| Mac Studio | **3.50.1** stable (Dart 3.14.0), commit `ae9b586f34a`, the same as the MacBook. Upgraded 2026-12-06 20:52 ICT after bo-standard wave 4, as the owner ordered (*"After wave 4"*), with `git reset --hard 3.50.1` in the SDK, then `flutter --version` to fetch the engine | `~/develop/flutter`, the only copy |
| Dell | **3.50.1** stable (Dart 3.14.0) | `~/.local/bin/flutter` and `~/.local/bin/dart` are symlinks into a **GitHub runner tool cache**: `/data/actions-runners/actions-runner-org-ci-4/_work/_tool/flutter/stable-3.50.1-x64/flutter/bin/`. Until 2026-12-06 they pointed to `~/actions-runner-smart-farm-dev/_work/_tool/flutter/stable-3.44.0-x64` |
| legion-utd-1 | 3.47.1 | `D:\flutter` (see § Machines that carry the rules) |

🔴 **Dell's `flutter` breaks if that runner's tool cache is cleaned.** If you clear, re-register or remove `actions-runner-org-ci-4`, or prune `_work/_tool/flutter/`, first move both symlinks to another complete 3.50.1, or leave `stable-3.50.1-x64` in place. A worker on Dell that gets `flutter: No such file or directory` is hitting this. It is not a missing install.
- No new copy was installed: the 3.50.1 was already in ci-4's tool cache. Dell's runner tool caches (`/data/actions-runners/*/_work/_tool/flutter/`) hold 3.44.0 to 3.50.1, and only ci-4 has 3.50.1 (`ls -d /data/actions-runners/*/_work/_tool/flutter/*`, 2026-12-06).
- Installing a dedicated Dell copy outside the runner caches needs the owner's permission (§ 🖥 never install).

## Dell disk layout

measured: 2026-09-19, as recorded in `CLAUDE.md` § 💽 (owner 2026-09-19: *"Move actions-runner to /data"* · *"From now on, create worktrees in /data"* (`611d3cc`)).
Re-measure: `ssh Dell-server 'df -h /home /data'`.

| Item | Location |
|---|---|
| Worktree created on Dell | **`/data/yuth/worktrees/<slug>`** (exists, writable, no sudo needed) |
| `target/` kept across runs on purpose | `/data/yuth/target-<slug>` |
| GitHub runner `_work` | `/data/actions-runners/<runner>` (moved with sudo, symlinked back to `/home/yuth/<runner>`) |
| Old `tq train` crontab backup | `~/108mon/crontab.backup.20260915-tqtrain.txt` |

Sizes on 2026-09-19: `/home` nvme **1.8 TB** (100% full that day, 14 GB left); `/data` **6 TB** (3.7 TB free). `target/` 148 folders, **709 GB**; `scratch/` 275 GB; `worktrees/` 168 GB; runner `_work` ~300 GB. `/home/koey` (260 GB) belongs to another user, not the fleet.

## Sweeper and leftovers

measured: 2026-09-27/28 and 2026-10-11/14, as recorded in `CLAUDE.md` § 🧹 Clean up.
Re-measure: `docker ps -a --format '{{.Names}}\t{{.Status}}' | wc -l` and `docker system df` per machine.

| Item | State |
|---|---|
| `108-Ting-Ecosystem/scripts/fleet-sweep.sh` | Runs every 6 h on Mac Studio (LaunchAgent) and Lenovo (cron). Since PR 226 (2026-10-14) it also removes unlabelled running test containers up ≥48 h (see the rule for the full condition). |
| 2026-09-27 | Studio: 118 containers (5 running), 440 volumes, 63 GB dead. Dell: 991 images (57.7 GB unused), 206 dead volumes (41 GB). Deleted the same day on the owner's order. |
| 2026-09-28 | One review session's targets on Studio ~260 GB; one target 144 GB (`incremental` 84 + `deps` 60). |
| 2026-10-11 | Dell held 95 unlabelled test containers 2–17 days old, swap full. |

## Repo name aliases (redirects)

measured: as recorded in `CLAUDE.md` § Merged Branch Auto-Cleanup and § 🏷.
Re-measure: `gh api repos/<slug> --jq .full_name`.

| Old name | Resolves to |
|---|---|
| `108-Plaza/api-108jobs` | `jh-api` |
| `yuthstyle88/fast-work-new` | `jh-api-dev` |
| `yuthstyle88/108jobs-clean` | `108jobs-web-dev` |
| `yuthstyle88/108jobs-flutter` | `108heros-flutter-dev` |

Archived repos skipped by branch cleanup: `Notification-Platform` · `Loyalty-Platform`.
