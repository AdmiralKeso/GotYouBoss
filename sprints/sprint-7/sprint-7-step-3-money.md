# Sprint 7 · Step 3: Money

Back to the overview: [sprint-7.md](sprint-7.md)

| | |
|---|---|
| **Goal** | Every player earns money, shown on the HUD |
| **Files** | Rules designer: NEW `sv_money.lua`, `sh_config.lua`, `sv_commands.lua` (`gyb_givemoney`), `init.lua`, `cl_init.lua`. UX/UI designer: NEW `cl_money.lua` |
| **Tests** | $1–$4 |
| **Status** | ✅ Built and tested |
| **Built** | yes |
| **Tested** | yes |

**Result legend:** ✅ pass · ❌ fail · ⚠️ works with issues · ⏳ not run yet · ➖ skipped (say why in Notes)

## How it works

| Earn | Amount |
|---|---|
| Start of a match | $500 |
| Salary | $100 at every prep after the first (lead) |
| Kill a player (also through your guards/turrets) | $50 |
| Boss damage | $1 per 10 damage |
| Selling meth | Step 4 |

Money resets every match. A small "+$50" pops up when you earn.

## Tests (short)

| # | Test | Expected | Result | Notes | Date |
|---|---|---|---|---|---|
| $1 | Start | $500 on the HUD at match start | ✅ | Passed (owner: works) | 2026-12-04 |
| $2 | Salary | +$100 at the second prep | ✅ | Passed (owner: works) | 2026-12-04 |
| $3 | Fighting | Kill a bot: +$50. Damage a boss 100: +$10 | ✅ | Passed (owner: works) | 2026-12-04 |
| $4 | Reset | New match: back to $500 | ✅ | Passed (owner: works) | 2026-12-04 |

## Bugs found in this step

| # | Test | What went wrong | Severity | Status | Fix |
|---|---|---|---|---|---|
| — | | None yet | | | |
