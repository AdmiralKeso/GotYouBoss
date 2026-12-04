# Sprint 3: build/fight cycle (overview)

| | |
|---|---|
| **Goal** | A match is a real loop: build in prep, fight, build again … until 20:00, then a scoreboard |
| **Scope** | Prep/fight loop, building (build menu, wood props, toolgun, physgun for your own props), prop health, 5 first-prep items from a base-game list, scoreboard. Not in it: Workshop item pool, rare drops, boss guards |
| **Status** | ✅ **Accepted** by the game designer |
| **Started** | 3 December 2026 |
| **Finished** | 3 December 2026 |
| **Tested by** | Game designer (solo with bots on gm_construct) |

**How this sprint runs:** the lead asks the step's questions and lists its files → the owner says yes → the rules designer builds the rules code and the UX/UI designer builds the HUD code → the lead reviews → the owner tests → next step. When all steps pass, the owner says "sprint 3 is accepted" and the lead delivers the sprint output below.

---

## Your choices for this sprint

| Topic | Choice |
|---|---|
| Rhythm | Prep 1 min → fight 2 min → prep 1 min → … until 20:00; the last fight runs to the end |
| First prep | 1 min, like every prep |
| Invincible | In every prep: players, bosses and props |
| Spots and bosses | Picked and spawned once per match (at the first prep), kept for every later prep |
| Building | Only in prep, only within ~500 units of your own boss; builds stay when your boss moves; cleared at the next match |
| Getting props | A small build menu in prep with only the allowed props |
| First-prep items | 5 per player, first prep only, **completely random** from all kinds (weapons, rockets, cannons, turrets, NPCs, placeable entities). Placed from an **Items** sub-menu of the build menu. Base-game list now; Workshop items later |
| Item rarity | Common, Rare, Epic, Legendary at 50 / 30 / 15 / 5 % per item |
| Item reveal | At the start of the first prep your 5 items pop up one by one in a row, **about 5 s** (owner) |
| After the reveal | Items stay in the Items sub-menu and in a small HUD strip until used |
| Using an item | Single use: it vanishes from the menu and the strip once used |
| Placing | You choose the spot: a transparent, invincible, no-collision ghost of the model follows your aim; confirm to place, cancel to keep it. Wood props work the same way |
| Build menu layout | **Wireframe first** by the UX/UI designer, then your accept/decline |
| Props | ~10 HL2 wood props, max **50** per player, 200 health each. **Physics props, never frozen** (fall, pushed around); destructible in fights |
| Tools | Physgun for your own props only; toolgun: Weld, No-collide, Remover (own props only) |
| Scoreboard | Centre, whole end pause, winner on top. Per player: boss health % (or when it died), kills, deaths, bosses destroyed, damage dealt to bosses |

## Build steps (proposed; one file each once approved)

| Step | What | Built by | Status |
|---|---|---|---|
| 1 | [**The loop:**](sprint-3-step-1-loop.md) prep 1 min ↔ fight 2 min until 20:00, invincible in every prep, spots and bosses once per match, phase box follows the loop; short times in test mode | Rules designer (+ UX/UI designer for the phase box text) | ✅ Built and tested |
| 2 | [**Build menu + props:**](sprint-3-step-2-build-menu.md) the menu in prep (after the wireframe is accepted), the wood prop list, placing within ~500 units of your boss, max 20, props belong to you | Rules designer (server) + UX/UI designer (the menu) | ✅ Built and tested |
| 2b | [**First-prep items:**](sprint-3-step-2b-items.md) 5 completely random items per player (base-game list) with rarity tiers, the one-by-one reveal, the HUD strip and the Items sub-menu; placing or taking them | Rules designer (server) + UX/UI designer (the sub-menu) | ✅ Built and tested |
| 3 | [**Tools:**](sprint-3-step-3-tools.md) physgun for your own props, toolgun with Weld / No-collide / Remover in prep only | Rules designer + UX/UI designer (tool picker) | ✅ Built and tested |
| 4 | [**Prop health:**](sprint-3-step-4-prop-health.md) 200 each, destructible in fights only, invincible in prep, cleared at the next match | Rules designer | ✅ Built and tested |
| 5 | [**Scoreboard:**](sprint-3-step-5-scoreboard.md) stats tracking (kills, deaths, bosses destroyed, boss damage, death time) + the centre panel in the end pause | Rules designer (stats) + UX/UI designer (panel) | ✅ Built and tested |
| 6 | **Docs only** (owner: the existing test commands were enough; no new ones) | Lead | ✅ Done: AGENTS.md matches what's built |

---

# Sprint output

*Final, after you accepted sprint 3 on 3 December 2026.*

## 1. Status at a glance

| | |
|---|---|
| **Build progress** | 7 / 7 steps done (step 6 docs only) |
| **Tests** | 53 passed · 1 covered (N10: tools on another player's props) · 0 failed |
| **Bugs** | 0 open · 8 found and fixed (BLOCKED too often, second crate blocked, crates jumping, slopes, retry wait, rebel in the ground, weapon firing while placing, 7-item cap) |
| **Blockers** | None |
| **Overall** | ✅ Sprint 3 accepted |

## 2. What was built

| Step | Result |
|---|---|
| 1 The loop | ✅ Prep 1 min ↔ fight 2 min until 20:00, the last fight runs to the end; invincible in every prep; only the first prep sets up the match; phase box shows phase + match time |
| 2 Build menu + wood | ✅ Hold Q in prep: WOOD tab with 10 HL2 wood props, ghost placement (Shift + wheel rotates, follows slopes), max 50 per player, within 500 units of your boss, physics props (not frozen), easier placing (2-unit overlap, floor ignored) |
| 2b First-prep items | ✅ 5 different random items per match (Common / Rare / Epic / Legendary at 50/30/15/5, coloured green / blue / purple / gold), ~5 s card reveal (left click skips / hides), ITEMS tab with TAKE / PLACE, single use, item strip, friendly turrets and a rebel guard that also attack enemy bosses, Legendary chat line, Workshop-ready item system, no item cap |
| 3 Tools | ✅ Physgun and toolgun in prep only; own props and items only; no freezing; WELD / NO-COLLIDE / REMOVER buttons in the build menu |
| 4 Prop health | ✅ 200 per wood prop, damage only in fights, splinters when destroyed, frees a slot |
| 5 Scoreboard | ✅ End-pause scoreboard: winner + reason, boss health or "out at m:ss" or LEFT, kills, deaths, bosses destroyed, boss damage |
| 6 Docs | ✅ AGENTS.md matches what was built |

## 3. Test results per step

| Step | Passed | Failed | Covered |
|---|---|---|---|
| 1 Loop (K) | 9 | 0 | 0 |
| 2 Build menu (L) | 10 | 0 | 0 |
| 2b Items (M) | 10 | 0 | 0 |
| 3 Tools (N) | 9 | 0 | 1 |
| 4 Prop health (O) | 7 | 0 | 0 |
| 5 Scoreboard (P) | 8 | 0 | 0 |

## 4. Decisions made during this sprint

- Every prep (first too) 1 min, fight 2 min, until 20:00; invincible in every prep
- Build menu (hold Q) with WOOD / ITEMS tabs and a tool picker; ghost placement with Shift + wheel; follows slopes
- 10 wood props, max 50 per player, 200 health, physics (never frozen), small overlaps allowed
- 5 first-prep items: completely random, never twice, one of everything, rarity colours green / blue / purple / gold, ~5 s reveal with left-click skip, single use, no item cap
- Item turrets and rebels fight for you, also against enemy bosses, never in prep
- SMG ammo pack instead of pistol ammo; Legendary turret same as Epic for now
- Item system Workshop-ready; later a menu to choose which items and building props can be used
- Scoreboard contents and order; phase box always shown until release
- Short test instructions from now on

## 5. Moved to later sprints

| Item | Why |
|---|---|
| Rare drops (~every 5 min) | Not part of this sprint |
| Workshop item pool + menu to choose items and building props (M4) | Its own sprint |
| Boss guards (2 HL2 rebels per boss, back after 2 min) | Its own sprint |
| Removing the temporary phase box; drag-in release folder (M6) | Release |
| Real checks with friends: N10, G3, G11, C8, E5 | Playtest |

## 6. Questions for you

| # | Question | Your answer |
|---|---|---|
| 1 | Which sprint is next: **Workshop items + item/prop menu (M4)**, **boss guards**, **rare drops**, or **polish/release**? | |

## 7. Sign-off

| Sign-off | Name | Date | Decision |
|---|---|---|---|
| Lead (Claude) | Claude | 2026-12-03 | ✅ Recommend accept: all tests pass or covered, 0 open bugs |
| Game designer | Owner | 2026-12-03 | ✅ **Accepted** ("Sprint 3 is accepted") |
