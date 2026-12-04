# Build menu, item reveal and item cards (sprint 3)

Status: **v3.1: the reveal happens in the left item column (owner change, 2026-12-04).** Earlier: **v3.0: the item strip is replaced by a column of item cards on the left (owner, 2026-12-03). Built, not yet tested.** The wireframe file still shows the old strip. v2.9: no item limit (owner, 2026-12-03). v2.8: tool picker (sprint 3 step 3, approved brief, 2026-12-03). v2.7: rotate with Shift + mouse wheel (owner change, 2026-12-03). v2.6: no inner frame on Legendary (owner change, 2026-12-03). v2.5: tiers as coloured boxes, no pips (owner change, 2026-12-03). v2.4: reveal skip with left click in two steps (owner change, 2026-12-03). v2.3: reveal 5 s (owner change, 2026-12-03). v2.2 was ACCEPTED (lead + owner, 2026-12-03) with a 2 s reveal and free rotation with hold R + mouse. Before: **v2.1, lead verdict: accept. Owner: reveal must be 2 s (instead of 4–5 s)**; the rest goes ahead with the lead's defaults below unless the owner overrules (2026-12-03).

**Lead's defaults for the open questions:** Q1 hold Q · Q3 unused items usable in later preps · Q4 **owner: Shift + mouse wheel, 15° per notch** (v2.7; was hold R + mouse) · Q5 weapons can be taken anywhere · Q6 duplicates allowed · Q7 reveal **2 s** (owner) with skip; a Legendary gets a chat line for everyone · Q8 strip in prep only · Q9 strip under your boss card (future #5 feed moves to y ≈ 230) · Q10 a weapon you already have gives its ammo instead.
Wireframe: [wireframes/build-menu.html](wireframes/build-menu.html) (live, clickable, with a reveal demo; the source of truth for layout).

## Changelog
- **v3.1** (owner, 2026-12-04): **no more centre reveal.** New cards drop into their slots in the left column under the boss card, one by one from the top (0.45 s apart, 0.2 s drop, 0.25 s flip), about **5 s** in total. It plays by itself: **no click skips it** (owner; left click keeps its normal job). The first Legendary gets one 0.6 s pulsing beat, then a pulsing gold outline that stays inside the column's gaps (no tag, no pop). If a new card has no free slot, the reveal takes the column over and shows the new ones (the best 5; "NEW · +N more in build menu" under it); the normal column returns afterwards. This replaces the centre-reveal description further down.
- **v3.0** (owner, 2026-12-03): **item strip removed; item cards in one column on the left** under your boss card. The reveal is unchanged at the centre, then the cards fly into the column. Only this prep's batch is shown; used cards stay, greyed, with the word USED; "[Q] build menu" hint under the column; prep only. See "HUD item cards". Where older entries and sections below say "strip", the column replaces it.
- **v2.9** (owner, 2026-12-03): **any number of items** (was max 7). Net: GYB_Items count/index and GYB_ItemUse index are UInt(8). ITEMS tab **scrolls** (wheel or thin bar on the right). Strip: up to 5 tiles; with more than 5 it shows 4 tiles + a **"+N MORE" tile** (cards past slot 4 fly onto it). Reveal: **only fresh cards** (not seen before this match), up to **2 rows of 5** (rows centred, 56 px apart); with more than 10 the best 10 show and "+N more in your build menu" sits under the rows. Many cards come in faster (last card by 2.4 s) so the reveal stays about 5 s.
- **v2.8** (lead brief, owner said start, 2026-12-03): **tool picker** WELD · NO-COLLIDE · REMOVER in the tab row, right side, on both tabs. Footer hint on the right: "Toolgun works on your own props only". Built in `cl_buildmenu.lua`. Refusals: 0.5 s flash, clicks up to 8 per second.
- **v2.7** (owner, 2026-12-03): **rotate with Shift + mouse wheel**, 15° per notch (lead's step, `ROTATE_STEP`); wheel up = clockwise, down = counter-clockwise. Replaces hold R + mouse; R reloads as normal again. Weapon switching on the wheel is blocked only while Shift is held during placement.
- **v2.6** (owner, 2026-12-03): **Legendary's inner frame removed** (the double frame covered the strip tile's icon and tier word). Legendary now has a single thick gold frame like Epic; the gold box with LEGENDARY carries the tier. The reveal pop, outer pulse and LEGENDARY! tag stay, during the reveal only.
- **v2.5** (owner, 2026-12-03): **tiers shown as colours instead of pips**: Common green, Rare blue, Epic purple, Legendary gold. The tier word sits on a box in the tier colour; frames are in the tier colour too. Pips dropped everywhere (reveal cards, ITEMS rows, strip tiles, placing label). Colours in one table, `GYB.TierColors` in `cl_items.lua`.
- **v2.4** (owner, 2026-12-03): **skip with left click only** (Q no longer skips). First click while cards are still appearing shows all finished faces at once; a click during the reading hold flies them into the strip now. No clicks = the full ~5 s. Built in `cl_items.lua`.
- **v2.3** (owner, 2026-12-03): **reveal back to about 5 s** with the v2.1 timing (0.45 s apart, 0.25 s flip, 0.6 s Legendary beat, hold, fly at 4.6–5.0 s). Built in `cl_items.lua`.
- **v2.2** (owner + lead): **reveal retimed to 2 s** (cards 0.25 s apart, 0.16 s flip, short Legendary beat, then the fly to the strip). Open questions turned into **Decided** with the lead's defaults. **Rotation (owner): hold R + mouse, free.**
- **v2.1** (owner decisions via the lead): **single use**: a used item **vanishes** from the Items list and the strip (no greyed USED row any more). **Ghost placement** for items and wood: a see-through copy of the real model, only visible to you, no collision, can't be hurt; confirm to spawn, cancel to keep the item. Controls and placing HUD worked out below.
- **v2** (owner decisions via the lead): **item tiers** (Common / Rare / Epic / Legendary, 50/30/15/5 %) on every item; **item reveal** at the start of the first prep; **HUD item strip** with your remaining items.
- **v1.1** (lead correction): the 5 items are **completely random**, not one of each kind (e.g. 3 weapons + 2 turrets). The Items list works for any mix, duplicates included.
- **v1**: first proposal (build menu, states, placement feedback).

Based on AGENTS.md §3.2: every prep is the build phase (1 min, everyone invincible). Spawn menu stays locked. Wood props only, max 20 per player, only within ~500 units of your own boss. 5 items per player in the first prep only, **completely random** (any mix of weapons, rockets, cannons, turrets, NPCs, placeable entities; duplicates possible), each with a **tier**. Later Workshop items too.

## Summary of the proposal

- **Q opens the build menu in prep**, held like Sandbox's spawn menu (release closes it). Q is the key players already reach for, and it's free in prep. In the fight Q keeps the existing "locked" notice.
- **One centred panel with two tabs: WOOD and ITEMS.** Tabs, not a sub-menu: both counters ("12 / 20", "3 left") are always visible on the tab labels, and switching is one click.
- **Click = pick, then place with a ghost.** The menu closes and a see-through copy follows your crosshair. Left click places it, right click or Q cancels. The ghost shows before you click whether it can go there.
- **Weapons are taken straight away** (no ghost).
- **Every prep: an about 5-second reveal** of your 5 new items as cards flipping in one by one, worst tier first, best last; then the cards fly into a **column of item cards under your boss card** (v3.0).

## Item tiers

Every item card everywhere (menu row, reveal card, strip tile) shows its tier **three ways**: a **colour** (owner, v2.5), the **word** on that colour, and the **frame** weight. The word keeps it colour-blind safe; no pips any more.

| Tier | Chance | Colour (owner) | RGB (`GYB.TierColors`, tune there) | Frame |
|---|---|---|---|---|
| Common | 50 % | green | 70, 200, 90 | thin |
| Rare | 30 % | blue | 60, 140, 255 | medium |
| Epic | 15 % | purple | 175, 95, 240 | thick |
| Legendary | 5 % | gold | 245, 190, 40 | thick (no inner frame, v2.6) |

**Tier box:** the tier word (COMMON / RARE / EPIC / LEGENDARY) in dark bold text on a small rounded box in the tier colour. Frames are drawn in the tier colour. The four shades are bright enough to read on the dark panel. The word plus the frame weight (thin → medium → thick) still read in greyscale.

## Layout

| Part | Where / size (at 1920×1080) | What |
|---|---|---|
| Panel | **Centred, 960 × 620 px**, top at y = 230 | Below the top HUD (your card + item strip end at ~212, the test phase box at ~200) and above the #9 status line at y = 880. Clear of the enemy list (starts at x = 1502) |
| Header | Top of the panel, 64 px | "BUILD MENU" · "prep · 0:42 left" · **range line**: "Your boss: 320 / 500 units" (or "Too far from your boss: 640 / 500") |
| Tabs | Under the header | **WOOD 12 / 20** · **ITEMS 3 left**. Active tab = filled with a heavy underline (shape, not colour) |
| Wood tab | Body | **5 × 2 grid** of tiles (~170 × 180 px): model icon, name, size word (Small / Medium / Large). Footer: "12 / 20 used" with a 20-segment meter |
| Items tab | Body | **5 rows**: kind tag in words · icon · name (2 lines, then "…") · **tier box (word on the tier colour)** · button **TAKE** (weapons) or **PLACE** |
| Tool picker | Tab row, right side (both tabs) | Dim label "TOOLS", then three buttons **WELD · NO-COLLIDE · REMOVER**. Click: sets `gmod_toolmode`, switches to the toolgun, closes the menu. Active tool (the current `gmod_toolmode`) = **filled button with a heavy underline** (shape, not colour). No toolgun (shouldn't happen in prep): deny sound + "No toolgun right now" on the status line. The toolgun's own tool menu (C / context panel) stays locked |
| Footer hint | Bottom of the panel | Left: "Click a prop to place it · Release Q to close". Right, under the tool buttons: "**Toolgun works on your own props only**" |

**Any mix of items:** the list doesn't care about kinds, so 5 different kinds, 3 weapons + 2 turrets, or 5 of the same all work:
- **One row per item, up to 5 rows.** Two identical items are two rows, each with its own button (no "×2" stacking).
- **Sorted by kind, then tier (best first), then name**, so same kinds sit together and your best of a kind is on top. A used item's row **vanishes** and the rows below close up; the order of the rest never changes.
- **Kind tag and tier on every row** in words.
- **The button follows the item:** TAKE for weapons, PLACE for everything else.

**Which tab opens first:** ITEMS while you have unused items, otherwise WOOD. The menu remembers the last tab within a prep.
**Missing icons** (Workshop items): a neutral tile with the kind word ("TURRET"). Never an empty or error square.
**Long names:** cut by pixel width to 2 lines with "…"; full name in a tooltip and in the placement label.

## Item reveal (first prep only)

When the first prep starts, your 5 items appear as cards in a row, so you see what you got.

**Where:** centred row of 5 cards, each **180 × 240 px**, 24 px apart (996 px wide), top at y = 300. Under the top HUD, well above the status line. Nothing else is on screen yet in the first second of prep, and everyone is invincible.

**Card:** tier word on top, icon (or kind word), name (2 lines max), kind tag, tier frame in the tier colour (thin / medium / thick). The tier box is at the top. Rare/Epic flash and the Legendary pulse are in the tier colour.

**Order:** **worst tier first, best last** (ties: by kind). The reveal builds up to your best item. (The menu and strip use the kind order instead; the reveal is a one-off show.)

**Timing: about 5 s in total** (owner, 2026-12-03: back to the v2.1 timing). All alpha / scale / slide, no blur or particles.

| t | What happens |
|---|---|
| 0.0 s | Prep starts. Small caption above the row: "YOUR ITEMS" |
| 0.45 s × n (n = 0…4) | Card n **slides up 40 px and fades in** (0.2 s) showing its **back** (a "?" panel), then **flips**: width shrinks to 0 and grows back showing the face (0.25 s, horizontal scale only, easy with `draw`). Last card is fully shown at ≈ 2.25 s |
| Rare / Epic | Same flip, plus a single outline **flash** (alpha 1 → 0 over 0.3 s) |
| **Legendary** | **Suspense beat** on the last card: its back **pulses** (alpha) 3 times over 0.6 s before flipping (fully shown at ≈ 2.85 s). After the flip: card **pops to 110 %** and back (0.3 s), **an outer gold frame pulses**, tag "**LEGENDARY!**" above it, a distinct sound (lead/rules designer); the other cards dim to 60 % for 1.5 s. Extra Legendaries earlier in the row get the pop and tag without the suspense, so the total never grows |
| until 4.6 s | **Hold**, so you can read the names |
| 4.6 → 5.0 s | Cards **shrink and slide** to their places in the card column (left). Shows where they "went" |

**No skip** (owner, v3.1): the reveal plays by itself; left click keeps its normal job. It never blocks movement or input.
**Late joiners:** no reveal and no cards until the next batch; the build menu lists their items.
**Feed line** (#5, later): "You got 5 items: 1 Epic, 2 Rare, 2 Common".

## HUD item cards (v3.0, replaces the item strip)

**What and why:** the items from **this prep's batch**, with their names, so you know what you just got without opening the menu. **Priority:** low, below both boss displays; it's only on screen in prep.

**Position:** one column directly under #1 your boss card: x = 38, first card at y = 158 (12 px under the boss card with its guard line), cards **260 × 90 px**, 8 px apart. Five cards end at y = 640, the key hint at 676 (about 63 % of the screen height; at 1366×768 a card is about 185 × 64 px).

```
[ your boss card .................. ]   y 32-146
[icon] Combine floor turret             y 158, 260 x 90
       [LEGENDARY]
[icon] SMG ammo pack                    +98 per card
       [COMMON]
[USED] Crossbow          (shaded)
       [RARE]
 ...up to 5
[Q] build menu                          28 px, 8 px under the last card
```

**Card:** icon (or kind word) left, name right on up to 2 lines then "…", tier box with the tier word under the name, tier frame in the tier colour.

**Rules**
- **Order:** same as the build menu (kind, then best tier, then name). A card never moves once it's there.
- **Used:** the card stays, shaded, with a plain thin frame and the word **USED** over the icon. The build menu still removes the row.
- **Only this prep's batch.** Older unused items are in the build menu only; no "+N more" for them.
- **Shown in prep only.** The cards are dropped when the prep ends; the next batch brings new ones. A new match clears them. A player who gets no batch (boss destroyed) sees none.
- **Extra item (`gyb_giveitem`):** added at the bottom if there's room. With the column full, the batch stays as it is and the hint reads "build menu (+1 more new)"; the reveal card fades out into the hint.
- **More than 5 new in one batch:** the 5 best tiers get cards, the hint counts the rest.
- **Late join / reload (list without a reveal):** no cards until the next batch.

**Alternatives considered:** the old small strip (no names, replaced by the owner); two columns or larger cards (the owner chose one column of low cards); bottom-centre (competes with the status line and pickup prompt).

**Open points**
- GMod's chat sits lower left and grows upwards; long chat bursts may run into the bottom of the column. Check in the test.
- At 4:3 and 5:4 the open build menu covers the right edge of the column.

## States

| State | What the player sees |
|---|---|
| **Prep starts** | Reveal plays (≈5 s), then the cards sit in the column |
| **Prep, menu open** | Panel as above. Hold Q to keep it open; you can still walk (keyboard isn't captured, like Sandbox) |
| **Item used** (single use) | Menu: the row **vanishes**, the rest close up; "ITEMS 3 left" counts down. Column: the card stays, shaded, marked **USED**. A short confirmation shows in the #9 status line: "Combine Cannon placed" / "Crossbow taken". All used: tab "ITEMS 0 left", body "All items used" |
| **Wood limit reached** | Tab **WOOD 20 / 20 FULL**. Tiles greyed with a "FULL" stamp, not clickable. Line: "Limit reached: remove one of your props with the toolgun Remover to build more" |
| **Out of range** (> 500 units from your boss) | Header: "Too far from your boss: 640 / 500" with a warning icon. Tiles stay clickable, but the ghost shows OUT OF RANGE. **Taking a weapon still works anywhere** |
| **Fight starts while open** | Menu, ghost and strip close at once. #9 shows "Fight! Build menu closed" for 2 s. Q in the fight: locked notice (suggestion: "Build menu opens in prep") |
| **Later preps** | 5 new items, the reveal again, and the new cards replace the old ones |
| **Dead in prep** | The menu closes and can't be opened until you respawn. Column stays |
| **Your boss is destroyed** | No build zone: the panel opens with "Your boss is destroyed: you can't build". Weapons can still be taken |
| WAITING / ENDED | Q is normal Sandbox in WAITING; nothing in ENDED |

## Placement with a ghost (items and wood)

After you click a wood tile or PLACE on an item, the menu closes and placement mode starts.

**The ghost:** a see-through copy of the **actual model** where your crosshair hits (max ~250 units from you), standing on the surface, facing you. It's **only drawn on your screen** (a clientside model), has **no collision** and **can't be hit**. Other players see nothing until you confirm.

**Controls (recommended):**

| Key | Action | Why |
|---|---|---|
| **Left click** | **Place** it here | Same as "fire" = do it. Your weapon doesn't fire while placing |
| **Right click** | **Cancel**; you **keep the item** (or the wood slot) | Natural opposite of left click |
| **Shift + mouse wheel** | **Rotate** around its upright axis, **15° per notch** (owner, v2.7): wheel up = clockwise, wheel down = counter-clockwise | Needed for turrets, cannons and fences (they have a facing). While Shift is held during placement the wheel turns the ghost and doesn't switch weapons; without Shift the wheel works as usual. Your view never locks. The ghost starts facing you, so most placements need no rotation. R reloads as normal |
| **Q** | Cancel too, and reopen the menu | Lets you change your pick quickly |

Wood stays in placement mode after a click, so you can place several in a row (cancel with right click). An item ends placement after one confirm (it's single use).
Placement also ends (= cancel, item kept) when the fight starts, you die, or your boss is destroyed.

**Valid vs invalid spot.** Every state is shown three ways: the ghost's **look**, a **word** in the label, and (at styling) a **colour**:

| State | Ghost | Label word |
|---|---|---|
| **OK** | Steady, see-through, solid outline (white at styling) | "Left click: place" |
| **Out of range** (spot > 500 units from your boss) | **Striped and flashing** (alpha pulse), red at styling | "**OUT OF RANGE** · 640 / 500 from your boss" |
| **Blocked** (inside a wall, a player, a boss or another prop) | Striped and flashing | "**BLOCKED** · something is in the way" |
| **Wood full** (20 / 20) | Striped and flashing | "**WOOD FULL** · 20 / 20 · remove a prop first" |

While invalid, left click does nothing except a short error click; the item is never used up by a failed try. The **build zone ring** (dashed circle around your boss, radius 500, only in placement mode) shows where valid space is. The server checks everything again on confirm; if it refuses, the ghost flashes red and the label shows the reason for **0.5 s** (restarts on each refusal). You can click again right away (owner: spammable), up to 8 tries per second.

**HUD while placing.** One label just under the crosshair (the #7 pickup prompt spot, which is otherwise empty while placing):

- Line 1, **what and state**: "**Combine Cannon** [EPIC]" (the tier box in the tier colour) (wood: "**Crate (small)** · 13 / 20"), or the invalid word in place of the item name: "**OUT OF RANGE** · 640 / 500 from your boss".
- Line 2, **controls**, always the same: "**Left click** place · **Shift + wheel** rotate · **Right click** cancel".

Everything else (boss card, enemy list, item cards, status line) stays as it is. The menu panel is closed while placing.

**Weapons have no ghost:** TAKE puts the weapon straight in your hands (switches to it) and the row vanishes. **I agree with this:** a weapon isn't placed in the world, so a ghost would only add a step. If you already carry that weapon, you get its ammo instead (rules designer's call).

## GMod notes

- **Menu:** Derma/vgui (allowed for menus): a custom-painted `DPanel` in the HUD palette, `SpawnIcon`/`ModelImage` for pictures, `SetTooltip` for full names. `MakePopup()` + `SetKeyboardInputEnabled(false)` so you can still move.
- **Reveal and item cards:** HUD, so **draw/surface only**: rounded boxes, outlines, text, PNG/spawn-icon materials, alpha, scale (draw at a scaled size), position slides. The flip is a horizontal width scale. No blur, glow or particles.
- **Ghost and ring:** `ClientsideModel` with alpha and `render` in the world (not HUD).
- Scaled from 1920×1080; menu text at least 18 px at 1080p, reveal names 20 px.
- Colour-blind safe: tiers by word on the colour + frame weight; states by words (USED, FULL, OUT OF RANGE, BLOCKED) and shapes.
- The UI only shows state and sends the player's choice; rolls, limits and range are on the server.

## Data the menu needs (for the lead / rules designer)

- Wood list: id, display name, model, size word. Your wood count and limit (20).
- Your 5 items: id, kind, display name, icon (or none), **tier**, used flag, take vs place.
- A "items given" moment (to start the reveal) in the first prep.
- Your boss's position and the build radius; whether your boss is alive.
- Current state and time left (already sent). Placement result (ok / out of range / blocked / full).

## Decided (lead's defaults, 2026-12-03, unless the owner overrules)

- **Q1. Key:** **hold Q** to open, release to close (Sandbox habit).
- **Q3. Unused items in later preps:** still usable; the strip comes back with them.
- **Q4. Rotation (owner):** **Shift + mouse wheel**, 15° per notch (v2.7, 2026-12-03; was hold R + mouse, free).
- **Q5. Weapons out of range:** can be taken anywhere.
- **Q6. Duplicates:** allowed (two rows, two tiles).
- **Q7. Reveal:** **about 5 s** (owner, changed from 2 s on 2026-12-03) with **no skip** (owner, v3.1). A Legendary gets a **chat line for everyone** (later the #5 feed), e.g. "Mika got a LEGENDARY Combine Cannon".
- **Q8. Item cards (was strip):** **prep only**.
- **Q9. Position:** under your boss card; the future **#5 feed moves to y ≈ 690** (v3.0, hud-layout.md).
- **Q10. A weapon you already carry:** you get its **ammo** instead.
