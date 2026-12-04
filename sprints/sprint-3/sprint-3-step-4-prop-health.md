# Sprint 3 · Step 4: Prop health

Back to the overview: [sprint-3.md](sprint-3.md)

| | |
|---|---|
| **Goal** | Wood props can be destroyed in fights, but never in prep |
| **Files** | Rules designer: `sv_build.lua` (prop health), `sh_config.lua` (`BuildPropHealth`), `init.lua`, `cl_init.lua` |
| **Tests** | O1–O7 |
| **Status** | ✅ Built and tested (O1–O7 all ✅) |
| **Built** | 3 December 2026 |
| **Tested** | 3 December 2026 |

**Result legend:** ✅ pass · ❌ fail · ⚠️ works with issues · ⏳ not run yet · ➖ skipped (say why in Notes)

## Your choices for this step

| Topic | Choice |
|---|---|
| Health | **200** for every wood prop (`BuildPropHealth`) |
| When | Damage **only in fights**; in prep props can't be hurt |
| Breaking | **Lead's choice:** at 0 health the prop breaks apart like normal HL2 wood (splinters), then it's gone |
| Your slot | A destroyed prop frees a slot again (e.g. 12 / 50 → 11 / 50) |
| Who can break it | Anyone, the owner too (no special rule) |
| Items | Turrets, chargers etc. keep their normal HL2 behaviour (only wood gets the 200 health) |
| Cleared | At the next match |

## Tests

| # | Test | How | Expected | Result | Notes | Date |
|---|---|---|---|---|---|---|
| O1 | Safe in prep | Shoot and grenade your crate in prep | Nothing breaks | ✅ | Passed (owner) | 2026-12-03 |
| O2 | Breaks in fight | Shoot a crate in the fight | It breaks after enough damage (~200) | ✅ | Passed (owner) | 2026-12-03 |
| O3 | About 200 | Count pistol hits (~12 damage each) | Breaks after ~17 pistol hits | ✅ | Passed (owner) | 2026-12-03 |
| O4 | Explosions | Grenade or RPG near crates in the fight | Close crates break | ✅ | Passed (owner) | 2026-12-03 |
| O5 | Slot freed | Break one of your crates | Counter goes down by 1 | ✅ | Passed (owner) | 2026-12-03 |
| O6 | Every wood prop | Try a fence, door, barricade | All break at 200 | ✅ | Passed (owner) | 2026-12-03 |
| O7 | New match | Next match | All props gone, counters 0 | ✅ | Passed (owner) | 2026-12-03 |

## Notes

- In fights, hard impacts (a prop falling or slamming into something) also count as damage.
- Breaking plays a wood-break sound and splinters; models without splinter pieces just vanish.

## Bugs found in this step

| # | Test | What went wrong | Severity | Status | Fix |
|---|---|---|---|---|---|
| — | | None yet | | | |
