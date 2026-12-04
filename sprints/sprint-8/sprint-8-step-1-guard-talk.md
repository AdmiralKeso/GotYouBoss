# Sprint 8 · Step 1: Talking to your guards

Back to the overview: [sprint-8.md](sprint-8.md)

| | |
|---|---|
| **Goal** | E on your guard starts a short conversation with orders |
| **Files** | Rules designer: NEW `sv_guardorders.lua`, `sv_guards.lua`, `sh_items.lua`, `sv_items.lua`, `sh_config.lua`, `init.lua`, `cl_init.lua`. UX/UI designer: NEW `cl_guards.lua` (dialog menu, area picker, speech text), `cl_bosshud.lua` (guard line) |
| **Tests** | T1–T7 |
| **Status** | ✅ Built and tested |
| **Built** | 4 December 2026 |
| **Tested** | 4 December 2026 |

**Result legend:** ✅ pass · ❌ fail · ⚠️ works with issues · ⏳ not run yet · ➖ skipped (say why in Notes)

## Your choices

| Topic | Choice |
|---|---|
| Talking (owner) | **E on your guard**: it says **"How you doing?"** with text and an HL2 rebel voice, and a small menu shows your answers |
| Answers (owner) | **"Follow me"**, **"Can you guard this area?"**, **"Stay close to the boss"**, **"Nevermind"** |
| Who (owner) | Each order goes to **that one guard** |
| Choosing the area (owner) | **Look at a spot**, a circle shows the area, **left click** confirms |
| Rebel guard card (owner) | Using it gives you **an extra boss guard**: it appears where you place it, goes to your boss, patrols and follows it, counts on your guard line, talks and takes orders. **Gone for good** when it dies |
| After death (owner) | A returned guard **stays close to the boss** until ordered again |

## Lead's proposals (change any)

| Topic | Proposal |
|---|---|
| Replies | "Right behind you." / "I'll hold it." / "Back to the boss." with matching voices |
| Follow me | Follows you anywhere until a new order; if you die it goes back to the boss |
| Rebel card guard | Random SMG, shotgun or AR2; like your boss guards it fights players and NPCs, so it **no longer attacks enemy bosses** |
| Area | About 300 units around the spot, anywhere it can walk to; right click cancels |
| When | Prep and fight; only your own guards; they still shoot enemies as now |
| Boss destroyed | Guards that are still alive keep obeying |

## Tests (short)

| # | Test | Expected | Result | Notes | Date |
|---|---|---|---|---|---|
| T1 | Talk | E on your guard: "How you doing?", voice and menu; not on the bot's guards | ✅ | Passed (owner: all works) | 2026-12-04 |
| T2 | Follow | "Follow me": only that guard follows you | ✅ | Passed (owner: all works) | 2026-12-04 |
| T3 | Area | "Guard this area": pick a spot; it goes there and patrols | ✅ | Passed (owner: all works) | 2026-12-04 |
| T4 | Boss | "Stay close to the boss": it goes back | ✅ | Passed (owner: all works) | 2026-12-04 |
| T5 | Nevermind | The menu closes and the order doesn't change | ✅ | Passed (owner: all works) | 2026-12-04 |
| T6 | Death | A returned guard stays by the boss | ✅ | Passed (owner: all works) | 2026-12-04 |
| T7 | Rebel card | A placed Rebel guard walks to your boss, shows on the guard line, takes orders and doesn't return after dying | ✅ | Passed (owner: all works) | 2026-12-04 |

## Bugs found in this step

| # | Test | What went wrong | Severity | Status | Fix |
|---|---|---|---|---|---|
| — | | None yet | | | |
