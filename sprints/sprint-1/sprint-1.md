# Sprint 1: M1 basic flow (overview)

| | |
|---|---|
| **Goal** | The basic round flow runs on its own, and every player spawns in their own random spot, far from everyone else |
| **Scope** | Round states, spawn spots, loadout, sandbox lock, admin test commands. No bosses, items or full HUD |
| **Status** | ✅ **Accepted** by the game designer |
| **Started** | 2 December 2026 |
| **Finished** | 2 December 2026 |
| **Tested by** | Game designer (solo with bots on gm_construct and a second map, up to 8 players) |

**How this sprint ran:** a step is built (steps 1–3 by the lead, steps 4–5 and fixes by the designers) → the game designer tests it and reports results and changes → the lead records them in that step's file, fixes, and asks for a re-test → next step. When all steps pass, the game designer says "sprint 1 is accepted" and the lead delivers the sprint output below.

---

## Build steps (one file each)

Every step has its own file with its choices, tests, results and bugs.

| Step | What | File | Tests | Status |
|---|---|---|---|---|
| 1 | Skeleton: gamemode loads, settings file | [sprint-1-step-1-skeleton.md](sprint-1-step-1-skeleton.md) | A1–A3 | ✅ Built and tested |
| 2 | Round flow, test mode | [sprint-1-step-2-round-flow.md](sprint-1-step-2-round-flow.md) | B1–B11 | ✅ Built and tested |
| 3 | Spawn spots far apart + growing respawn | [sprint-1-step-3-spawns.md](sprint-1-step-3-spawns.md) | C1–C10 | ✅ Built and tested |
| 4 | Loadout + sandbox lock | [sprint-1-step-4-loadout-lock.md](sprint-1-step-4-loadout-lock.md) | D1–D11 | ✅ Built and tested |
| 5 | Last admin test commands (`gyb_start`, `gyb_end`) + AGENTS.md update | [sprint-1-step-5-admin-commands.md](sprint-1-step-5-admin-commands.md) | E1–E5 | ✅ Built and tested |

**Project:** `D:\GotYouBoss`. **GMod:** `D:\SteamLibrary\steamapps\common\GarrysMod`. The gamemode folder is linked (not copied) into `D:\SteamLibrary\steamapps\common\GarrysMod\garrysmod\gamemodes\gotyouboss`, so every change shows up in GMod directly. The link is for testing only: the release is a folder you drag into GMod yourself.

## Settings for this sprint (your choices)

| Setting | Value |
|---|---|
| Players | 2–8 |
| Prep | 30 s, **everyone invincible** |
| Fight (ACTIVE) | **20 min** |
| End pause | 10 s |
| Phase box | Removed. The phase shows on the timer (later sprint); for now in the console / `gyb_state` |
| Joining mid-round | Spectate until the next round |
| Only one player left | Round ends right away, that player wins, then Waiting |
| Respawn | **5 s, +2 s per death, max 20 s, resets every round** |
| Spot distance | 1/3 of the map's walkable size (relative, so big and small maps feel the same) |
| Loadout | Crowbar + pistol, **infinite spare pistol ammo** (still reload) |
| Lock during the round | Spawn menu, physgun, toolgun, noclip: everyone, admins too |

## Test setup

| Item | Value |
|---|---|
| GMod branch | (e.g. main / x86-64) |
| Test type | Solo with bots |
| Maps | `gm_construct`, `gm_flatgrass`, + 1 map without a navmesh |
| Number of bots | 3 |
| Fast testing | `gyb_testmode 1` (admin): 10 s prep / 60 s round / 5 s end. `gyb_testmode 0` back to normal |

**Result legend:** ✅ pass · ❌ fail · ⚠️ works with issues · ⏳ not run yet · ➖ skipped (say why in Notes)

## Changes to settings during testing

| Setting | Old | New | Why |
|---|---|---|---|
| Round length | 10 min | 20 min | Game designer's choice before the build |
| Respawn | 5 s fixed | 5 s, +2 s per death, max 20 s, resets each round | Dying should cost more the more often it happens |
| Pistol spare ammo | 36 | 150 → **infinite** (still reload) | Never run out while testing and fighting |
| Prep | No damage | Everyone invincible (bosses too, from M2) | Game designer's choice |

---

# Sprint output

*Filled in after your tests only. Last updated: 2 December 2026, final, after you accepted sprint 1.*

## 1. Status at a glance

| | |
|---|---|
| **Build progress** | 5 / 5 steps built and tested |
| **Tests** | 38 / 40 passed · 0 failed · 2 covered without a separate test (C8 no-navmesh map, E5 non-admin) |
| **Open bugs** | 0 (2 found in step 1, 4 risks found in the step 3 code review; all fixed) |
| **Blockers** | None |
| **Overall** | ✅ Sprint 1 accepted |

## 2. What was built

| Step | Result |
|---|---|
| 1 Skeleton | ✅ GotYouBoss shows up in GMod, loads on server and client without errors, and Sandbox still works. Settings are in `sh_config.lua` |
| 2 Round flow | ✅ Waiting → Prep → Fight → End loops on its own, everyone invincible in prep, joiners spectate, the last player left wins right away, `gyb_testmode` and `gyb_state` work. The phase box was built, then removed at your request |
| 3 Spawn spots | ✅ Every player gets their own random spot once per match, spread at 1/3 of the map's walkable size (only the largest connected part of the navmesh counts). You respawn at your spot after 5 s, +2 s per death, max 20 s, reset every match; prep deaths don't count. "Respawning in N" at the bottom-centre. `gyb_showspots` and `gyb_reroll` work |
| 4 Loadout + lock | ✅ Crowbar + pistol with infinite spare ammo at match start; you keep your inventory when you die; Q, C, physgun, toolgun, noclip and Sandbox spawning locked during prep and the fight (admins too); picking up weapons allowed; "Spawn menu locked during the match" notice; clean map every match. Built by the rules designer + UX/UI designer |
| 5 Admin commands | ✅ `gyb_start` (waiting / end pause) and `gyb_end` (draw), announced in chat; every `gyb_` command admin-only. AGENTS.md brought in line with what is built |

## 3. Test results per step

| Step | Passed | Failed | Not run |
|---|---|---|---|
| 1 Skeleton (A) | 3 | 0 | 0 |
| 2 Round flow (B) | 11 | 0 | 0 |
| 3 Spawns (C) | 9 | 0 | 0 (C8 ➖ covered) |
| 4 Loadout + lock (D) | 11 | 0 | 0 |
| 5 Admin commands (E) | 4 | 0 | 0 (E5 ➖ covered) |

## 4. Decisions made during this sprint

- Free-for-all, 2–8 players
- 30 s invincible prep → 20 min round → 10 s end
- Respawn 5 s, +2 s per death, max 20 s, resets every match
- Crowbar + pistol (150 spare ammo, later changed to infinite)
- Spawn spots far apart (1500 units, later changed to 1/3 of the map size)
- Sandbox tools locked during the round, admins included
- Built in 5 small steps, tested one by one, one file per step
- No phase box on screen; the phase will show on the round timer
- Joiners spectate until the next round
- Last player left wins right away (replaced the 30 s wait)
- `gyb_testmode` for short test timers
- Spot distance relative to the map size (1/3), not a fixed 1500 units
- Spots picked once per match; respawn countdown at the bottom-centre, automatic respawn, no spawn protection
- Keep your inventory when you die; pistol has infinite spare ammo (still reload)
- Context menu locked too; weapon pickups allowed; clean map every match
- Work split: the rules designer builds the rules code, the UX/UI designer the HUD code; the lead plans, reviews and guides tests
- Project and GMod moved to D: (C: and E: were full)

## 5. Moved to later sprints

| Item | Why |
|---|---|
| Prep/fight loop until 20:00 + scoreboard (every prep is a build phase; wood, toolgun, build near your boss) | You chose to keep sprint 1 as planned |
| Moving your boss (look + key) | Needs the bosses |
| 5 prep items at your spot + rare drops every ~5 min | Items sprint (M3) |
| Bosses (also invincible in prep) | Sprint 2 or later |
| Last-boss-left win, boss death rule, Showdown, winner at 20:00 | Need the bosses |
| Build/fight details: build menu, wood prop list, toolgun tools, prop limit | Build/fight sprint |
| HUD with enemy boss health and player names | Needs the bosses first |

## 6. Questions for you

| # | Question | Your answer |
|---|---|---|
| 1 | Which sprint is next: **bosses (M2)** or **the prep/fight loop + scoreboard**? | |
| 2 | The 5 prep items: now that you keep your inventory, do they come back on respawn, or only once per match (lead's suggestion)? | |
| 3 | First prep: 30 s or 1 min like the other preps? Invincible in every prep, or only the first? | |
| 4 | Scoreboard contents: boss health, kills, deaths, anything else? | |
| 5 | Boss rules before sprint 2: health, damage limit, walking speed, what it does when idle, which move key, what happens when your boss dies | |
| 6 | Anything you'd like done differently in how we work (small steps, designers building, lead reviewing)? | |

## 7. Sign-off

**Done when:** a round runs on its own from start to end and back, every player gets a separate spot far from the others, the lock works, and there are no Lua errors (A1–E5 all ✅, or ➖ with a reason).

| Sign-off | Name | Date | Decision |
|---|---|---|---|
| Lead (Claude) | Claude | 2026-12-02 | ✅ Recommend accept: all tests pass or covered, 0 open bugs |
| Game designer | Owner | 2026-12-02 | ✅ **Accepted** ("Sprint 1 is accepted") |
