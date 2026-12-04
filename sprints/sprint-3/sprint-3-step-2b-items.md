# Sprint 3 · Step 2b: First-prep items

Back to the overview: [sprint-3.md](sprint-3.md)

| | |
|---|---|
| **Goal** | In the first prep every player gets 5 random items with a rarity, sees them pop up, and uses them from the ITEMS tab |
| **Files** | Rules designer: NEW `sh_items.lua` (item list), NEW `sv_items.lua` (rolls, using items, friendly turrets/NPCs), `sh_config.lua` (`ItemCount`, `ItemRarityChances`), `sv_commands.lua` (`gyb_giveitem`, `gyb_rollitems`), `init.lua`, `cl_init.lua`. UX/UI designer: NEW `cl_items.lua` (reveal + strip), `cl_buildmenu.lua` (ITEMS tab), `cl_buildghost.lua` (placing items) |
| **Tests** | M1–M10 |
| **Status** | ✅ Built and tested (M1–M10 all ✅) |
| **Built** | 3 December 2026 |
| **Tested** | 3 December 2026 |

**Result legend:** ✅ pass · ❌ fail · ⚠️ works with issues · ⏳ not run yet · ➖ skipped (say why in Notes)

## Already decided

| Topic | Choice |
|---|---|
| How many | 5 per player, **first prep only** (once per match) |
| Which | **Completely random, but never the same item twice** (owner) |
| Rarity | Common / Rare / Epic / Legendary at **50 / 30 / 15 / 5 %** per item. Shown as **coloured boxes: green / blue / purple / gold**, with the tier word (owner) |
| Reveal | **About 5 s** card reveal at the start of the first prep (owner, changed from 2 s). **Left click** shows all cards at once; **left click again** makes them vanish into the strip (design: `design/hud/build-menu.md` v2.2) |
| Using | From the **ITEMS** tab; **single use**, vanishes when used. Weapons are taken straight away (already have it → its ammo); everything else is placed with the ghost |
| Strip | Small strip of your remaining items under your boss card, **prep only** |
| Legendary | A chat line for everyone, e.g. "Mika got a LEGENDARY …" |
| Source | **Base-game list now**; Workshop items in a later sprint |

## Base-game item list (accepted by the owner, 2026-12-03)

Each roll: first the tier (50/30/15/5), then a random item from that tier.

| Tier | Items |
|---|---|
| **Common** | SMG ammo pack (owner: replaces the pistol ammo pack, which was useless with infinite pistol ammo), SMG, Shotgun, Health kit, Suit battery, Grenade |
| **Rare** | .357 Magnum, Crossbow, Pulse rifle (AR2), SLAM mine, Health charger (wall) |
| **Epic** | RPG launcher, Floor turret (shoots everyone but you), Suit charger, Ammo crate |
| **Legendary** | Rebel guard (fights for you), Combine floor turret, RPG + 6 rockets |

Notes:
- **Turrets and NPCs** from items are friendly to their owner and attack everyone else, **enemy bosses included** (owner). In prep they can't deal or take damage (lead, following "invincible in prep").
- **Cannons and cars** need Workshop content; they come with the Workshop item sprint.
- The Legendary Combine turret is the same turret as the Epic one for now (owner: other items come later).
- Placed items count against no limit, but they're cleared at the next match like props.

## Tests

| # | Test | How | Expected | Result | Notes | Date |
|---|---|---|---|---|---|---|
| M1 | You get 5 items | Start a match | 5 items in the ITEMS tab; tiers shown | ✅ | Passed (owner: "yes works!") | 2026-12-03 |
| M2 | Reveal | Watch the first prep start | About 5 s card reveal, then the strip under your card | ✅ | Passed (owner: "yes works!") | 2026-12-03 |
| M3 | Only the first prep | Wait for the 2nd prep | No new items, no reveal; strip back with unused items | ✅ | Passed (owner: "yes works!") | 2026-12-03 |
| M4 | Take a weapon | TAKE an SMG | It's in your hands; the item vanishes | ✅ | Passed (owner: "yes works!") | 2026-12-03 |
| M5 | Place an item | PLACE a turret | Ghost, place it; the item vanishes | ✅ | Passed (owner: "yes works!") | 2026-12-03 |
| M6 | Turret is friendly | Walk in front of your own turret | It doesn't shoot you; it shoots a bot | ✅ | Passed (owner: "yes works!") | 2026-12-03 |
| M7 | Single use | Use all 5 | "All items used", strip gone | ✅ | Passed (owner: "yes works!") | 2026-12-03 |
| M8 | Rarity odds | (test command) roll 100 items | Roughly 50/30/15/5 | ✅ | Passed (owner: "yes works!") | 2026-12-03 |
| M9 | Legendary line | (test command) give a Legendary | Chat line for everyone | ✅ | Passed (owner: "yes works!") | 2026-12-03 |
| M10 | New match | Next match | New 5 items, reveal again; old placed items gone | ✅ | Passed (owner: "yes works!") | 2026-12-03 |

## Notes

- Workshop-ready: items are plain data (`GYB.Items.Add`); any weapon or entity class works, broken entries are skipped with a warning.
- Your own turrets, rebels and wood props never hurt your boss and don't count against its 200/s budget.
- If turrets ignore enemy bosses in M6, the rules designer has a fallback ready.
- Reveal controls: left click shows all cards, a second left click makes them vanish.

## Bugs found in this step

| # | Test | What went wrong | Severity | Status | Fix |
|---|---|---|---|---|---|
| 1 | M2 | Legendary's inner coloured box blocks something when the item sits in the strip top-left (owner) | Minor | ✅ Fixed and retested. Legendary's inner box removed everywhere (strip, ITEMS rows, reveal); tiers are now coloured boxes green/blue/purple/gold | `cl_items.lua`, `cl_buildmenu.lua` |
| 2 | M5 | The rebel guard spawns stuck in the ground (owner) | Major | ✅ Fixed and retested (owner: works). NPC items (rebel, turrets) stay upright, spawn 16 units up and drop to the floor | `sv_items.lua` |
| 3 | M9 | Cards were capped at 7 per player (owner: no limit) | Minor | ✅ Fixed and retested (owner: worked). Up to 255 items; ITEMS tab scrolls, strip shows 4 tiles + "+N", reveal shows only new cards (up to two rows) | `sh_items.lua`, `sv_items.lua`, `cl_items.lua`, `cl_buildghost.lua` |
