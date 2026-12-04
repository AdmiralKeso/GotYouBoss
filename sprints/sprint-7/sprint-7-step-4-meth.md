# Sprint 7 · Step 4: Meth stations + dealers

Back to the overview: [sprint-7.md](sprint-7.md)

| | |
|---|---|
| **Goal** | Meth stations make packages you carry to a dealer and sell |
| **Files** | Rules designer: NEW `sv_meth.lua`, NEW entities `gyb_package.lua` and `gyb_dealer.lua`, `sv_buildings.lua`, `sh_config.lua`, `init.lua`, `cl_init.lua`. UX/UI designer: NEW `cl_meth.lua` (carry counter, dealer markers, hints) |
| **Tests** | M$1–M$5 |
| **Status** | ✅ Built and tested |
| **Built** | 4 December 2026 |
| **Tested** | 4 December 2026 |

**Result legend:** ✅ pass · ❌ fail · ⚠️ works with issues · ⏳ not run yet · ➖ skipped (say why in Notes)

## How it works

| Topic | Choice |
|---|---|
| Making | Each placed meth station makes a package every **40 s** (prep and fight) |
| Waiting packages (lead) | A station holds at most **3** uncollected packages |
| Pick up | **E** on a package at your station; carry up to **5** |
| Stealing | Anyone can pick up a package; dying drops all you carry |
| Dealers | **2 dealer NPCs** at random spots; they move each prep (lead). They can't be hurt |
| Selling (owner) | 1) **E** on a package at your station. 2) **E** on a dealer: each package becomes **$250 cash** that you carry. 3) **E** on **your own boss**: the cash becomes your money. Selling and handing in **only in fights** |
| Cash | Dropped when you die; anyone can pick it up (E) and hand it to their own boss. No carry limit (lead) |
| HUD | "Meth 2/5 · Cash $500", markers showing where the dealers are (lead) |
| Match end | Everything cleared |

## Tests (short)

| # | Test | Expected | Result | Notes | Date |
|---|---|---|---|---|---|
| M$1 | Making | A placed station makes packages (test mode: faster) | ✅ | Passed (owner: works all) | 2026-12-04 |
| M$2 | Carry | E picks up; HUD shows the count, max 5 | ✅ | Passed (owner: works all) | 2026-12-04 |
| M$3 | Selling | In a fight: E on a dealer turns packages into cash; E on your boss adds it to your money; both refused in prep | ✅ | Passed (owner: works all) | 2026-12-04 |
| M$4 | Dropping | Die carrying meth and cash: both drop; they can be picked up | ✅ | Passed (owner: works all) | 2026-12-04 |
| M$5 | Dealers | 2 dealers, marked, new spots each prep, can't be hurt | ✅ | Passed (owner: works all) | 2026-12-04 |

## Bugs found in this step

| # | Test | What went wrong | Severity | Status | Fix |
|---|---|---|---|---|---|
| — | | None yet | | | |
