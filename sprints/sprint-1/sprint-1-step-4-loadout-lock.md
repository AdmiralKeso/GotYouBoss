# Sprint 1 · Step 4: Loadout + sandbox lock

Back to the overview: [sprint-1.md](sprint-1.md)

| | |
|---|---|
| **Goal** | Everyone spawns with the same loadout, and Sandbox tools are locked during a round |
| **Files** | New: `sv_restrictions.lua`, `cl_restrictions.lua` (rules designer). Changed: `sv_round.lua` (map cleanup), `sh_config.lua` (`InfiniteAmmo`, `LockedText`, `LockedNoticeTime`), `init.lua`, `cl_init.lua` (rules designer); `cl_status.lua` locked notice (UX/UI designer) |
| **Tests** | D1–D7 |
| **Status** | ✅ Built and tested (D1–D11 all ✅) |
| **Built** | 2 December 2026 |
| **Tested** | 2 December 2026 |

**Result legend:** ✅ pass · ❌ fail · ⚠️ works with issues · ⏳ not run yet · ➖ skipped (say why in Notes)

## Your choices for this step

| Topic | Choice |
|---|---|
| Loadout | Crowbar + pistol with **infinite spare ammo** (you still reload the 18-round clip). Was: 150 spare ammo |
| Dying | **Keep your inventory:** respawn with the weapons and ammo you had. The loadout is only given at the start of a match |
| Locked during PREP/ACTIVE | Spawn menu, physgun, toolgun, noclip: everyone, admins too |
| Context menu (hold C) | **Locked too** during prep and the fight |
| Picking up weapons | **Allowed** (physgun and toolgun stay blocked) |
| Locked feedback | **"Spawn menu locked during the match"** at the bottom-centre for 2 s (status line #9, UX/UI designer) |
| Cleanup | **The map is cleaned at the start of every new match** |
| Who builds | Rules code: rules designer. The locked-feedback text: UX/UI designer |

## Tests

| # | Test | How | Expected | Result | Notes | Date |
|---|---|---|---|---|---|---|
| D1 | Loadout | Start a match | Crowbar + pistol, nothing else | ✅ | Only crowbar + pistol at match start | 2026-12-02 |
| D11 | Infinite pistol ammo | Empty several clips | You keep reloading; spare ammo never runs out | ✅ | Kept reloading, never ran out | 2026-12-02 |
| D8 | Keep inventory | Shoot some ammo, `kill`, respawn | Same weapons, same ammo as when you died | ✅ | Same weapons and same clip ammo after `kill` | 2026-12-02 |
| D2 | Spawn menu locked | Press Q during PREP/ACTIVE | Doesn't open | ✅ | Q doesn't open during prep/fight; locked text shows | 2026-12-02 |
| D3 | Physgun/toolgun locked | Try to use or get them | Not available | ✅ | No physgun or toolgun | 2026-12-02 |
| D4 | Noclip locked | Press V | Doesn't work | ✅ | V does nothing | 2026-12-02 |
| D5 | Admins locked too | Repeat D2–D4 as admin | Also locked | ✅ | Tested as the host, who is an admin: also locked | 2026-12-02 |
| D6 | Unlocked in WAITING | Repeat D2 while alone on the server | Spawn menu works | ✅ | Alone in WAITING: Q opens, props spawn freely, no console output (as expected). Step 4 loaded (`gyb_state`: WAITING) | 2026-12-02 |
| D9 | Context menu locked | Hold C during PREP/ACTIVE | Doesn't open | ✅ | C doesn't open; locked text shows | 2026-12-02 |
| D10 | Clean map each match | Spawn props while alone (WAITING), then add a bot | Props are gone when prep starts | ✅ | Props spawned in WAITING are gone when prep starts | 2026-12-02 |
| D7 | Joining mid-round | A player joins during ACTIVE | Spectates, plays from the next round | ✅ | Bot added during the fight spectates | 2026-12-02 |

## Bugs found in this step

| # | Test | What went wrong | Severity | Status | Fix |
|---|---|---|---|---|---|
| — | | None yet | | | |
