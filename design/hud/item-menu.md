# Item menu (sprint 5 step 1)

Status: **v1: ACCEPTED (lead + owner, 2026-12-03).** Design only, no game code.

**Owner's answers:** changes count from the next prep · base-game items can be switched off and re-rated · prop limit 30 · "Turn all shown on/off" yes, **no reset button** · admins = GMod admins (includes the host).

Wireframe: [wireframes/item-menu.html](wireframes/item-menu.html) (low-fi, clickable; grey on purpose, only the rarity colours are real).

## Opening

- **F4** or the command **`gyb_menu`**. F4 again, the **X** button or **Escape** closes it.
- Works in every round state. It takes mouse and keyboard (you type in the search box), so it covers the screen centre; it never pauses the game. Under the title: "Changes count from the next prep".
- Opening it while placing a ghost cancels the placing (the item is kept). Holding Q does nothing while it's open.

## Who can do what

| | Admin | Everyone else |
|---|---|---|
| Look, search, filter, page | yes | yes |
| On/off, rarity, add and remove props | yes | **no** |
| How it shows | normal controls | A bar under the title: "**VIEW ONLY** · only admins can change this". Switches become plain words **ON** / **OFF**, the rarity picker becomes the single tier box, the add and remove buttons are gone. Not just greyed out |

The server checks admin rights on every change; hiding the controls is only for clarity.

## Panel

1200 × 760 at 1920×1080, centred, scaled with `ScrH()/1080` (853 × 540 at 1366×768). Same style as the build menu: `Color(15,15,20,235)`, 6 px corners. Text is never smaller than 16 px at 1080p.

| Area | Contents |
|---|---|
| Header (64 px) | "ITEM MENU" · "Changes count from the next prep" · X |
| View-only bar | Non-admins only |
| Tabs | **ITEMS 19 on** · **PROPS 10**. Active tab = filled + heavy underline |

## ITEMS tab

**Toolbar:** search box (name, class or addon name; filters while you type) · **Kind** dropdown (All, Weapons, Ammo & health, Turrets & NPCs, Placeables & entities, Vehicles) · **Show** (All / On / Off) · **Source** (All / Base game / each addon).

**Rows** (68 px, 7 visible):

| Column | Contents |
|---|---|
| Icon | 52 px spawn icon; no icon → a neutral tile with the kind word |
| Name | Line 1: name, cut with "…" (full name and class in a tooltip). Line 2, dim: kind word · source ("Base game" or the addon name, cut with "…") |
| Rarity | Four small buttons **Common · Rare · Epic · Legendary**. The chosen one is **filled in its tier colour** with a heavy underline; the others are outlined. The word is always there (colour-blind safe) |
| Switch | A switch with the word **ON** or **OFF** inside; knob right = on. An OFF row has dimmed name and icon |

**Paging, not one endless list:** 30 rows per page with **‹ Prev · Page 2 / 9 · Next ›**. Hundreds of `SpawnIcon`s in one scroll panel would stall the game; a page builds only 30. Search and filters reset to page 1.

**Order:** base game first, then addons by name; inside a source by kind, then name. Rows don't jump when you switch them or change rarity.

**Bulk (admin):** "**Turn all shown on**" / "**off**" for the current filter result, with a confirm line when it's more than 20 items.

**Footer:** "**19 on** of 240 · Common 6 · Rare 5 · Epic 5 · Legendary 3".

**Warnings** (a boxed "!" line above the footer, words not colour):

| When | Text |
|---|---|
| Fewer than 5 items on | "Only 3 items are on. Each prep deals 5 different ones: players will get fewer cards." |
| 0 items on | "No items are on. Nobody gets cards." |
| A rarity has 0 items on | "No Epic items are on: those rolls use another rarity." |

## PROPS tab (the WOOD tab list)

- Grid, 5 per row: icon, name (2 lines, then "…"), size word, **Remove** button (admin). Counter: "**10 / 30 props**".
- Remove asks once in the tile itself: "Remove? **Yes** / **No**". Props already built in the world stay.
- Removing the last prop is allowed; the WOOD tab then says "No building props. An admin can add them in the item menu (F4)".
- Duplicates are refused: "Already in the list".
- **Limit (proposal): 30.** The WOOD tab fits 10 without scrolling; it needs a scroll bar for more (step 4 work).

**Add the prop you're looking at** (button above the grid, admin):

1. The menu closes. A label under the crosshair: "**Aim at a prop** · Left click add · Right click cancel". Your weapon doesn't fire.
2. While you aim at a usable prop it gets an outline, and the label adds its name and size. Anything else: "**NOT A PROP**".
3. Left click: the server adds it, the menu reopens on PROPS with the new tile marked **NEW**.
4. Right click or F4: back to the menu, nothing added.

Name = the model's file name made readable ("wood_crate001a" → "Wood crate001a"); size (Small / Medium / Large) from the model's bounds.

## States

| State | What shows |
|---|---|
| **Loading** | "Loading item list…" with a plain bar; tabs and toolbar disabled |
| **No answer after 5 s** | "The server didn't answer" + **Try again** |
| **Empty search / filter** | "No items match “xyz”" + **Clear search and filters** |
| **No Workshop addons** (today) | Base items listed as normal; a box under them: "**No Workshop items found.** Subscribe to weapon, entity or vehicle addons and restart the game." |
| **Broken items skipped** | Footer link "**3 broken items skipped**". Opens a read-only list: class, addon, reason |
| **Addon removed since last time** | Its saved choices are kept but not listed; they return with the addon |
| **Save refused** (not admin any more) | The control jumps back; line "Not saved: admins only" |
| **Prop model missing** | Tile with "NO MODEL", only Remove works; not shown in the WOOD tab |

## Derma notes

- `DFrame` (own paint) + `MakePopup`; `DTextEntry`, `DComboBox`, `DButton`, `SpawnIcon`. Switch and rarity buttons are custom-painted `DButton`s.
- Search filters on the client after a 0.2 s pause in typing; only the current page's rows exist.
- Spawn icons for Workshop models may not exist yet: always have the kind-word tile ready.
- The menu only reads the list and sends choices; the server stores them and checks admin.

## Data the menu needs (for the rules designer)

- Per item: id, name, kind (adds **entity** and **vehicle**), tier, on, source (base or addon title), class, model (may be empty).
- Skipped list: class, addon, reason.
- Prop list: id, name, model, size. Admin flag for the player.
- Hundreds of items don't fit one net message (64 KB limit): send in chunks or compressed.

## Open questions for the owner

1. **When do changes count?** Proposal: from the **next prep**; cards you already hold stay.
2. **Can base-game items be switched off and given another rarity too?** Proposal: yes, same as Workshop items.
3. **Prop limit:** 30?
4. **"Turn all shown on/off"** bulk buttons: wanted?
5. **Reset button** ("back to the default items and props"): wanted? Proposal: yes, with a confirm.
6. **Who counts as admin?** Proposal: GMod admins, which includes the host.
7. **Vehicles' own kind:** should they be able to be any rarity? Proposal: yes, new ones start as Common like the rest.
