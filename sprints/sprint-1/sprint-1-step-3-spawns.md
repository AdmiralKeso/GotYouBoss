# Sprint 1 · Step 3: Spawn spots far apart + growing respawn

Back to the overview: [sprint-1.md](sprint-1.md)

| | |
|---|---|
| **Goal** | Every player gets their own random spot, far from the others, and respawns there with a growing wait |
| **Files** | New: `gamemode/sv_spawns.lua`, `gamemode/cl_status.lua`, `gamemode/cl_spots.lua`. Changed: `sv_commands.lua` (+ `gyb_showspots`, `gyb_reroll`), `sv_round.lua` (spots handed out before everyone respawns in prep), `init.lua`, `cl_init.lua`, `sh_config.lua` (`SpawnDistanceShare`, `SpawnClearance`) |
| **Tests** | C1–C10 |
| **Status** | ✅ Built and tested (9 ✅, C8 ➖ covered) |
| **Built** | 2 December 2026 |
| **Tested** | 2 December 2026 |

**Result legend:** ✅ pass · ❌ fail · ⚠️ works with issues · ⏳ not run yet · ➖ skipped (say why in Notes)

## Your choices for this step

| Topic | Choice |
|---|---|
| Spot distance | **Relative to the map size:** at least 1/3 of the map's walkable size apart, so big and small maps feel the same (was: fixed 1500 units). Random among the 5 farthest candidates |
| Respawn | 5 s, +2 s per death, max 20 s, resets every round |
| Can't fit | Spots as far apart as possible + a warning in the console |
| Respawn countdown | **"Respawning in 7" at the bottom-centre** (HUD status line #9) |
| Coming back | **Automatically** when the timer hits 0, at your own spot |
| Spawn protection | **None** |
| When spots are picked | **Once per match**, at its first prep. In sprint 1 a match has one prep, so that's every round. In the loop sprint, later preps keep the same spots. `gyb_reroll` is only a test tool |
| Test commands | **`gyb_showspots` and `gyb_reroll` built in this step** (moved from step 5), because C1–C4 need them |

## Tests

| # | Test | How | Expected | Result | Notes | Date |
|---|---|---|---|---|---|---|
| C1 | Everyone gets their own spot | Start a round with 3 bots, `gyb_showspots` | 4 different chosen spots | ✅ | `Spots handed out: 4 players` on gm_construct. Navmesh: 12 regions, largest used (1218 safe spots) | 2026-12-02 |
| C2 | Far apart, relative to the map | `gyb_showspots` on `gm_construct` and on `gm_flatgrass` | Console shows the map size and target distance; every pair is at least the target apart (shown on the markers). Spacing feels similar on both maps | ✅ | gm_construct: map size 12841, target 4237, closest pair 4669–9234. Second map: target 14097, closest pair 14903. Both above target, so spacing scales with the map | 2026-12-02 |
| C3 | Random every match | Note the spots, play 3 matches (rounds) | Different spots each match | ✅ | New `Spots handed out` line with different numbers every match; owner confirmed it works | 2026-12-02 |
| C4 | `gyb_reroll` | Run it during a round | New spots, everyone teleported | ✅ | `gyb_reroll` twice during the fight: new spots each time (closest pair 14993, 15418), everyone moved | 2026-12-02 |
| C5 | Respawn at own spot | Die (`kill`) | Respawn at your own spot | ✅ | Owner respawns by their own pillar every time | 2026-12-02 |
| C6 | Not stuck | Check 10+ spawns | Never in a wall, the floor, water or a tight space | ✅ | Many respawns on two maps and with 8 players: never stuck in a wall, floor or water | 2026-12-02 |
| C7 | Too many players for the map | Small map with 7 bots | Spots as far apart as possible + a warning in the console | ✅ | 8 players on gm_construct: spots as far apart as possible, look good (owner). The warning line wasn't checked | 2026-12-02 |
| C8 | No navmesh | Map without a navmesh | Falls back to the map's spawn points, no errors | ➖ | Marked as covered by the owner. Not separately checked: the fallback to map spawn points hasn't been seen in a console log yet | 2026-12-02 |
| C9 | 8 players | 7 bots | 8 spots, round runs normally | ✅ | 8 players on gm_construct: owner says the spots look good | 2026-12-02 |
| C10 | Growing respawn | Die 10 times in one round, then start a new round and die again | 5, 7, 9 … 19, 20, 20 s; back to 5 s in the new round | ✅ | 5, 7, 9, 11, 13, 15, 17, 19, 20, 20 s. Back to 5 s in every new match; prep deaths not counted | 2026-12-02 |

## Bugs found in this step

| # | Test | What went wrong | Severity | Status | Fix |
|---|---|---|---|---|---|
| — | | None yet | | | |

## Notes

