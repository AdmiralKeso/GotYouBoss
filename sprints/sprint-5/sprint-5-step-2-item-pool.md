# Sprint 5 · Step 2: Item pool

Back to the overview: [sprint-5.md](sprint-5.md)

| | |
|---|---|
| **Goal** | Installed Workshop weapons, entities and vehicles are found, and your on/off and rarity choices are saved |
| **Files** | Rules designer: NEW `sv_itempool.lua`, `sh_items.lua`, `sv_items.lua` (deal only items that are on), `sv_commands.lua` (`gyb_pool`, `gyb_pool_set`, `gyb_rebuild_items`), `sh_config.lua`, `init.lua`, `cl_init.lua` |
| **Tests** | S1–S4 |
| **Status** | ✅ Built and tested (S1–S4 ✅) |
| **Built** | yes |
| **Tested** | yes |

**Result legend:** ✅ pass · ❌ fail · ⚠️ works with issues · ⏳ not run yet · ➖ skipped (say why in Notes)

## How it works

- After the map loads, the server collects Workshop weapons, entities and vehicles. Admin-only and broken ones are skipped (with a console line).
- Found Workshop items are **off** until switched on; they start as **Common**. Base items stay **on**.
- Your choices are saved on the server (survive restarts).
- Only items that are **on** are dealt. Fewer than 5 on → players get fewer cards.
- Until the menu (step 3) exists, test commands do it: `gyb_pool [search]` lists items, `gyb_pool_set <id> on|off|common|rare|epic|legendary` changes one.
- Vehicles are found and listed now, but can only be switched on after step 5.

## Tests (short)

| # | Test | Expected | Result | Notes | Date |
|---|---|---|---|---|---|
| S1 | Find Workshop items | With addons installed, `gyb_pool` lists them as OFF | ✅ | Passed (owner: works) | 2026-12-03 |
| S2 | Switch on | Switch one Workshop weapon on; it can appear in a prep (`gyb_giveitem <id>`) and TAKE works | ✅ | Passed (owner: works) | 2026-12-03 |
| S3 | Saved | Restart the map; your choices are still there | ✅ | Passed (owner: works) | 2026-12-03 |
| S4 | Nothing breaks | Without addons: base items work as before, no errors | ✅ | Passed (owner: works) | 2026-12-03 |

## Notes

- Garry's Mod's own extra weapons, entities and vehicles are found too (off until switched on), so most of this can be tested without any addon.
- Choices are saved in `data/gotyouboss/pool.json`.

## Bugs found in this step

| # | Test | What went wrong | Severity | Status | Fix |
|---|---|---|---|---|---|
| — | | None yet | | | |
