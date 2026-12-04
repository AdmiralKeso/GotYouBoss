# Sprint 4, step 4: item cards on the left

**Status:** 🧪 Built, waiting for your test (approved 3 December 2026)

## Your choices

| Topic | Choice |
|---|---|
| Reveal | Cards flip in at the centre as before, then **fly to the left**. The small item strip is removed |
| Layout | **A single column** of wide, low cards under your boss card |
| Which items | **Only this prep's 5.** Older unused items stay in the Q menu |
| Used item | The card **stays, greyed, with "USED"** (the Q menu still removes the row) |
| Visible | **Prep only** |

## Files

| File | Change | Who |
|---|---|---|
| `gamemode/cl_items.lua` | Card column replaces the strip | UX/UI designer |
| `design/hud/build-menu.md` | Strip design updated | UX/UI designer |
| `design/hud/hud-layout.md` | Planned event feed moves below the column | UX/UI designer |

## Details from the build

- Column at x = 38, y = 158 to 676 (1080p), cards 260 × 90, under the boss card including its guard line.
- Order is the same as in the build menu. A card never moves once placed.
- An extra item from `gyb_giveitem` is added at the bottom if there's room; if the column is full, the key hint shows "+1 more new".
- After a reconnect there are no cards until the next prep's batch.
- Lead review (code read only): OK. Lead corrected the y positions in the two design files.

## Tests

| # | Check | Result |
|---|---|---|
| D1 | `gyb_testmode 1`: 5 cards flip in at the centre and fly into one column under your boss card, no overlap, readable, left-click skip works, no Lua errors | |
| D2 | Take a weapon and place an item: those cards stay, greyed with USED. `gyb_giveitem legendary`: cards stay, hint shows "+1 more new" | |
| D3 | Cards gone in the fight; next prep shows only the 5 new ones; chat doesn't cover the lower cards; nothing left after `gyb_end` + `gyb_start` | |

## Results and bugs

—
