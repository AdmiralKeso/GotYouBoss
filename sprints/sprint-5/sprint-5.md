# Sprint 5: Workshop items + menu (overview)

| | |
|---|---|
| **Goal** | Installed Workshop weapons, entities and vehicles can become item cards, and you choose in a menu which items and building props are used |
| **Scope** | Automatic item pool, item menu (F4), building-prop list, vehicles as items. Not in it: Workshop NPCs, rare drops |
| **Status** | ⏸️ On hold after step 4 (owner moved on to sprint 6). Left: vehicles, docs |
| **Started** | 3 December 2026 |
| **Finished** | — |
| **Tested by** | — |

**How this sprint runs:** the lead asks the step's questions → the owner says yes → the rules designer builds the rules code and the UX/UI designer the menu → the lead reviews → the owner tests (short checks).

**Before testing:** subscribe to a few Workshop addons (at least one weapon pack, one entity and one vehicle). None are installed yet.

---

## Your choices

| Topic | Choice |
|---|---|
| Found automatically | Installed Workshop **weapons, entities and vehicles** (not NPCs) |
| New items | **Off until you switch them on**; the base-game list keeps working |
| Rarity | **You choose** in the menu; a new one starts as Common |
| Menu access | **Everyone can look, admins change** |
| Opening | **F4** or the command `gyb_menu` |
| Building props | **Look at a prop and add it** to the WOOD tab; any prop can be removed from the list |
| Vehicles | Placed in prep near your boss; **only the owner can drive**; can run enemies over in fights |
| Saved | On the server, so your choices survive restarts (lead) |
| Prep (lead) | Vehicles can't hurt anyone or be hurt in prep |
| Menu design | **Accepted** (`design/hud/item-menu.md`): changes count from the next prep; base items can be switched off and re-rated; up to 30 props; "Turn all shown on/off"; no reset button; admins = GMod admins |

## Build steps (proposed; one file each once approved)

| Step | What | Built by | Status |
|---|---|---|---|
| 1 | **Menu wireframe** (items tab: search, on/off, rarity; props tab) for your accept/decline | UX/UI designer | ✅ Accepted |
| 2 | [**Item pool:**](sprint-5-step-2-item-pool.md) find installed Workshop weapons, entities and vehicles, skip broken and admin-only ones, save your on/off + rarity choices | Rules designer | ✅ Built and tested |
| 3 | [**Menu:**](sprint-5-step-3-menu.md) F4, search, switch items on/off, set rarity; everyone looks, admins change | UX/UI designer (rules designer: server side) | ✅ Built and tested |
| 4 | [**Building props:**](sprint-5-step-4-props.md) add the prop you're looking at, remove props; the WOOD tab uses your list | Rules designer + UX/UI designer | ✅ Built and tested |
| 5 | [**Vehicles as items:**](sprint-5-step-5-vehicles.md) placing, owner-only driving, harmless in prep | Rules designer | ⏳ |
| 6 | **Docs** | Lead | ⏳ |

---

# Sprint output

*Filled in after your tests only.*

## 7. Sign-off

| Sign-off | Name | Date | Decision |
|---|---|---|---|
| Lead (Claude) | | | |
| Game designer | | | accept / decline |
