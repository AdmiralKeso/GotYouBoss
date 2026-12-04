# Solo bosses: one player per boss (free-for-all)

Status: **awaiting lead review** (rules designer, 2026-12-02). Nothing here counts until the user accepts it.

The user's change: *"just one person per boss"*. Every player owns one boss. There are no multi-player teams. This replaces the team model in `AGENTS.md` §1–§2 and revises `review.md`. The table at the end lists what happens to each `review.md` item.

In one sentence: **you guard your own boss alone, and the last boss alive wins.**

---

## S1. Player and boss count

**Rule.**
- A round needs at least `GYB.Config.MinPlayers` = **2** players and seats at most `GYB.Config.MaxBosses` = **8**.
- The real maximum for a map is `min(MaxBosses, bases that fit on the map)` (see S2). Players beyond that wait in a queue and spectate. The queue goes first come, first served, and queued players get a seat next round before new joiners.
- **Mid-round joiners spectate until the next PREP.** There's no team to join any more, and a new boss in the middle of the round would get a free start with full HP.
- A player who joins **during PREP** gets a base and a boss if a seat is free.
- **Disconnect:** a player who leaves during PREP or ACTIVE is eliminated and their boss is removed. Nobody gets credit for the kill. Leaving the boss behind as a free target would make an empty base a reward for whoever happens to be closest.
- If fewer than 2 bosses remain because of disconnects, the last one wins. If no one is left, the round is a draw and the game goes back to WAITING.

**Why 2–8.** 8 bases need a big map. Beyond 8, the HUD can't list every boss legibly and most bases end up cramped. Servers with large maps can raise `MaxBosses`.

## S2. Bases for N players

**Problem.** `BaseMinDistance` = 2000 works for 2 bases. For 8 it fails on almost every map: even `gm_construct` struggles to fit 4 spots 2000 units apart.

**Rule.**
- Same priority order as `review.md` #1: admin-placed points for this map first, then the map's own spawns, then automatic spots that are as far apart as possible on the navmesh, then `info_player_*` if there's no navmesh.
- **The distance requirement depends on player count:** `BaseMinDistance` = **2000** for 2 bases, then down by **150** per extra base (`GYB.Config.BaseMinDistanceStep`), never below `GYB.Config.BaseMinDistanceFloor` = **900**. For example: 4 bases need 1700, 8 bases need 1100.
- If the map can't fit enough bases at the floor distance, **the round seats fewer players** (the most bases that fit, at least 2). The rest queue (S1), and admins get a warning telling them to place points.
- Admin-placed points set the map's maximum: if an admin placed 6 points, at most 6 bosses.
- Bases are reassigned randomly every round (replaces "teams swap bases").

**Impact.** Implementation: the base picker gets a target count and a shrinking distance. HUD: queued players need a "you're in the queue (position 2)" message.

## S3. Defending alone: respawn, protection, camping

**Problem.** When you die, your boss is undefended until you're back. With a team, a teammate covered for you; now nobody does. Wave respawn (`review.md` #4) only made sense for teams.

**Rule.**
- **Respawn after `GYB.Config.RespawnTime` = 5 s**, as long as your boss is alive. No waves.
- **While its owner is dead, a boss takes half damage** (`GYB.Config.BossOwnerDeadDamageScale` = **0.5**). Killing the guard still pays off (the boss can't be defended for 5 s), but one lucky kill doesn't cost a quarter of the boss's HP. Rough numbers: 1 attacker, 5 s, half of 50/s = about 125 damage (~13 %) instead of ~250 (25 %).
- **Spawn protection:** `GYB.Config.SpawnProtection` = **2 s**, ends early when you fire.
- **Random spawn point:** you respawn at a random spot inside your base, at least `GYB.Config.SpawnBossDistance` = **200** from the boss. Campers can't pre-aim one fixed point.
- **No extra anti-camping rule is needed.** A player camping your base leaves their own boss undefended, and their boss shows "under attack" to them the moment anyone else finds it. In free-for-all, camping punishes itself. The no-build zone (S7) stops turret camping.

**Alternative considered.** A short full invulnerability for the boss after its owner dies: it removes the core "kill the guard, then hit the boss" moment, so I don't recommend it.

**Impact.** HUD: respawn countdown; a "boss vulnerable: you're dead" hint during the countdown (shows the half-damage state). Implementation: owner-dead check in the boss damage hook.

## S4. Ganging up and kingmaking

**Problem.** Several players can attack one boss at once, either the weakest (bullying) or the leader (kingmaking). The lead's per-attacker damage cap from `review.md` #2 (25 + 25 per attacker, max 100/s) rewards that.

**Analysis.**
- Ganging up on the **leader** is good in free-for-all: it's natural anti-snowball.
- Ganging up on the **weakest** ends a player's round early. That's the real risk.
- Every player who joins a gang leaves their own boss unguarded. That's already a strong natural limit.

**Rule.**
- Keep the per-hit cap (`BossMaxHitDamage` = **100**) and the scaling cap, but **lower the maximum to 75/s** (`BossDpsMax` = **75**, i.e. it stops growing after 2 attackers). One attacker: a full boss lasts at least ~20 s. Two or more: at least ~13 s. A gang of 4 isn't faster than a pair, so ganging up has a ceiling.
- **Boss kill reward:** whoever did the most damage to a boss in its last 30 s gets a free crate at their feet (`GYB.Config.BossKillReward` = true, rolled from the offense or defense category). This pushes players to finish bosses instead of waiting for others to do it ("third-partying"), and only one player gets the reward, so a gang can't share it.
- **Kill credit:** the attacker with the most damage in the last 30 s, not the last hit. This stops someone stealing the kill with one shot at 1 HP.

**Impact.** HUD: kill feed "X destroyed Y's boss"; crate marker for the reward. Implementation: per-boss damage log (attacker → damage, last 30 s), used for credit and the reward.

## S5. Boss HP

**Problem.** `BossHealthBase` 600 + `BossHealthPerEnemy` 100 assumed all enemies attack one boss. In free-for-all, 7 enemies spread over 7 other bosses. 8 players would give 1300 HP: too much, and rounds would drag.

**Rule.** `BossHealthBase` = **800**, `BossHealthPerEnemy` = **50**, fixed at the start of ACTIVE.

| Players | Boss HP |
|---|---|
| 2 | 850 |
| 4 | 950 |
| 8 | 1150 |

HP% decides timeouts, so all bosses are equal anyway (they all have the same HP in a round).

## S6. Round time, elimination and Showdown

**Problem.** A 15-minute round is long for a 1v1 and maybe short for 7 eliminations. The first player out in an 8-player round could wait more than 10 minutes. `PostEliminationTime` (cut to 5 minutes after each elimination) would end 8-player rounds far too early.

**Rule.**
- **Round time scales:** `GYB.Config.RoundTimeBase` = **360 s** + `GYB.Config.RoundTimePerPlayer` = **60 s**, capped at `RoundTime` = **900 s**. 2 players: 8 min. 5 players: 11 min. 8 players: 14 min.
- **Showdown** (from `review.md` #3) starts at whichever comes first: the last **180 s** of the round, or **when only 2 bosses remain** (then the remaining time becomes `min(time left, 180 s)`). This replaces `PostEliminationTime`. The final duel is always short and visible.
- **Revenge for eliminated players** (`GYB.Config.RevengeMode` = true):
  - When your boss dies, you keep playing as a **Revenant**: you respawn (after `GYB.Config.RevenantRespawn` = **10 s**) and can only hurt **the player who got credit for killing your boss, and their boss**.
  - A Revenant deals half damage to that boss (`GYB.Config.RevenantBossDamageScale` = **0.5**), can't pick up crates or deploy, and keeps their weapons.
  - If your revenge target is eliminated, you spectate for the rest of the round.
  - Revenants can't win and don't count as a "boss alive".
  - Why: the eliminated player has something to do, and the strongest player (the one who kills the most bosses) collects the most Revenants. That's anti-snowball with a clear story ("they took my boss, now I'm coming for theirs").
- If `RevengeMode` is off, eliminated players spectate (with the Showdown rule, the wait is still shorter).

**Alternatives considered.** Eliminated players respawn freely and can hurt anyone: kingmaking by spite. Eliminated players simply spectate: simplest, but with 8 players the first one out can wait 10+ minutes.

**Impact.** HUD: a Revenant state (target name, target boss marker, "you can't pick up crates"); kill feed; Showdown banner when 2 remain. Implementation: Revenant flag on the player, damage filter (target only), no-pickup flag.

## S7. Drops and deployables for N players

**Drops.**
- Crates per drop: `ceil(players alive / GYB.Config.PlayersPerCrate)` with `PlayersPerCrate` = **3** (lower than the team value of 4, because every player now plays alone): 2–3 players: 1 crate, 4–6: 2, 7–8: 3. `MaxDrops` = **6**.
- **Fair placement with many bases:** an exact "equally far from every base" rule only works for up to 3 bases. Rule: a spot's **nearest** base must be at least `DropMinBaseDistance` = **600** away, and the drop picks randomly among the candidate spots in the **top 30 %** by distance to their nearest base (`GYB.Config.DropNeutralPercentile` = **30**). Drops land "between" bases, not on anyone's doorstep. With 2–3 bases, the `DropFairness` ratio (1.3) from `review.md` #5 also applies. Same relax-and-never-fail fallback.
- First drop at the start of ACTIVE, interval 30 s, 15 s in Showdown (unchanged).

**Deployables.**
- `GYB.Config.MaxDeployedPerPlayer` = **2** (replaces 4 per team). A 3rd removes your oldest.
- No-build zone: `DeployNoBuildRadius` = **400** around every other player's spawn points (lowered from 500, because with 8 bases a large zone would cover most of a small map).
- Your own entities can't damage your own boss or you (`FriendlyBossDamage` stays off; it now means "your own stuff").
- Damage from an entity counts as its owner's (for kill credit). When the owner is eliminated, their entities are removed.

**Impact.** HUD: up to 3 drop markers; deployer shows "1/2". Implementation: neutral-percentile pick; per-player entity list; remove entities on elimination.

## S8. What happens to each `review.md` item

| # | Topic | Status under solo bosses |
|---|---|---|
| 1 | Bases | **Revised** → S2 (N bases, shrinking distance, seat fewer players) |
| 2 | Boss damage caps | **Revised** → S4 (keep per-hit 100 and per-attacker scaling; max 75/s), S5 (HP 800 + 50/enemy) |
| 3 | Showdown | **Revised** → S6 (also starts when 2 bosses remain) |
| 4 | Respawn | **Revised** → S3 (5 s solo respawn, half boss damage while owner is dead; wave respawn dropped) |
| 5 | Drops | **Revised** → S7 (1 crate per 3 players, neutral-percentile placement) |
| 6 | Item pool | **Unchanged** |
| 7 | Deployables | **Revised** → S7 (2 per player, 400 no-build zone, removed on elimination) |
| 8 | Elimination, joining, teams | **Replaced** → S1 (seats and queue, joiners wait for the next round) and S6 (Revenants, Showdown at 2 bosses). Auto-balance is gone. |
| 9 | Boss behaviour gaps | **Unchanged**, plus: a boss whose owner disconnects is removed (S1) |
| 10 | Small holes | **Mostly unchanged.** PREP damage off matters even more now (neighbours could otherwise kill you before the round). "Empty teams" becomes the disconnect rule in S1. Simultaneous kill of the last two bosses is still a draw. |

`AGENTS.md` keys that go away or change meaning: `TeamCount` → `MaxBosses`; `FriendlyFire` (no teammates) goes away; `FriendlyBossDamage` → "your own entities can't hurt your boss"; team colours → a per-player colour **and shape** for up to 8 players.

## S9. Consequences for the HUD (for the HUD designer, via the lead)

- **Up to 7 enemy boss rows.** Needs a compact list: sorted by HP% (lowest first) or distance, with the 3 most relevant shown large and the rest small. Dead bosses become a crossed-out row.
- **8 player colours + 8 shapes**, distinct for colour-blind players.
- Owner name on every boss row and boss marker (there are no team names any more).
- Respawn countdown plus a "your boss takes half damage while you're dead" state.
- Revenant state: who your target is, a marker on their boss, "no crates for you".
- Kill feed for boss kills ("X destroyed Y's boss").
- Queue message for waiting players.
- Showdown banner, also when only 2 bosses remain.

## Open questions for the user

1. **Revenge mode (S6):** do you like eliminated players hunting the one who killed their boss, or should they just spectate?
2. **Half damage while the owner is dead (S3):** right balance, or should killing the guard be more (or less) rewarding?
3. **Max players (S1):** is 8 a good maximum, and is 2 enough to start a round?
4. **Ganging ceiling (S4):** stop at 2 attackers (75/s), or let bigger gangs go faster?
