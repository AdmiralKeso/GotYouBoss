# Sprint 7: buildings (overview)

| | |
|---|---|
| **Goal** | A new BUILDINGS category, first in the build menu: place a shop, meth stations and a watchtower, earn money and spend it |
| **Scope** | Building tab, money, meth station + dealer NPC, shop (cards, ammo, extra watchtowers, better materials). More buildings come later |
| **Status** | ✅ **Accepted** by the game designer |
| **Started** | 4 December 2026 |
| **Finished** | 4 December 2026 |
| **Tested by** | Game designer (solo with bots) |

**How this sprint runs:** the lead asks each step's questions → the owner says yes → the rules designer builds the rules code and the UX/UI designer the menus and HUD → the lead reviews → the owner tests (short checks).

---

## Your choices

| Topic | Choice |
|---|---|
| Tab order | **Buildings**, **Materials**, **Items**; available while building |
| Given at the start | **1 shop, 2 meth stations, 1 watchtower**, placeable from the first prep (lead's reading of "placeable at the start": free) |
| Extra defence | More watchtowers can be **bought in the shop** |
| Destroying | Buildings have **500 health**, destroyable **in fights**; a destroyed meth station explodes. Lead: a destroyed building must be bought again in the shop |
| Money | Start **$500**, salary **$100** every 5 min of the fight, kill **$50**, boss damage (lead: $1 per 10 damage), selling a meth package **$250** |
| Meth | A station makes a package every **40 s** (owner, was 60 s); carry it (up to 5) to **2 dealer NPCs** at random spots for **cash**, then hand the cash to **your boss** to get money (only in fights); dying drops meth and cash and others can take them |
| Defence | **Watchtower**: a raised platform to shoot from (lead: with a ramp, since ladders are unreliable) |
| Removing | **R** (while building) removes your whole building. **Free** starting buildings go back to your list; **bought** ones refund **half** their price (from the money/shop steps) |
| Building list | BUILDINGS tab is a **scrollable list**; each building shows **3 info points** (e.g. meth: "Makes a package every 40 s · Sell it to the dealer for a profit · 500 health") |
| Objectives | Each player gets **3 random objectives** per match; completing one pays **money** at once (lead: $200). Pool: 100 total boss damage, kill 5 players, sell 5 meth packages, destroy a boss, build 20 wood, survive 5 minutes without dying, destroy an enemy building |
| Shop prices | **Cheap** (owner). Lead's starting numbers, all adjustable: ammo pack $25, card Common $50 / Rare $100 / Epic $200 / Legendary $400, watchtower $150, extra meth station $100, **new shop $200** (owner), better material prop $20 |

## Build steps (proposed; one file each once approved)

| Step | What | Built by | Status |
|---|---|---|---|
| 1 | ~~Wireframe~~ | — | ➖ Skipped (owner) |
| 2 | [**Buildings:**](sprint-7-step-2-buildings.md) the tab, placing shop / 2 meth stations / watchtower with the ghost, 500 health | Rules designer + UX/UI designer | ✅ Built and tested |
| 3 | [**Money:**](sprint-7-step-3-money.md) start, salary, kills, boss damage; money on the HUD | Rules designer + UX/UI designer | ✅ Built and tested |
| 4 | [**Meth + dealer:**](sprint-7-step-4-meth.md) packages, carrying, dealer NPC, selling for cash, handing cash to your boss, dropping and stealing | Rules designer + UX/UI designer | ✅ Built and tested |
| 4b | [**Objectives:**](sprint-7-step-4b-objectives.md) 3 random per player, money rewards, progress on the HUD | Rules designer (tracking) + UX/UI designer (HUD) | ✅ Built and tested |
| 4c | [**New match flow:**](sprint-7-step-4c-match-flow.md) 3 min prep, one 20 min fight, build / fight mode with a button and B | Rules designer + UX/UI designer | ✅ Built and tested |
| 5 | [**Shop:**](sprint-7-step-5-shop.md) E on your own shop; choose the exact item card, ammo, extra buildings; a new shop is bought in the Buildings tab | Rules designer + UX/UI designer | ✅ Built and tested |
| 6 | **Better materials:** stronger props (e.g. metal, concrete) from the shop | Rules designer + UX/UI designer | ➖ Postponed (owner) |
| 7 | **Docs** | Lead | ✅ AGENTS.md and PROJECT-SUMMARY.md match what's built |

---

# Sprint output

*Final, after you accepted sprint 7.*

## 1. Status at a glance

| | |
|---|---|
| **Build progress** | All planned steps done except better materials (postponed) |
| **Tests** | 34 / 34 passed · 0 failed |
| **Open bugs** | 0 |
| **Overall** | ✅ Sprint 7 accepted |

## 2. What was built

| Step | Result |
|---|---|
| 2 Buildings | ✅ Buildings tab: shop, 2 meth stations, watchtower; 500 health; R removes a whole building |
| 3 Money | ✅ $500 start, salary, $50 per kill, boss damage, money on the HUD |
| 4 Meth | ✅ Packages → dealer for cash → your boss; dropped when you die |
| 4b Objectives | ✅ 3 random per match, $200 each, J opens a scrollable window |
| 4c Match flow | ✅ 3 min prep, one 20 min fight, build / fight mode (B), cards at the start only |
| 5 Shop | ✅ Card bundle, single cards, ammo, extra buildings; new look with a shopkeeper |
| 7 Docs | ✅ AGENTS.md and PROJECT-SUMMARY.md match what's built |

## 3. Test results per step

| Step | Passed | Failed |
|---|---|---|
| 2 Buildings (Z) | 7 | 0 |
| 3 Money ($) | 4 | 0 |
| 4 Meth (M$) | 5 | 0 |
| 4b Objectives (O) | 4 | 0 |
| 4c Match flow (F) | 7 | 0 |
| 5 Shop (S) | 7 | 0 |

$2 (salary at the second prep) was later replaced by the payday every 5 minutes (F5).

## 4. Decisions made during this sprint

- One 3 min prep and one 20 min fight; $100 and new dealer spots every 5 minutes
- Build mode in the fight: vulnerable, no weapons
- Meth becomes cash at a dealer and money at your boss
- Shop: $150 bundle of 5 cards, single cards by rarity, table with a shopkeeper
- Removing and re-placing damaged wood in the fight stays a free repair

## 5. Moved to later sprints

| Item | Why |
|---|---|
| Better building materials | Postponed by you |
| Sprint 5: vehicles as items, docs | Still on hold |
| Rare drops | Own sprint |
| Polish and release: remove the test phase box, drag-in folder | Release |
| Playtests with friends | Everything so far was tested solo with bots |

## 6. Sign-off

| Sign-off | Name | Date | Decision |
|---|---|---|---|
| Lead (Claude) | Claude | 2026-12-04 | ✅ Recommend accept |
| Game designer | Owner | 2026-12-04 | ✅ **Accepted** ("Both are accepted") |
