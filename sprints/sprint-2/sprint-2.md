# Sprint 2: M2 bosses (overview)

| | |
|---|---|
| **Goal** | Every player has a boss to protect. Bosses can be hurt and killed, you can send yours somewhere, and the last boss left wins. First real match |
| **Scope** | Boss NPC, damage + limit, boss death + winning, move order (G), respawn near your boss, HUD: own boss card + enemy list. Not in it: prep/fight loop, scoreboard, items, building |
| **Status** | ✅ **Accepted** by the game designer |
| **Started** | 2 December 2026 |
| **Finished** | 3 December 2026 |
| **Tested by** | Game designer (solo with bots on gm_construct) |

**How this sprint runs:** the lead asks the step's questions and lists its files → the owner says yes → the rules designer builds the rules code and the UX/UI designer builds the HUD code → the lead reviews → the owner tests → next step. When all steps pass, the owner says "sprint 2 is accepted" and the lead delivers the sprint output below.

---

## Your choices for this sprint

| Topic | Choice |
|---|---|
| Look | A random HL2 citizen model per boss, each match |
| Health | 1000 |
| Damage limit | Max 200 damage per second per boss (all attackers together) |
| Invincible | In prep, like players |
| Move | Look + **G** (rebindable): the boss walks there, any time, anywhere, no cooldown |
| Speed | Slower than players (~60 %) |
| When idle | Stays exactly where it was sent |
| Your boss dies | You keep playing, but no more respawns; after your next death you spectate |
| Winning | Last boss left wins right away; at 20:00 the highest boss health % wins (under 1 % apart = draw) |
| Respawn | Near your boss (~300 units), not at your spawn spot |
| Name tag | Only above your own boss |
| Own boss | You can't damage it |
| Collision | Bosses are solid for everyone |
| Owner leaves | They lose; boss removed at once, counts as destroyed; reconnect = spectate |
| Announcements | Chat line for boss deaths and wins (until feed/scoreboard) |
| HUD | Your own boss card (top-left) + every enemy boss with player name, health bar and % (top-right). Fixed order (no LOWEST tag), player number badges, being-hit outline, UNDER ATTACK / CRITICAL, destroyed bosses stay greyed at 0 % |

## Build steps (proposed; one file each once approved)

| Step | What | Built by | Status |
|---|---|---|---|
| 1 | [**Boss appears:**](sprint-2-step-1-boss-appears.md) at the start of each match your boss stands on your spot. Random citizen model, 1000 health, never attacks, stays put, invincible in prep, removed when the match ends | Rules designer + UX/UI designer | ✅ Built and tested |
| 2 | [**Damage, death and winning:**](sprint-2-step-2-damage-winning.md) damage limit 200/s, boss death → no more respawns for its owner, last boss left wins, 20:00 → highest boss health %, respawn near your boss | Rules designer | ✅ Built and tested |
| 3 | [**Move order:**](sprint-2-step-3-move-order.md) look + G sends your boss there at ~60 % player speed; "can't go there" if unreachable | Rules designer + UX/UI designer | ✅ Built and tested |
| 4 | [**HUD:**](sprint-2-step-4-hud.md) your boss card top-left, enemy boss list top-right (name + bar + %), following the HUD design | UX/UI designer (rules designer networks the boss data) | ✅ Built and tested |
| 5 | [**Test commands + docs:**](sprint-2-step-5-test-commands.md) e.g. hurt or kill a boss on command, AGENTS.md update | Rules designer + lead | ✅ Built and tested |

---

# Sprint output

*Final, after you accepted sprint 2 on 3 December 2026.*

## 1. Status at a glance

| | |
|---|---|
| **Build progress** | 5 / 5 steps built and tested |
| **Tests** | 39 passed · 1 covered (G11 reconnect, needs a real player) · 0 failed |
| **Open bugs** | 0 (1 found in step 5, fixed and retested) |
| **Blockers** | None |
| **Overall** | ✅ Sprint 2 accepted |

## 2. What was built

| Step | Result |
|---|---|
| 1 Boss appears | ✅ Every player in the match gets a boss on their spot: a random HL2 citizen, 1000 health, never attacks, solid, "Your boss" tag above your own. Removed when the match is over |
| 2 Damage, death, winning | ✅ Damage only in the fight, never from the owner, max 200 per second. Destroyed boss → chat line, its owner no longer respawns. Last boss left wins; at 20:00 the highest boss health wins (draw within 1 %). Owner leaves → loses, boss removed. Respawn near your boss |
| 3 Move your boss | ✅ Look + G (changeable with `gyb_boss_key`): the boss walks there at ~60 % of your speed and stays. "On its way" / "can't go there" feedback |
| 4 Boss HUD | ✅ Your boss card top-left (number, bar, %, UNDER ATTACK, CRITICAL, DESTROYED / LEFT) and every enemy boss top-right (number, name, bar, %, hit outline, skull when destroyed, exit symbol when the owner left), correct even far away |
| 5 Test commands | ✅ `gyb_bossdamage` and `gyb_killboss`; AGENTS.md matches what was built |
| Extra | Temporary phase box ("Prep phase · 0:08" / "Fight phase · 0:42") always shown until release |

## 3. Test results per step

| Step | Passed | Failed | Covered |
|---|---|---|---|
| 1 Boss appears (F) | 8 | 0 | 0 |
| 2 Damage, death, winning (G) | 10 | 0 | 1 (G11) |
| 3 Move order (H) | 7 | 0 | 0 |
| 4 Boss HUD (I) | 10 | 0 | 0 |
| 5 Test commands (J) | 5 | 0 | 0 |

## 4. Decisions made during this sprint

- Boss: random HL2 citizen, 1000 health, max 200 damage per second, invincible in prep, can't be hurt by its owner, solid, tag only above your own
- Move with G (rebindable), any time, anywhere, no cooldown, ~60 % speed, stays put
- Boss destroyed → keep playing, no more respawns; last boss left wins; 20:00 → highest boss health %
- Owner leaves → loses, boss removed; rejoining spectates; boss deaths and wins announced in chat
- Respawn near your boss
- HUD: your boss card + enemy list, fixed order, number badges, hit outline, no LOWEST tag, exit symbol for players who left
- Phase box back, always shown until release (removed in M6)
- Sprints in their own folders
- Work split: the lead plans, reviews and guides tests; the rules designer builds rules code; the UX/UI designer builds HUD code

## 5. Moved to later sprints

| Item | Why |
|---|---|
| Prep/fight loop until 20:00 + scoreboard + building (wood, toolgun, build near your boss) | Its own sprint |
| Boss guards (2 HL2 rebels per boss, back after 2 minutes, stay near the boss) | Its own sprint, after bosses |
| 5 prep items + rare drops every ~5 min | Items sprint |
| Enforcing the 2–8 player limit on joins | Before release |
| Real checks: G3 (damage limit vs. RPG), G11 (rejoin with a real player), C8, E5 | Playtest with friends |

## 6. Questions for you

| # | Question | Your answer |
|---|---|---|
| 1 | Which sprint is next: **the prep/fight loop + scoreboard + building**, **boss guards**, or **items**? | |
| 2 | The 5 prep items: do they come back on respawn, or only once per match (lead's suggestion)? | |
| 3 | Guards: their health and weapons, and do guard kills count for the owner? | |
| 4 | Scoreboard contents: boss health, kills, deaths, anything else? | |

## 7. Sign-off

**Done when:** every player has a boss, bosses can be hurt and destroyed within the rules, you can move yours, the last boss left wins, and the HUD shows every boss's health with player names (F1–J5 all ✅, or ➖ with a reason).

| Sign-off | Name | Date | Decision |
|---|---|---|---|
| Lead (Claude) | Claude | 2026-12-03 | ✅ Recommend accept: all tests pass or covered, 0 open bugs |
| Game designer | Owner | 2026-12-03 | ✅ **Accepted** ("Sprint 2 is accepted") |
