# Sprint 6: spawn grid box + top-down building (overview)

| | |
|---|---|
| **Goal** | A square base at your spawn where you can build normally or from above, with optional grid snapping and grid lines |
| **Scope** | Grid box, build rules inside it, snapping and grid lines, top-down view. Nothing existing is removed. Sprint 5 (vehicles, docs) is on hold |
| **Status** | ✅ **Accepted** by the game designer |
| **Started** | 3 December 2026 |
| **Finished** | 4 December 2026 |
| **Tested by** | Game designer (solo with bots) |

**How this sprint runs:** the lead asks the step's questions → the owner says yes → the rules designer builds the rules code and the UX/UI designer the view and controls → the lead reviews → the owner tests (short checks).

---

## Your choices

| Topic | Choice |
|---|---|
| Grid box | **1600 × 1600** square at your spawn spot (where you and your boss start) |
| Building in it | Any time in prep, even if your boss has left |
| Outside it, near your boss | **Exactly as now** (~500 units, first person) |
| Modes | In the box you **choose top-down or normal** building |
| Switch view | **V** |
| Top-down camera | **WASD** pans, **mouse wheel** zooms, click with the mouse cursor to place |
| Rotate in top-down | **Q / E** |
| Normal building | **Alt** = snapping on/off, **H** = grid lines on/off |
| Grid cells | Match the prop you hold (back to this on 2026-12-04, after trying fixed squares) |
| Wood | **Frozen by default**; physgun unfreezes by grabbing, right-click freezes; unfrozen stays unfrozen in fights |
| Toolgun | **Removed**; aim at your own wood and press **R** to remove it |
| Lead's details | Snapping works for wood and items. While placing in top-down, Q rotates, so right click closes the ghost first and then Q opens the menu. In top-down the "close to you" reach limit doesn't apply inside the box |

## Build steps (proposed; one file each once approved)

| Step | What | Built by | Status |
|---|---|---|---|
| 1 | ~~Wireframe~~ | — | ➖ Skipped: owner needs no design |
| 2 | [**Grid box rules:**](sprint-6-step-2-grid-box.md) the 1600 box at your spot, building allowed inside it | Rules designer + UX/UI designer | ✅ Built and tested |
| 3 | [**Normal building:**](sprint-6-step-3-snap-lines.md) snapping (Alt) and grid lines (H) | UX/UI designer (rules designer: server check) | ✅ Built and tested (+ bottom-centre key hints in prep) |
| 4 | [**Top-down view:**](sprint-6-step-4-topdown.md) V, WASD, zoom, cursor placing, Q/E rotate | UX/UI designer + rules designer | ✅ Built and tested |
| 5 | **Docs** | Lead | ✅ AGENTS.md matches what's built |

---

# Sprint output

*Final, after you accepted sprint 6.*

## Status at a glance

| | |
|---|---|
| **Build progress** | All steps done (wireframe skipped on request) |
| **Tests** | 11 / 11 passed (grid box W1–W3, snapping X1–X3, top-down Y1–Y5) |
| **Open bugs** | 0 (grid fit and square cells changed and retested) |
| **Overall** | ✅ Sprint 6 accepted |

## What was built

- A 1600 × 1600 grid box at your spawn: build there any time in prep; near your boss outside it works as before
- Normal or top-down building (V; WASD, wheel zoom, Q/E rotate)
- Alt snapping to a grid that matches the held prop; H grid lines across the whole box
- Key hints at the bottom-centre during prep
- Wood frozen by default; the physgun unfreezes, right-click freezes; R removes your own wood; the viewed prop is highlighted; no toolgun
- Your own guards, turrets, items and wood never hurt you or your boss
- Placed turrets and other tippable items stay upright and frozen, and turrets still shoot

## Moved to later

| Item | Why |
|---|---|
| Sprint 5 rest: vehicles as items, docs | On hold since sprint 6 started |
| Rare drops, polish and release (remove the phase box, drag-in folder) | Not started |
| Checks with friends (N10, G3, G11, C8, E5) | Playtest |

## Sign-off

| Sign-off | Name | Date | Decision |
|---|---|---|---|
| Lead (Claude) | Claude | 2026-12-04 | ✅ Recommend accept |
| Game designer | Owner | 2026-12-04 | ✅ **Accepted** ("Sprint 6 is accepted") |
