# Sprint 4: boss guards (overview)

| | |
|---|---|
| **Goal** | Every boss is protected by 2 HL2 rebel guards that roam around it and come back after 2 minutes |
| **Scope** | Guards (spawn, roam near the boss, follow it, fight, respawn), a small HUD line for your guards. Not in it: Workshop items, rare drops |
| **Status** | ✅ **Accepted** by the game designer |
| **Started** | 3 December 2026 |
| **Finished** | 3 December 2026 |
| **Tested by** | Game designer (solo with bots) |

**How this sprint runs:** the lead asks the step's questions and lists its files → the owner says yes → the rules designer builds the rules code and the UX/UI designer builds the HUD code → the lead reviews → the owner tests (short checks) → next step. When all steps pass, the owner says "sprint 4 is accepted" and the lead delivers the sprint output below.

---

## Your choices for this sprint

| Topic | Choice |
|---|---|
| How many | **2 guards per boss**, every match |
| Type | **HL2 rebels** |
| Health | **100** |
| Weapon | **Random per guard**: SMG, shotgun or AR2 |
| Where | **Always close to the boss** (~300 units), **moving around it**, following it when you move your boss |
| Targets | **Players and NPCs only**, never bosses; never the owner, the owner's boss or the owner's things |
| Back after dying | **2 minutes** |
| Credit | Guard kills count for the owner on the scoreboard |
| Prep (lead) | Like everyone: can't deal or take damage in prep |
| Boss destroyed (lead) | Its guards stop coming back; the ones alive stay until they die |

## Build steps (proposed; one file each once approved)

| Step | What | Built by | Status |
|---|---|---|---|
| 1 | [**Guards:**](sprint-4-step-1-guards.md) 2 rebels per boss at match start, random weapon, 100 HP, roam within ~300 units of the boss and follow it, friendly to the owner, hostile to other players and NPCs, no damage in prep, back after 2 min, kills credited to the owner | Rules designer | ✅ Built and tested |
| 2 | [**HUD:**](sprint-4-step-2-guard-line.md) a small "Guards 2/2 · next in 1:12" line on your boss card (lead's proposal) | UX/UI designer | ✅ Built and tested |
| 3 | **Docs** | Lead | ✅ AGENTS.md matches what's built |
| 4 | [**Item cards on the left:**](sprint-4-step-4-item-cards.md) this prep's 5 cards in a column under your boss card, replacing the item strip (added 3 December) | UX/UI designer | 🧪 Ready to test |

---

# Sprint output

*Final, after you accepted sprint 4.*

## 1. Status at a glance

| | |
|---|---|
| **Build progress** | 3 / 3 steps done |
| **Tests** | 9 / 9 passed · 0 failed |
| **Open bugs** | 0 (1 found, fixed and retested) |
| **Overall** | ✅ Sprint 4 accepted |

## 2. What was built

| Step | Result |
|---|---|
| 1 Guards | ✅ 2 HL2 rebels per boss at match start: 100 health, random SMG / shotgun / AR2, roam within ~300 units and follow the boss, fight players and NPCs (never bosses or the owner's things), harmless in prep, back after 2 minutes while the boss lives, kills count for the owner |
| 2 Guard line | ✅ "Guards 2/2" on your boss card, with a countdown while one is returning |
| 3 Docs | ✅ AGENTS.md matches what was built |
| Extra | 5 new items every prep (unused ones carry over); the reveal shows only the 5 new cards |

## 3. Test results per step

| Step | Passed | Failed |
|---|---|---|
| 1 Guards (Q) | 6 | 0 |
| 2 Guard line (R) | 3 | 0 |

## 4. Decisions made during this sprint

- 2 rebels per boss, 100 health, random weapon, roam near the boss, back after 2 minutes
- Guards target players and NPCs only; their kills count for the owner
- Every prep gives 5 new items; unused ones stay until used
- Guard line on your boss card

## 5. Moved to later sprints

| Item | Why |
|---|---|
| Workshop item pool + menu to choose items and building props (M4) | Its own sprint |
| Rare drops (~every 5 min) | Its own sprint |
| Polish and release: final HUD pieces, remove the phase box, drag-in folder | M5 / M6 |
| Real checks with friends: N10, G3, G11, C8, E5, guards on a map without a navmesh | Playtest |

## 6. Questions for you

| # | Question | Your answer |
|---|---|---|
| 1 | Which sprint is next: **Workshop items + menu**, **rare drops**, or **polish/release**? | |

## 7. Sign-off

| Sign-off | Name | Date | Decision |
|---|---|---|---|
| Lead (Claude) | Claude | 2026-12-03 | ✅ Recommend accept |
| Game designer | Owner | 2026-12-03 | ✅ **Accepted** ("Sprint 4 is accepted") |
