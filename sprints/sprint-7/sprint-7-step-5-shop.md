# Sprint 7 · Step 5: Shop

Back to the overview: [sprint-7.md](sprint-7.md)

| | |
|---|---|
| **Goal** | Spend your money at your shop building |
| **Files** | Rules designer: NEW `sv_shop.lua`, `sh_config.lua` (prices), `sv_buildings.lua` (bought buildings, half refund, new shop), `sv_items.lua`, `init.lua`, `cl_init.lua`. UX/UI designer: NEW `cl_shop.lua`, `cl_buildmenu.lua` (buy a new shop) |
| **Tests** | S1–S6 |
| **Status** | ✅ Built and tested |
| **Built** | 4 December 2026 |
| **Tested** | 4 December 2026 |

**Result legend:** ✅ pass · ❌ fail · ⚠️ works with issues · ⏳ not run yet · ➖ skipped (say why in Notes)

## Your choices

| Topic | Choice |
|---|---|
| Opening (owner) | **E on your own shop** building |
| Card bundle (owner) | **$150** gives you **5 cards** |
| Single items (owner) | You **choose the exact item**: Common $50, Rare $100, Epic $200, Legendary $400 |
| Prices (owner) | **Cheap** |
| A new shop (owner) | **$200**, bought in the Q menu's **Buildings tab** when you have none |
| Removing a bought building (owner) | The whole building goes, you get **half the money back** |

## Lead's proposals (change any)

| Topic | Proposal |
|---|---|
| When | Prep and fight, in both build and fight mode |
| Shop window | Scrollable, tabs **Cards**, **Ammo**, **Buildings**; shows your money; closes if you walk away, die or your shop is destroyed |
| Bundle cards | Random, with the same rarity chances and no doubles as your start cards; they reveal on the left and vanish after 7 s |
| Limits | Buy as many bundles and items as you can afford. Only items that are switched on |
| Ammo | $25: fills your clips and tops spare ammo up to 3 clips (3 grenades or rockets) |
| Extra buildings | Watchtower $150, meth station $100; they appear in your Buildings tab to place |
| A destroyed building | Gone; buy another |

## Tests (short)

| # | Test | Expected | Result | Notes | Date |
|---|---|---|---|---|---|
| S1 | Opening | E on your shop opens the window; not on an enemy's | ✅ | Passed (owner: all works) | 2026-12-04 |
| S2 | Cards | A bundle costs $150 and reveals 5 cards; a single item costs its rarity price and gives that exact item | ✅ | Passed (owner: all works) | 2026-12-04 |
| S3 | Ammo | $25 refills your ammo | ✅ | Passed (owner: all works) | 2026-12-04 |
| S4 | Buildings | A bought watchtower can be placed; removing it gives $75 back | ✅ | Passed (owner: all works) | 2026-12-04 |
| S5 | New shop | Without a shop, the Buildings tab sells one for $200 | ✅ | Passed (owner: all works) | 2026-12-04 |
| S6 | Too poor | Without enough money nothing is bought, with a message | ✅ | Passed (owner: all works) | 2026-12-04 |

## Bugs found in this step

| # | Test | What went wrong | Severity | Status | Fix |
|---|---|---|---|---|---|
| — | | None yet | | | |

## Change after the tests (owner)

| # | Change | Expected | Result | Date |
|---|---|---|---|---|
| S7 | New shop look | A table with items on it and a shopkeeper behind it; E on any of them opens your shop; it still breaks and refunds as one building | ✅ (owner: looks good) | 2026-12-04 |
