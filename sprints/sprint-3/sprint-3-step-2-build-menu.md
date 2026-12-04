# Sprint 3 · Step 2: Build menu + wood props

Back to the overview: [sprint-3.md](sprint-3.md)

| | |
|---|---|
| **Goal** | In prep, hold Q to open the build menu, pick a wood prop and place it with a ghost near your boss |
| **Files** | Rules designer: NEW `sv_build.lua`, `sh_config.lua` (`BuildProps`, `BuildMaxProps`, `BuildRadius`, `BuildReach`), `init.lua`, `cl_init.lua`. UX/UI designer: NEW `cl_buildmenu.lua` (the menu), NEW `cl_buildghost.lua` (ghost placement) |
| **Tests** | L1–L10 |
| **Status** | ✅ Built and tested (L1–L10 all ✅, 4 bugs fixed) |
| **Built** | 3 December 2026 |
| **Tested** | 3 December 2026 |

**Result legend:** ✅ pass · ❌ fail · ⚠️ works with issues · ⏳ not run yet · ➖ skipped (say why in Notes)

## Your choices for this step

| Topic | Choice |
|---|---|
| Opening | **Hold Q in prep**; release closes. In the fight Q stays locked |
| Panel | Centred, WOOD and ITEMS tabs (ITEMS is filled in step 2b) |
| Wood | ~10 HL2 wood props (lead lets the rules designer pick existing models: crates, pallets, boards, fence panels, a door), size word on each |
| Limit | Max **50** per player (owner, 2026-12-03; was 20), "12 / 50" on the tab and footer |
| Range | Only within **~500 units of your own boss** (current position) |
| Placing | Transparent ghost of the model, only you see it, no collision. **Left click** place · **Shift + mouse wheel** rotate (owner, changed from hold R + mouse) · **right click** cancel. Wood stays in placement mode for the next one |
| Feedback | OUT OF RANGE / BLOCKED / WOOD FULL as words on the ghost label; build zone ring around your boss while placing |
| Props when placed | **Physics props, not frozen** (owner): they fall and can be pushed by anyone; owned by you. (Physgun is step 3, health is step 4) |
| Cleared | At the next match (cleanup) |

## Tests

| # | Test | How | Expected | Result | Notes | Date |
|---|---|---|---|---|---|---|
| L1 | Menu opens in prep | Hold Q in prep | Panel with WOOD and ITEMS tabs; release closes | ✅ | Hold Q opens the panel with WOOD and ITEMS | 2026-12-03 |
| L2 | Locked in fight | Press Q in a fight | Locked notice, no menu | ✅ | Q in the fight: locked notice, no menu | 2026-12-03 |
| L3 | Ghost | Click a wood prop | Menu closes, see-through ghost follows your aim | ✅ | Ghost follows your aim, also on slopes | 2026-12-03 |
| L4 | Rotate | Hold R, move the mouse left/right | Ghost turns; release R and you aim normally | ✅ | Hold R + mouse turns the ghost | 2026-12-03 |
| L5 | Place | Left click on a valid spot | The prop appears there and settles with physics; counter goes up | ✅ | Props appear, settle with physics, counter goes up | 2026-12-03 |
| L6 | Several in a row | Keep clicking | Each click places another; right click stops | ✅ | Several in a row; right click stops | 2026-12-03 |
| L7 | Out of range | Aim > 500 units from your boss | OUT OF RANGE, nothing placed | ✅ | OUT OF RANGE far from the boss | 2026-12-03 |
| L8 | Blocked | Aim inside a wall or a player | BLOCKED, nothing placed | ✅ | BLOCKED only on players/bosses or real overlaps; touching crates fine (bugs #1–#2 fixed) | 2026-12-03 |
| L9 | Limit | Place 50 | WOOD FULL, the 51st is refused | ✅ | WOOD FULL at the 51st prop (limit 50) | 2026-12-03 |
| L10 | Fight starts while placing | Keep the ghost up when prep ends | Ghost and menu close; nothing extra placed | ✅ | Menu and ghost close when the fight starts | 2026-12-03 |

## Notes

- The 10 wood props: small crate, large crate, pallet, board, panel, wall panel, short fence, long fence, barricade, door.
- The toolgun Remover (to free a slot when you're at 20/20) comes in step 3; until then a placed prop stays.

## Bugs found in this step

| # | Test | What went wrong | Severity | Status | Fix |
|---|---|---|---|---|---|
| 1 | L8 | Placing says BLOCKED too often (owner's report) | Major | Being fixed: props still can't fully overlap, but placing is easier: small overlaps allowed (`BuildOverlap` = 8), floor and the placing player ignored; ghost sits on the surface | `sv_build.lua`, `sh_config.lua`, `cl_buildghost.lua` |
| 2 | L6 | First crate places fine, a second crate next to it says BLOCKED (owner) | Major | ✅ Fixed and retested (owner: works). Cause: the server checked a turned prop with one oversized box (up to 41 % too wide), which hit the neighbour; now checked in small columns. The ghost's step-back from a crate side is also corrected. A console line "Placement blocked by …" says what blocks | `sv_build.lua`, `cl_buildghost.lua` |
| 3 | L6 | Crates placed on top of or next to each other jump when they appear (physics pushes overlapping props apart) | Minor | ✅ Fixed and retested (owner: works great). Props spawn 2 units higher, settle, then go to sleep after 0.5 s; overlap tolerance 8 → 2; check columns narrowed so turned crates still fit | `sv_build.lua`, `sh_config.lua` |
| 4 | L3 | On a slope the ghost stays level instead of following the slope (owner) | Minor | ✅ Fixed and retested (owner: works really good). The ghost tilts to the surface (up to 45°, steeper = upright), the server accepts and checks the tilted angle | `cl_buildghost.lua`, `sv_build.lua` |
| 5 | L8 | After a refused placement the wait before you can try again is too long (owner) | Minor | ✅ Fixed and retested. No wait after a refusal (max 8 clicks/s), red flash 0.5 s | `cl_buildghost.lua` |
