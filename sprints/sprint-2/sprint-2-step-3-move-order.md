# Sprint 2 · Step 3: Move your boss (G)

Back to the overview: [sprint-2.md](sprint-2.md)

| | |
|---|---|
| **Goal** | Look at a spot, press G, and your boss walks there |
| **Files** | New: `sh_bossorder.lua`. Changed: `npc_gyb_boss.lua`, `sv_bosses.lua`, `sh_config.lua` (`BossKey`, `BossSpeedShare`, `BossOrderRate`, order texts), `init.lua`, `cl_init.lua` (rules designer); `cl_status.lua` notices (UX/UI designer) |
| **Tests** | H1–H7 |
| **Status** | ✅ Built and tested (H1–H7 all ✅) |
| **Built** | 3 December 2026 |
| **Tested** | 3 December 2026 |

**Result legend:** ✅ pass · ❌ fail · ⚠️ works with issues · ⏳ not run yet · ➖ skipped (say why in Notes)

## Your choices for this step

| Topic | Choice |
|---|---|
| Key | **G**, rebindable (a console command players can bind to any key) |
| When | Any time: prep and fight. Not while dead or spectating |
| Where | Anywhere on the map it can walk to; no distance limit |
| Cooldown | None |
| Speed | ~60 % of player walking speed |
| Arrived | Stays exactly where it was sent |
| Can't go there | Short notice "Your boss can't go there" (lead's choice: same bottom-centre status line as the "locked" notice) |
| Order accepted | Short notice "Your boss is on its way" (lead's choice, same place) |
| Respawn | Still near wherever your boss stands now (from step 2) |

## Files (proposed)

| Who | File | What |
|---|---|---|
| Rules designer | `npc_gyb_boss.lua` | Walking: follows a path over the navmesh at ~60 % player speed, then stands still; walks in a straight line if the map has no navmesh |
| Rules designer | NEW `sh_bossorder.lua` | The `gyb_boss_move` command: the client sends where you look; bound to G by default. Shared file so the key binding works on the client |
| Rules designer | `sv_bosses.lua` | Checks every order: only your own boss, you're alive and in the match, the spot is reachable on the navmesh, at most a few orders per second (anti-spam, not a gameplay cooldown) |
| Rules designer | `sh_config.lua` | `BossSpeedShare = 0.6` |
| Rules designer | `init.lua`, `cl_init.lua` | Load the new file |
| UX/UI designer | `cl_status.lua` | Show "Your boss is on its way" / "Your boss can't go there" in the status line |

## Tests

| # | Test | How | Expected | Result | Notes | Date |
|---|---|---|---|---|---|---|
| H1 | G moves your boss | Look at the floor somewhere, press G | "Your boss is on its way"; it walks there and stops | ✅ | Order accepted with notice; walks there and stops | 2026-12-03 |
| H2 | Slower than you | Walk next to it | It's clearly slower than you | ✅ | Clearly slower than the player | 2026-12-03 |
| H3 | Far away | Send it to the other side of the map | It finds a way there | ✅ | Finds its way across the map | 2026-12-03 |
| H4 | Can't go there | Aim at the sky, a roof or a wall | "Your boss can't go there"; it doesn't move | ✅ | "Your boss can't go there"; doesn't move | 2026-12-03 |
| H5 | Only yours | (Bots can't press G) check that only your boss moves | Enemy bosses never move | ✅ | Enemy bosses never move | 2026-12-03 |
| H6 | Not while dead | Die, press G while waiting to respawn | Nothing happens | ✅ | Nothing happens while dead | 2026-12-03 |
| H7 | Rebind | `gyb_boss_key h` (or `bind h gyb_boss_move`), press H | Works like G | ✅ | Rebinding works | 2026-12-03 |

## Notes

- The key is watched by the game itself (setting `gyb_boss_key`, default g), because Lua can't set GMod binds. It does nothing while chat, the console or any menu with a mouse cursor is open.
- The server works out where you look itself; the client only says "move".
- A boss that's walking when the match ends finishes its walk.

## Bugs found in this step

| # | Test | What went wrong | Severity | Status | Fix |
|---|---|---|---|---|---|
| — | | None yet | | | |
