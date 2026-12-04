# HUD layout: overall structure

Status: **v8: #10 phase text box removed; prep/fight loop + #11 end-of-round scoreboard accepted by the owner** (2026-12-02). Prep = build phase, always (Q10 answered). First prep length, invincibility and scoreboard contents still open (Q10b–Q12). The rest of the layout (v4) is still awaiting lead review.
Wireframe: [wireframes/hud-live.html](wireframes/hud-live.html) (live, the source of truth). Shown inline in chat after every change.

## Changelog
- **v11** (2026-12-03, owner decision): the item strip is replaced by a **column of item cards** under #1 your boss card (x = 38, y = 158 to 676, 260 px wide, prep only; see [build-menu.md](build-menu.md) v3.0). **#5 event feed (not built yet) moves down to y ≈ 690.** The wireframe files don't show this yet. To check when #5 is built: GMod's chat uses the same lower-left area.
- **v10** (2026-12-03, lead decision, build menu Q9): the new **item strip** (see [build-menu.md](build-menu.md)) sits directly under #1 your boss card (y = 132, 460 × 80, prep only), so **#5 event feed moves down to y ≈ 230**.
- **v9** (2026-12-03, owner decision): **#1 your boss card and #4 enemy list accepted for sprint 2**, as designed in v4, **without the LOWEST tag** (owner: not necessary): fixed order, slot number badges 1–8, being-hit outline, UNDER ATTACK / CRITICAL, destroyed bosses greyed with skull and 0 %. Q6 settled: fixed order and number badges.
- **v8** (2026-12-02, owner decision): owner said yes to the v7 loop + scoreboard, and **removed the #10 phase text box** ("Prep phase" / "Fight phase"). The phase now shows only on the #2 timer ("prep · next fight in 0:55", "fight 1 · 1:55"). Number 10 stays retired.
- **v7** (2026-12-02, lead, owner request): the wireframe now plays the full round: **30 s prep → 2 min fight → 1 min prep → 2 min fight → … until 20:00** (the last fight runs to the end) **→ scoreboard**. #2 timer shows the total round time left with the phase time underneath. New **#11 end-of-round scoreboard** replaces the "<name> WINS" banner. New buttons: "Skip phase" and "Skip to 20:00".
- **v6.1** (2026-12-02, owner decision): #10 phase text box moved to **upper-centre**, under the timer, so it never covers the crosshair.
- **v6** (2026-12-02, lead, owner decision): **#3 next-drop countdown removed.** Items are no longer dropped every 30 s: each player gets **5 random items spawned at their spot at the start of prep** (the same 5 again on every respawn), plus a **rare drop about every 5 minutes** with no countdown (feed line only). #5 feed and #7 pickup prompt now also cover the prep items. Wireframe updated.
- **v5** (2026-12-02, lead, owner decision): added **#10 phase text box**: centred, "Prep phase" / "Fight phase", stays the whole phase. No "round over" message. The FIGHT! banner (#6) is dropped, and the timer label in ENDED changes from "ROUND OVER" to "NEXT ROUND". Wireframe updated.
- **v4** (2026-12-02): one player per boss. No teams. Enemy list holds 1–7 compact rows with owner name, slot badge, bar and %, in a fixed order with a "lowest" tag. Event feed moved to the left under your own boss card, so it never competes with a long enemy list. All team wording removed.
- **v3** (2026-12-02): user requirement: all enemy boss health is always displayed (hard rule for #4).
- **v2** (2026-12-02): lead review. #5 feed carries player kills too, GMod default killfeed hidden. #8 is HUD. #9 kept separate.
- **v1** (2026-12-02): first layout, 9 elements.

## Layout principle

- **Top edge = the scoreboard of the fight.** Bosses and time sit along the top. (#3 next-drop countdown was removed in v6; the number stays retired so the other numbers don't shift.)
- **Centre stays clear.** Only short-lived contextual things near the crosshair.
- **Bottom corners are left alone** for the HL2 health/ammo HUD and Workshop HUDs.
- **Fixed positions.** No element moves because of the player count. Only the enemy list grows downward.
- Positions are in % of the screen so it works from 1366×768 to 4K.

## Player identity (new in v4)

Every player owns exactly one boss. Each player gets a **slot number badge (1–8)**. The same badge marks their boss everywhere: the enemy row, feed lines, banners, and later the world marker on the boss (world markers are out of HUD scope; that's a note for the lead). Each slot will also get a colour at the styling stage. The **number carries identity, colour only supports it**, so it stays colour-blind safe with 8 players. (4 shapes, like we had for teams, aren't enough for 8.)

## Elements

| # | Element | Position | Priority | Shown when | Why |
|---|---|---|---|---|---|
| 1 | **Your boss card**: your slot badge, "YOUR BOSS", HP bar + %, under-attack and critical states | Top-left, largest (~24 % wide) | 1 | Always, PREP → ENDED | Most important info. In free-for-all nobody else defends your boss, so the under-attack alert matters even more. |
| 2 | **Round timer**: "ROUND · 19:55" = total time left of the 20:00. Underneath, **the current phase**: "fight 1 · 1:55 · 8 bosses", "prep · next fight in 0:55" or "last fight · …". Since v8 this is the only place the phase is shown. In the first prep: "PREP · 0:30" | Top-centre | 5 | Always (WAITING shows "Waiting for players 1/2", ENDED "NEXT ROUND · 0:10") | Standard spot; small. Two times: the whole round and the current phase. |
| 4 | **Enemy boss list**: one compact row per enemy (slot badge, owner name, bar, %) | Top-right, 1–7 rows growing downward (~18 % wide, max ~31 % of screen height) | 2 | Always, PREP → ENDED. **Hard rule, see below.** | Full overview of every target. |
| 5 | **Event feed**: boss killed, player killed, "5 items spawned at your spot", rare drop spawned, item taken. Max 4 lines, fade after ~6 s | **Left, under your boss card and the item card column, top at y ≈ 690** (moved in v4, lowered in v10 and v11) | 5 | On events | A fixed spot that never collides with a 7-row enemy list. It reads as "news about the fight" next to your own status. Chat sits lower on the left, with a clear gap. |
| 6 | **Centre banner**: one at a time (YOUR BOSS HAS FALLEN, BOSS DOWN: <name>). The winner is now shown on #11 | Upper-centre | 1 (critical only) | A few seconds | Only for events that change your round. Queued, never stacked. |
| 7 | **Pickup prompt**: "[E] Pick up Rocket Launcher" + category label | Just below the crosshair | 3 | Looking at one of your prep items or a rare drop within use range (PREP and ACTIVE) | Has to be where you're already looking. |
| 8 | **Off-screen boss arrow** | Screen edge, pointing at your boss | 1 | Your boss is under attack and off-screen | Tells you which way to run. |
| 9 | **Personal status line**: Respawning in 5 · LAST STAND (your boss is dead, you're alive) · Eliminated, spectating · Spawn menu locked | Bottom-centre, above the HL2 HUD | 4 | When something about you changes | One fixed spot for "what's happening to me". |
| 11 | **End-of-round scoreboard**: title (YOU WIN / <name> WINS / DRAW) + reason + "next round in 0:10", then one row per player: place, slot badge + name, boss health % (☠ 0% if dead), kills, deaths. Winner on top, then by boss health, then kills. Your row in bold | Centre, large (~47 % wide) | 1 | The whole end pause (ENDED) | **Owner request (2026-12-02): the round ends with a scoreboard.** Contents are a lead proposal, see Q12 |

Not ours, kept clear: HL2 health (bottom-left), HL2 ammo (bottom-right), GMod chat (left, lower half). GMod's default killfeed is hidden; #5 replaces it.

### Hard rule: all enemy boss health is always displayed (#4)

User requirement, non-negotiable. Later element designs may not weaken it.

- **One row per enemy boss**, 1 to 7 rows (2–8 players).
- **Always visible from PREP to ENDED.** Never collapsed, hidden, auto-faded, merged into a summary, or shown only on hover or key press.
- **Each row shows a health bar plus a percentage.** The % is the number, because boss max HP can change per round.
- **Dead bosses stay in the list** as a greyed skull row at 0%, in the same position.

### Enemy row (compact)

One line, ~44 px tall at 1080p (~31 px at 768p), ~380 px wide (~20 % of the screen):
`[slot badge] Owner name (cut to ~14 chars…) | bar | 63%`

- 7 rows plus gaps take ~340 px of height: top-right down to about 1/3 of the screen. The rest of the right side stays empty.
- Text is 18 px at 1080p, so ~13 px at 1366×768. That's the smallest we should go; the % uses the same size, in bold.
- **Being hit** (by anyone): heavy outline on the row for ~1.5 s.
- **Lowest-HP tag**: the alive enemy with the lowest % gets a small "LOWEST" tag on its row.
- **Dead**: greyed row, skull icon, bar empty, "0%". The name stays.

### Sort order: recommendation = fixed order + "lowest" tag

| Option | Pros | Cons |
|---|---|---|
| **Fixed order** (by slot number) | Rows never move, so you learn "Mika is row 3" and can glance without reading. Matches the badge on the boss in the world. | The weakest target isn't automatically at the top. |
| Sort by HP, lowest first | The best target is always on top. | Rows jump during fights, exactly when players glance for under a second. You misread whose bar is whose. Two bosses trading places flicker. |

**Recommend fixed order**, with the **LOWEST** tag so the best target still stands out without anything moving. (A middle option, re-sorting only on boss death, still makes rows move at a dramatic moment; not worth it.)

## Things that assumed teams (removed or reworked in v4)

- "Team shape" on the own boss card → your slot badge.
- Team colour strip → slot colour (styling stage).
- "RED WINS" → "<name> WINS"; "RED BOSS DOWN" → "BOSS DOWN: <name>".
- Feed lines use player names and badges: "[3] Mika's boss killed by [1] You".
- LAST STAND now means your own boss is dead but you're still alive. No teammates involved.
- Timeout banner lists the top few: "Time's up: [2] Garrett 62% · [5] Pixel 40% · …" (max 3 names, then "…").

## Alternatives considered

- **All bosses in one top-centre strip.** With 8 players it gets too wide and pushes the timer aside. Rejected.
- **Enemy list on the left under your card.** It would merge "mine" and "theirs" into one column, and your own boss would lose its distinct spot. Rejected.
- **Feed under the enemy list (v3 placement).** With 7 rows the feed would start at ~40 % of screen height and drift with the player count. Rejected for a fixed left position.
- **Minimap.** Too heavy for arbitrary Workshop maps. Rejected.

## Open questions

- **Q9. Boss move order (owner decision, M2).** You can send your boss anywhere by looking at a spot and pressing a key. The HUD will need feedback for this: e.g. a short marker where it's going and a "moving" state on #1 your boss card. To design once bosses are planned.

- **Q8. Winner banner (#6).** Solved by #11 in v7: the winner is shown on the scoreboard, not as a banner.
- **Q10. Loop timing.** Answered by the owner: **every prep is the build phase, the first prep included.** No separate build phase.
- **Q10b. First prep length.** The wireframe still plays 30 s for the first prep and 1 min for the others. Should the first prep also be 1 min, since it's a build phase too? Awaiting the owner.
- **Q11. Invincible in every prep?** The wireframe shows the shield note in every prep. Awaiting the owner.
- **Q12. Scoreboard contents (#11).** Proposal: boss health %, kills, deaths. Anything to add or remove (e.g. damage to bosses, bosses killed)? Awaiting the owner.

- **Q4. Player cap.** I'm designing for up to 8 players (7 enemy rows). If the rules designer allows more than 8, the list needs a second column or smaller rows; tell me before we go further.
- **Q6. Conflict with the rules proposal.** `design/rules/solo-bosses.md` (not accepted yet) mentions a "sorted" enemy list and 8 colours + shapes. I recommend a fixed order with a LOWEST tag, and number badges instead of shapes (8 distinct shapes don't read at row size). The lead should pick one before either is accepted.
- **Q5. Respawning.** Rules weren't stated for free-for-all. I'm assuming you respawn while your own boss is alive (status line #9). Confirm with the rules designer.

## Data the HUD needs (for the lead)

- Per boss: owner player (name, slot number 1–8), HP, max HP, alive, last-damaged time, position (for #8).
- Round: state, end time of the current state, bosses left. (No next-drop time since v6.)
- Events: boss killed (owner, attacker), player killed (victim, attacker), prep items spawned (for you), rare drop spawned (category), item picked up (player, item name), round ended (winner, reason, final HP % per boss).
- Looked-at item or crate: display name + category (for #7).
- Local player: own slot, respawn time, eliminated/spectating flag (for #9).

## Constraint for all wireframes and mockups

Only use what GMod's `draw`/`surface` can reproduce: rectangles, rounded boxes, lines, text, PNG icons, alpha pulses. No blur, shadows or gradients in the HUD itself.
