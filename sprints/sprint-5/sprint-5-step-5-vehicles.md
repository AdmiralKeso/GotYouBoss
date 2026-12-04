# Sprint 5 · Step 5: Vehicles as items

Back to the overview: [sprint-5.md](sprint-5.md)

| | |
|---|---|
| **Goal** | Vehicles can be item cards: place one near your boss and drive it |
| **Files** | Rules designer: NEW `sv_vehicles.lua`, `sv_items.lua`, `sv_itempool.lua` (unlock vehicles), `init.lua`, `cl_init.lua` |
| **Tests** | V1–V4 |
| **Status** | ⏳ Waiting for approval to build |
| **Built** | — |
| **Tested** | — |

**Result legend:** ✅ pass · ❌ fail · ⚠️ works with issues · ⏳ not run yet · ➖ skipped (say why in Notes)

## How it works

| Topic | Choice |
|---|---|
| Getting | Switch a vehicle on in F4; it can then be dealt as a card |
| Placing | In prep, with the ghost, near your boss |
| Driving | **Only the owner** can get in |
| Prep | Can't hurt anyone or be hurt |
| Fight | Can run enemy players and NPCs over; kills count for you |
| Bosses (lead) | Running into a boss follows the normal boss damage rules (200/s, never your own) |
| Match end | Removed |

Garry's Mod's own jeep and airboat are found by the scan, so this can be tested without addons.

## Tests (short)

| # | Test | Expected | Result | Notes | Date |
|---|---|---|---|---|---|
| V1 | Switch on + place | F4: switch the jeep on; `gyb_giveitem <id>`; place it in prep | ⏳ | | |
| V2 | Only you | Get in with E; a bot can't use it | ⏳ | | |
| V3 | Prep harmless | Drive into a bot in prep: no damage | ⏳ | | |
| V4 | Fight | Run a bot over in the fight: it takes damage; the kill counts for you | ⏳ | | |

## Bugs found in this step

| # | Test | What went wrong | Severity | Status | Fix |
|---|---|---|---|---|---|
| — | | None yet | | | |
