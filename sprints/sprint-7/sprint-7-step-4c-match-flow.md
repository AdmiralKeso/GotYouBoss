# Sprint 7 · Step 4c: New match flow (build and fight mode)

Back to the overview: [sprint-7.md](sprint-7.md)

| | |
|---|---|
| **Goal** | One 3 min base-building prep, one 20 min fight, and you can keep building during the fight by switching to build mode |
| **Files** | Rules designer: `sh_config.lua`, `sv_round.lua`, `sv_build.lua`, `sv_buildings.lua`, `sv_tools.lua`, `sv_items.lua`, `sv_restrictions.lua`, `sv_money.lua`, `sv_meth.lua`, `sv_objectives.lua`, NEW `sv_mode.lua`, `init.lua`, `cl_init.lua`. UX/UI designer: NEW `cl_mode.lua` (the button), `cl_buildmenu.lua`, `cl_buildghost.lua`, `cl_topdown.lua`, `cl_phasebox.lua`, `cl_objectives.lua` |
| **Tests** | F1–F6 |
| **Status** | ✅ Built and tested |
| **Built** | 4 December 2026 |
| **Tested** | 4 December 2026 |

**Result legend:** ✅ pass · ❌ fail · ⚠️ works with issues · ⏳ not run yet · ➖ skipped (say why in Notes)

## Your choices

| Topic | Choice |
|---|---|
| Match (owner) | **3 min prep**, then **one 20 min fight**, then the scoreboard (about 23 min). No more loop. The last boss standing still ends it early |
| Every 5 min of the fight (owner) | **$100 salary and dealers move** (at 5, 10 and 15 min) |
| Item cards (owner) | **5 cards at the start of the match only**; more cards are bought in the shop |
| Building in the fight (owner) | Yes, in **build mode** |
| Switching (owner) | A button in the **upper left** shows the mode; **B** switches (also clickable when the cursor is out) |
| Wood repair (owner) | Removing and re-placing damaged wood in the fight is allowed and gives full health |
| Card column (owner) | The cards vanish about **7 s** after they've been shown; the box under them is removed |
| Build mode in the fight (owner) | **Vulnerable, no weapons** |

## Lead's proposals (change any)

| Topic | Proposal |
|---|---|
| Prep | Works as now: everyone invincible and always able to build; B does nothing |
| Fight start | Everyone starts in fight mode; after respawning you are in fight mode |
| What build mode gives | Build menu (Q), wood, buildings and items, removing (R), physgun on your own things, top-down (V) |
| Physgun in the fight | A prop you are moving can't be used to crush or hurt anyone |
| "Survive a fight" objective | Becomes **survive 5 minutes** in the fight without dying |
| Test mode | Prep 10 s, fight 2 min, salary / dealers every 30 s |

## Tests (short)

| # | Test | Expected | Result | Notes | Date |
|---|---|---|---|---|---|
| F1 | Timing | One prep, then one long fight, then the scoreboard | ✅ | Passed (owner: all works) | 2026-12-04 |
| F2 | Switching | In the fight B (and the button) switches mode; the button shows it | ✅ | Passed (owner: all works) | 2026-12-04 |
| F3 | Build mode | You can build and remove; you can't shoot; you can still die | ✅ | Passed (owner: all works) | 2026-12-04 |
| F4 | Fight mode | Weapons work; building tools are off | ✅ | Passed (owner: all works) | 2026-12-04 |
| F5 | Every 5 min | $100 and dealers move; no new cards after the start | ✅ | Passed (owner: all works) | 2026-12-04 |
| F6 | Physgun | Swinging your prop at the bot doesn't hurt it | ✅ | Passed (owner: all works) | 2026-12-04 |
| F7 | Cards | The cards vanish about 7 s after the reveal; no box under them | ✅ | Passed (owner: all works) | 2026-12-04 |

## Bugs found in this step

| # | Test | What went wrong | Severity | Status | Fix |
|---|---|---|---|---|---|
| — | | None yet | | | |
