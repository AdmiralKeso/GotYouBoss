# AGENTS.md: GotYouBoss

Rules for every AI agent (and human) working on this project. Read it fully before doing anything.
For a plain-language overview, see `PROJECT-SUMMARY.md`.

---

## 1. How we work

| Role | Who | Owns |
|---|---|---|
| **Game designer** | The repository owner | Final say on everything |
| **Project lead** | Claude, main session | Plan, architecture, asking the owner, reviewing code and designs, guiding tests. **Does not write game code** (since 2026-12-02) |
| **Rules designer** | Separate Claude session | Guards the rules **and builds the rules code** (round, spawns, restrictions, items, bosses, admin commands), only after the owner approved the step and its file list |
| **UX/UI designer** | Separate Claude session | HUD wireframes **and the HUD code** (`cl_*.lua` HUD files), only after approval |

**Code flow:** the lead asks the owner the step's questions and lists the files → owner says yes → the lead briefs the rules designer → it builds and reports back → the lead reviews the code → the owner tests. HUD code goes the same way through the UX/UI designer.

**Who approves what:** designers ask the lead first. The lead may approve small, technical and testing questions itself (bug fixes, test tools, internal details) and tells the owner afterwards. Anything about gameplay, rules, looks or scope goes to the owner.

**Rules**
1. **No code without approval.** Nobody creates or changes code, code folders or Lua unless the owner explicitly approved that specific work. Approving a design isn't approval to build it. Before building, the lead lists the files and waits for a yes.
2. **Ask about almost everything.** Before each build step, ask about the concrete choices in it (values, behaviour). Only trivial technical details may be decided without asking.
3. **Every sprint is split into small steps.** **Keep test instructions short** (owner, 2026-12-03): a few combined checks per step, not a long numbered list; the full test table stays in the step file. Each step has its own files and its own tests (e.g. step 1 skeleton → tests A1–A3). The lead briefs the designer who builds it, reviews the code, explains how to test it, and waits. The owner tests it before the next step starts. **Every step gets its own file**, `sprints/sprint-N/sprint-N-step-M-<name>.md`, with its choices, tests, results and bugs. `sprints/sprint-N/sprint-N.md` is the overview. **Every sprint has its own folder**, `sprints/sprint-N/`: step list, settings and the sprint output.
4. **Design approval:** designer proposes → lead reviews (accept / accept with changes / reject, with reasons) → owner accepts or declines → the lead relays it. Designers never ask the owner directly.
5. **Sprints:** each milestone is a sprint tracked in `sprints/sprint-N/sprint-N.md` (overview) plus one file per step. The owner reports test results and changes, and the lead records them in that step's file. The **Sprint output** section stays empty until the owner has tested. When the owner says "sprint N is accepted", the lead delivers the filled sprint output.
6. **This file changes only after the owner accepts.** Settled decisions aren't reopened in code.

---

## 2. The game

**Every player has their own boss to protect, and tries to kill everyone else's. The last boss standing wins.**

- A **Garry's Mod gamemode built on Sandbox**, so Workshop weapons and entities keep working.
- **Free-for-all: one player per boss.** No teams.
- The boss is an NPC that **never fights back**.
- **Every player gets 5 random item cards at the start of a match** and places or takes them from the build menu; more are bought in the shop. Installed Workshop items can be switched on in the item menu. Rare drops are planned, not built.
- **Buildings** (shop, meth stations, watchtower), **money** and **objectives** (sprint 7).
- Everyone spawns at a **random spot far from the others**. That spot is also their boss's base.

---

## 3. Rules

### 3.1 Decided (in `sh_config.lua`)

**Where this table and §3.2 differ from §3.2e, §3.2e (sprint 7) is current.**

| Rule | Value | Config key |
|---|---|---|
| Players per round | **2 or more** (designed for 2–8; no hard limit) | `MinPlayers`, `MaxPlayers` (spawn spots only) |
| Prep | **3 min**, everyone (and every boss) invincible | `PrepTime` |
| Fight | **One fight of 20 min** | `FightTime` |
| End pause | 10 s | `EndTime` |
| Respawn | **Automatic** at your own spot after 5 s, +2 s per death, max 20 s, resets every match. **Deaths during prep don't count** (always 5 s). "Respawning in N" at the bottom-centre. No spawn protection | `RespawnBase`, `RespawnStep`, `RespawnMax` |
| Spots per match | **Picked randomly once per match**, at its first prep | — |
| Spawn spot distance | **Relative to the map size, so big and small maps feel the same:** spots try to be at least **1/3 of the map's walkable size** apart (measured over the navmesh, not the skybox). Random among the 5 farthest candidates. Can't be met → best spacing + console warning | `SpawnDistanceShare`, `SpawnPickFromBest` |
| Loadout | Crowbar + pistol with **infinite spare pistol ammo** (you still reload the 18-round clip) | `Loadout`, `InfiniteAmmo` |
| Dying | **You keep your inventory:** you respawn with the weapons and ammo you had when you died. Nothing drops. The loadout is only given at the start of a match | — |
| Locked during prep and the fight | Spawn menu (Q), **context menu (C)**, physgun, toolgun, noclip and all Sandbox spawning, **admins included**. Pressing Q or C shows "Spawn menu locked during the match" for 2 s. **Picking up weapons is allowed.** While waiting for players everything is normal Sandbox | `LockSandboxTools`, `LockedText`, `LockedNoticeTime` |
| New match | **The map is cleaned** at the start of every match | — |
| Items | **5 random items spawned at your spot at the start of prep.** (Open: do they come back on respawn, now that you keep your inventory? Lead suggests once per match only.) Plus a **rare drop about every 5 minutes**, announced in the feed only. No next-drop countdown | — |
| Phase announcement | **No separate phase box** (removed 2026-12-02). The phase shows on the round timer. **No "round over" message**; the round ends with the scoreboard | — |
| Joining mid-round | **Spectate until the next round** | — |
| Only one player left mid-round | **The round ends right away and that player wins** → `ENDED` (scoreboard) → `WAITING` until a 2nd player joins. No player left at all → straight to `WAITING`. (Replaces the 30 s wait, 2026-12-02) | — |

**Round flow:** `WAITING` (under 2 players) → `PREP` → `ACTIVE` → `ENDED` → `PREP` (next match) …

**Admin commands** (admins or the server console only): `gyb_testmode 1/0` (short timers), `gyb_state` (state, time left, players, winner), `gyb_showspots` (spot markers), `gyb_reroll` (new spots for the players in the match), `gyb_start` (start a match from waiting or the end pause, 2+ players), `gyb_end` (end the match as a draw), `gyb_bossdamage <number|me> <amount>` (hurt a boss, fight only, skips the damage limit and owner rule), `gyb_killboss <number|me>` (destroy a boss, fight only), `gyb_giveitem <id|tier> [player]` (give an item, shows the reveal), `gyb_rollitems <n>` (check the rarity odds), `gyb_killguards <number|me>` (kill a boss's guards, fight only; in test mode they return after 15 s), `gyb_givemoney <amount> [player]`, `gyb_objective <1-3>` (complete one of yours), `gyb_destroybuildings <shop|meth|tower>` (destroy your own), `gyb_menu` (item menu, F4), `gyb_pool`, `gyb_pool_set`, `gyb_rebuild_items`. `gyb_start` / `gyb_end` announce themselves in chat. Players (not admin-only): `gyb_boss_key <key>` (key that moves your boss, default g), the bindable `gyb_boss_move`, `gyb_mode_key` (build / fight mode, default b) and `gyb_objectives_key` (default j).

**Spawn spots:** candidates come from the **largest connected part of the navmesh** (islands like rooftops are ignored; fallback: the map's `info_player_*` spawns). Unsafe spots (water, tight spaces) are dropped. Spots are picked at random but at least 1/3 of the map size apart; if that doesn't fit, each next spot is a random one of the farthest, with a console warning. Two players never share a spot. A player keeps their spot all match and respawns there.

### 3.2 Decided, sprint 3: build/fight cycle

| Topic | Decision |
|---|---|
| Spots in the loop | **Spots are picked randomly once per match** (at the first prep) and kept for every later prep of that match |
| Rhythm | **Prep → fight → prep → fight → …** until 20:00, then the scoreboard. **Every prep is the build phase, the first one included** (no separate build phase). **Every prep 1 min, the first one too**; fight 2 min. The last fight runs to the end |
| Invincible | **In every prep**: players, bosses and props can't be hurt |
| End of the match | **Scoreboard in the centre for the whole end pause**, winner on top. Per player: **boss health % (or when it died), kills, deaths, bosses destroyed, damage dealt to bosses** |
| Items | Now decided for every round (§3.1): 5 random items at your spot at the start of prep |
| Building | **Wood props only + toolgun.** Physgun on, but **only for your own props** |
| Getting props | **A small build menu** in prep with only the allowed props (spawn menu stays locked) |
| Prep items | **5 new random items per player in EVERY prep** (owner, 2026-12-03; was first prep only). Unused items carry over (no cap); no duplicates within one batch; the reveal plays every prep. **Completely random per player** (not one of each kind). Kinds: weapons, rockets, cannons, turrets, NPCs, placeable entities. **Placed from an "Items" sub-menu of the build menu**, not dropped on the ground (cars, cannons and rockets are hard to spawn as pickups). Sprint 3: a base-game list; Workshop items come later. Menu layout: **wireframe first** (UX/UI designer) |
| Item list (sprint 3) | Base game, accepted by the owner: Common: SMG ammo pack (replaced the pistol ammo pack), SMG, shotgun, health kit, battery, grenade · Rare: .357, crossbow, AR2, SLAM, health charger · Epic: RPG, floor turret, suit charger, ammo crate · Legendary: rebel guard, Combine turret, RPG + 6 rockets. **Never the same item twice in your 5, and no ×2 bundles** (owner). Turrets/NPCs from items are friendly to their owner and **also attack enemy bosses**; no damage in prep |
| Workshop-ready | The item system is **data-driven** (`GYB.Items.Add`): any weapon class (Workshop SWEPs too) can be taken, any entity/NPC class placed; broken entries are skipped with a warning. The Workshop pool plugs in later without code changes (owner requirement) |
| Tier colours | Shown as **coloured boxes**: **Common green, Rare blue, Epic purple, Legendary gold**, always with the tier word (colour-blind safe). Replaces the pips (owner) |
| Item rarity | **Common, Rare, Epic, Legendary**, chance per item **50 / 30 / 15 / 5 %** (`ItemRarityChances`). Every item in the list has a tier |
| Item reveal | At the start of the first prep, **your 5 items pop up one by one in a row**, with their rarity, **about 5 seconds in total** (owner, changed from 2 s), skippable with **left click** (shows all cards; a second left click makes them vanish). Design: `design/hud/build-menu.md` (cards flip in, worst tier first; Legendary gets a short extra beat and a chat line for everyone) |
| Build menu | **Hold Q in prep**: one centred panel with **WOOD** and **ITEMS** tabs. Items usable in any prep until used; weapons are taken straight away (already have it → its ammo); **hold Shift and use the mouse wheel to rotate** (15° per notch) while placing (owner; replaces hold R + mouse). Item strip under your boss card, **prep only** |
| After the reveal | Items stay visible in the Items sub-menu **and in a small HUD strip** until used |
| Using an item | **Single use:** once placed or taken it **vanishes** from the menu and the strip |
| Placing | **You choose where it spawns:** a **transparent ghost of the model** follows your aim. The ghost is invincible and has no collision (no-clip); confirm to place, cancel to keep the item. Wood props use the same ghost placement (lead's choice, for consistency) |
| Props | **~10 HL2 wood props, max 50 per player** (owner, was 20), each with **200 health** |
| Toolgun | **Removed** (2026-12-04). Own wood is removed with **R** while aiming at it |
| Where | **Only within ~500 units (~10 m) of your own boss.** The zone moves with the boss (`BuildRadius`) |
| Builds when the boss moves | **They stay where they are.** Moving your boss never removes them; you just can't add to them once the boss is out of range |
| Builds at round end | **Cleared:** every new round starts with an empty map |
| Props | **Placed wood is frozen by default** (owner, 2026-12-04). Grabbing it with the physgun unfreezes it; after letting go it stays unfrozen (normal Sandbox) unless frozen again with right-click; unfrozen props stay unfrozen in fights. Can still be destroyed in fights |

### 3.2b Decided, built with the bosses (sprint 2): moving your boss

| Topic | Decision |
|---|---|
| How | **Look at a spot and press a key: your boss walks there on its own** (NextBot pathing) |
| When | **Any time** (prep, build and fight) |
| Where | **Anywhere on the map** it can walk to |
| Limit | **None**, no cooldown |
| Whose boss | Only your own |

### 3.2c Decided for sprint 2 (bosses)

| Topic | Decision | Config key (planned) |
|---|---|---|
| Look | **A random HL2 citizen model** per boss, each match | — |
| Health | **1000** | `BossHealth` |
| Damage limit | **At most 200 damage per second** per boss, from all attackers together | `BossMaxDamagePerSecond` |
| Invincible | In prep, like players | — |
| Move key | **G**, rebindable (a console command players can bind) | `BossMoveKey` (default) |
| Walking speed | **Slower than players** (~60 % of walking speed) | `BossSpeed` |
| When idle | **Stays exactly where it was sent**; it only moves when ordered | — |
| Your boss dies | **You keep playing, but no more respawns**: when you die after that, you spectate | — |
| Winning | **Last boss left wins** right away. "Last player left" still applies if everyone else leaves | — |
| At 20:00 | **Highest boss health % wins**; under 1 % apart = draw | — |
| Respawn location | **Near your boss** (within ~300 units of where it stands now), not at your spawn spot | `RespawnNearBoss` |
| Name tag | **Only above your own boss** | — |
| Own boss | **You can't damage your own boss** | — |
| Collision | **Bosses are solid for everyone** | — |
| Owner leaves | **They lose:** their boss is removed at once and counts as destroyed. Reconnecting in the same match = spectate | — |
| Announcements (until feed/scoreboard) | A chat line for everyone when a boss is destroyed or someone wins | — |
| HUD in M2 | **Your own boss card (top-left) + every enemy boss with player name, health bar and % (top-right)** | — |

### 3.2d Decided, sprint 4: boss guards

| Topic | Decision |
|---|---|
| Who | **Every boss gets guards** at the start of each match |
| How many | **Max 2** per boss at the same time |
| Type | **HL2 rebels** (match the citizen bosses) |
| Behaviour | Attack everyone except the boss's owner and their own boss |
| Respawn | **A dead guard comes back after 2 minutes** (`GuardRespawnTime = 120`) |
| Where | **Always stay close to the boss** and follow it when it moves, but **keep moving around it** (patrol within ~300 units, `GuardRoamRadius`, tunable) instead of standing still |
| Health | **100**, like a player |
| Weapon | **Random per guard**: SMG, shotgun or AR2 |
| Targets | **Only players and NPCs**, not enemy bosses (they defend, they don't hunt) |
| Credit | **Guard kills count for the owner** on the scoreboard |
| HUD | Your boss card shows **"Guards 2/2"**, with " · next in m:ss" while one is returning |

### 3.2e Decided and built, sprint 7: match flow, buildings, money (current)

| Topic | Decision | Config key |
|---|---|---|
| Match | **3 min prep → one 20 min fight → scoreboard** (about 23 min). No prep/fight loop. Last boss standing ends it early | `PrepTime`, `FightTime` |
| Payday | Every **5 min** of the fight: **$100** salary and the dealers move | `FightCycle`, `MoneySalary` |
| Build / fight mode | In the fight, **B** or the upper-left button switches. Build mode: building tools, **no weapons, still vulnerable**. Everyone starts and respawns in fight mode. Prep is always building. A prop moved by physgun hurts nothing | — |
| Item cards | **5 at match start only**; the cards vanish about 7 s after the reveal; more from the shop | `ItemCount` |
| Build menu | Q, tabs **Buildings**, **Materials**, **Items** | — |
| Buildings | Free per match: **1 shop, 2 meth stations, 1 watchtower**; **500 health**, damaged only in the fight; a destroyed meth station explodes. **R** removes a whole building: free ones return to stock (damage kept), bought ones refund half | `BuildingGive`, `BuildingHealth` |
| Money | Start **$500**; kill **$50**; boss damage **$1 per 10** | `MoneyStart`, `MoneyPerKill`, `MoneyPerBossDamage` |
| Meth | A station makes a package every **40 s** (3 waiting at most). **E** picks it up (carry 5). **E** on one of **2 dealers** turns it into **cash** ($250 each); **E** on your own boss turns cash into money. Selling and handing in only in the fight. Meth and cash drop on death and can be taken | `MethInterval`, `MethPackagesMax`, `MethCarryMax`, `MethPrice`, `DealerCount` |
| Objectives | **3 random per player** per match, **$200** each. Pool: 100 boss damage, 5 kills, sell 5 meth, destroy a boss, build 20 wood, survive 5 min, destroy a building. **J** opens a scrollable window | `Objectives`, `ObjectiveReward` |
| Shop | A **table with goods and a shopkeeper**. **E** on your own shop (prep or fight). Card bundle **$150 = 5 cards**; single chosen items **$50 / $100 / $200 / $400** by rarity; ammo refill **$25**; watchtower **$150**; meth station **$100**; a new shop **$200** from the Buildings tab when you have none | `Shop*` |
| Wood repair | Removing and re-placing damaged wood in the fight is allowed (full health) | — |
| Not built | **Better materials** (postponed) | — |

### 3.2f Decided and built, sprint 8: talking to your guards

| Topic | Decision |
|---|---|
| Talking | **E** on your own guard: it stops, faces you, says **"How you doing?"** with a rebel voice, and a menu opens |
| Orders (per guard) | **Follow me** (back to the boss if you die), **guard an area** (aim, left click; about 300 units), **stay close to the boss** (default), **nevermind** |
| After death | A returned guard stays close to the boss |
| Rebel guard card | An **extra real guard**: placed, walks to the boss, same orders and targets as boss guards (no longer attacks enemy bosses), random weapon, **gone for good** when it dies |

### 3.3 Proposed, not decided yet

| Question | Lead's recommendation |
|---|---|
| Showdown | Last 2 min: all bosses visible, more rare drops |
| Building limits | Which toolgun tools, which wood props, how many props per player |

---

## 4. Design of later systems

These designs set the direction. Exact numbers go through the rules designer and the owner.

### 4.1 The boss
- A **NextBot** (`base_nextbot`), class `npc_gyb_boss`. It **never attacks**.
- Behaviour: **walks to the spot its owner orders** (look + G, any time, anywhere, no cooldown) at ~60 % of player speed → when not moving, **stays exactly where it was sent** (no cover behaviour). Looks like a random HL2 citizen.
- The move order: the client sends the aimed position; the server validates it (own boss only, reachable on the navmesh, rate-limited against spam even without a gameplay cooldown) and starts the path. Without a navmesh the boss walks in a straight line.
- Damage is handled in `ENT:OnTakeDamage`. Health is networked, throttled to at most 10 updates per second.
- On death, call `GYB.Round.OnBossKilled(owner, attacker)`. The entity never ends the round itself.
- Ideas to review: a per-hit and per-second damage cap (rising with the number of attackers), health scaling with player count, restoring a boss that gets stuck or deleted, no healing.

### 4.2 Workshop item pool
- Built at runtime from installed content after all addons load (`InitPostEntity`). Rebuild with `gyb_rebuild_items`.
- **Sources:** `list.Get("Weapon")`, `list.Get("SpawnableEntities")`, ammo for carried weapons, and our own curated items (`sh_items.lua`).
- **Include only** spawnable, non-admin-only classes that actually resolve and aren't on `Blacklist` / `BlacklistCategories`. **A broken addon must never break the game.**
- Each entry has a `class`, `kind`, `category` (`offense` / `defense` / `ammo` / `utility`), `weight` and `name`. Server owners can change any of them through `ItemOverrides`.
- **Two-step roll:** pick a category first, then an item within it. That way big weapon packs don't drown out the rest.
- **Giving items:**
  - weapons via `Give` plus ammo
  - entities via a deployer weapon (`weapon_gyb_deployer`), so the player chooses where it goes. Placed entities belong to that player and are removed at round end.
- **Item pool menu (owner, planned for the Workshop item sprint):** an in-game menu where the server owner/admins choose **which items (the cards) and which building props can be used**: every base-game and installed Workshop item and prop listed, switch each on/off (items: also set the tier; props: pick from installed models, e.g. Workshop wood props). Saved on the server, so it survives restarts. Replaces editing `Blacklist` / `ItemOverrides` by hand.
- Ideas to review: power tiers that unlock later in the round, and ammo for weapons you actually carry.

### 4.3 Prep items and rare drops
- **Prep items:** at the start of `PREP`, 5 random items from the pool spawn on the ground at each player's spot. Whether they come back on respawn is open (see §3.1). Picked up with `+use`.
- **Rare drops:** about every 5 minutes, no HUD countdown. Same crate below.
- `gyb_crate`, picked up with `+use`. It shows the item name and a category colour plus icon when you look at it.
- Placed on a random navmesh spot, roughly fair to every base. It never fails to drop: if the ideal rules can't be met, it relaxes them step by step.

---

## 5. HUD design

Owned by the UX/UI designer: wireframes, written input **and the HUD code** (`cl_*` HUD files). Each structure needs lead review, then owner acceptance. Only then is it styled or built.

**Must-haves (decided)**
- **Every enemy boss's health is always shown:** one row per enemy, **player name + health bar + %**, from `PREP` to `ENDED`. Dead bosses stay in the list as a greyed row at 0%.
- **No phase text box** (removed by the owner on 2026-12-02). The round timer names the current phase ("prep · next fight in 0:55", "fight 1 · 1:55").
- **End-of-round scoreboard:** shown for the whole end pause. Contents are still open (proposal: boss health %, kills, deaths).

**Proposed layout (awaiting decision)**
- **Top-left:** your own boss (largest element, with an under-attack state).
- **Top-centre:** round timer (no next-drop countdown).
- **Top-right:** all enemy bosses.
- **Left, under your boss card:** the event feed (replaces GMod's default killfeed; moved here in HUD v4).
- **Centre stays clear,** apart from a pickup prompt under the crosshair.
- **Screen edge:** an arrow to your boss when it's under attack off-screen.
- **Bottom-centre:** a personal status line. **Built:** "Respawning in N" and the "Spawn menu locked during the match" notice (one line at a time, respawn wins).
- **Bottom corners:** left free for GMod's own health and ammo display.

**Style rules**
- **Information priority:** own boss → enemy bosses → own health and ammo → the rest.
- **Look:** flat, dark, semi-transparent panels (`Color(15,15,20,220)`), 6 px corners, minimal.
- **Colour-blind safe:** never colour alone; pair it with an icon or text.
- **Only what GMod's `draw` / `surface` functions can do:** rectangles, rounded boxes, text, PNG icons, alpha pulses. No blur, shadows or gradients.
- **Scaling:** design at 1920×1080, scale from `ScrW()` / `ScrH()`, legible at 1366×768.
- **UI code only reads state.** It never contains game logic.

---

## 6. Architecture

```
GotYouBoss/
├── AGENTS.md                 this file
├── PROJECT-SUMMARY.md        plain-language overview
├── sprints/sprint-N/        one folder per sprint
│   ├── sprint-N.md           sprint overview + sprint output
│   └── sprint-N-step-M-*.md  one file per build step: choices, tests, results, bugs
└── gamemodes/gotyouboss/     linked into GMod's gamemodes folder (junction)
    ├── gotyouboss.txt        manifest (base: sandbox)
    ├── entities/entities/
    │   └── npc_gyb_boss.lua  ✅ the boss NextBot: random citizen, never attacks, walks where ordered
    └── gamemode/
        ├── shared.lua        ✅ GM info, DeriveGamemode, GYB.Log, includes sh_config
        ├── init.lua          ✅ server entry
        ├── cl_init.lua       ✅ client entry
        ├── sh_config.lua     ✅ every setting
        ├── sv_round.lua      ✅ round flow, PREP invincibility, spectating joiners, last player wins, map cleanup
        ├── sv_spawns.lua     ✅ spawn spots relative to map size, growing respawn, respawn near your boss
        ├── sv_bosses.lua     ✅ bosses: spawning, damage + limit, death, owner leaving, move orders, HUD data (numbers, roster, health)
        ├── sh_bossorder.lua  ✅ move order key (gyb_boss_key) + gyb_boss_move command
        ├── cl_bosstag.lua    ✅ "Your boss" tag above your own boss (UX/UI designer)
        ├── sv_restrictions.lua  ✅ loadout, infinite pistol ammo, keep inventory, Sandbox locks
        ├── cl_restrictions.lua  ✅ blocks the Q and C menus during a match
        ├── cl_status.lua     ✅ status line: "Respawning in N", locked notice, boss order feedback (UX/UI designer)
        ├── sv_build.lua      ✅ build menu server side: wood props, placement checks, limit, physics props
        ├── cl_buildmenu.lua  ✅ build menu (hold Q in prep), WOOD / ITEMS tabs (UX/UI designer)
        ├── cl_buildghost.lua ✅ ghost placement, R + mouse rotate, follows slopes (UX/UI designer)
        ├── sh_items.lua      ✅ item list (data-driven, Workshop-ready)
        ├── sv_items.lua      ✅ first-prep items: rolls, take/place, friendly turrets and rebels
        ├── cl_items.lua      ✅ item reveal + strip (UX/UI designer)
        ├── sv_guards.lua     ✅ 2 rebel guards per boss: roam, follow, fight, come back after 2 min
        ├── sv_tools.lua      ✅ physgun while building (own things only), R removes own wood; no toolgun
        ├── sh_mode.lua       ✅ "can I build now?" and the build-mode weapon block
        ├── sv_mode.lua       ✅ build / fight mode switching, harmless moved props
        ├── cl_mode.lua       ✅ mode button and B key (UX/UI designer)
        ├── sh_buildings.lua  ✅ the buildings and their parts
        ├── sv_buildings.lua  ✅ placing, shared health, removing, refunds, shopkeeper
        ├── sv_money.lua      ✅ money: start, salary, kills, boss damage
        ├── cl_money.lua      ✅ money on the HUD (UX/UI designer)
        ├── sv_meth.lua       ✅ meth, packages, cash, dealers (entities gyb_package, gyb_dealer)
        ├── cl_meth.lua       ✅ meth and cash HUD, dealer markers (UX/UI designer)
        ├── sv_objectives.lua ✅ objectives and rewards
        ├── cl_objectives.lua ✅ objectives tab and J window (UX/UI designer)
        ├── sv_guardorders.lua ✅ talking to your guards and their orders
        ├── cl_guards.lua     ✅ talk menu, area picker, speech text (UX/UI designer)
        ├── sv_shop.lua       ✅ shop purchases
        ├── cl_shop.lua       ✅ shop window (UX/UI designer)
        ├── cl_topdown.lua    ✅ top-down building view (V) inside your grid box (UX/UI designer)
        ├── sv_itempool.lua   ✅ Workshop/extra item pool, saved choices, item menu server
        ├── cl_itemmenu.lua   ✅ item menu F4 / gyb_menu: items, rarity, building props (UX/UI designer)
        ├── sv_proplist.lua   ✅ building-prop list (add by looking, up to 30)
        ├── sv_stats.lua      ✅ match stats (kills, deaths, boss damage, bosses destroyed) → scoreboard
        ├── cl_scoreboard.lua ✅ end-of-match scoreboard (UX/UI designer)
        ├── cl_bosshud.lua    ✅ your boss card + enemy boss list, destroyed (skull) and left (exit) rows (UX/UI designer)
        ├── cl_phasebox.lua   ✅ TEMPORARY: phase box ("Prep phase · 0:08"), always shown until release, removed in M6 (UX/UI designer)
        ├── cl_spots.lua      ✅ gyb_showspots markers (test tool, UX/UI designer)
        └── sv_commands.lua   ✅ admin commands: gyb_testmode, gyb_state, gyb_showspots, gyb_reroll, gyb_start, gyb_end, gyb_bossdamage, gyb_killboss
```
Later files (`sv_itempool.lua`, `sv_drops.lua`, more `entities/…`) are added only when their sprint is approved.

**No link anymore (sprint 9, 2026-12-04).** The test link into GMod was removed. The release copy is `release/gotyouboss` (with its README), made to be dragged into any GMod `gamemodes` folder. It is a **copy**: after changing code in `gamemodes/gotyouboss`, the release folder must be made again. Never add paths or anything else that only works on this PC.

**Module rules**
- One global table, `GYB`, with submodules such as `GYB.Config`, `GYB.Round`, `GYB.Spawns`.
- File prefixes: `sv_` server, `cl_` client, `sh_` shared. `init.lua` must call `AddCSLuaFile` for every `cl_` and `sh_` file.
- Modules talk through `GYB.*` functions and our own hooks (`GYB_RoundStateChanged`, `GYB_BossKilled`, …), never through each other's locals.

---

## 7. Code conventions

- **The server is authoritative.** Validate every client net message (sender, rate, range, state).
- Net messages and hook IDs are prefixed `GYB_`. Net strings are declared in one place (`sh_net.lua`, once it's needed).
- `local` everywhere unless it's deliberately on `GYB`.
- `IsValid()` before using any entity, especially inside timers.
- Wrap calls into Workshop code in `pcall` and log failures with `GYB.Log`.
- No hardcoded numbers in logic: they go in `sh_config.lua`.
- Recurring timers use named `timer.Create("GYB_…")`, so a round reset can stop them.
- Tabs for indentation. Plain Lua operators (`~=`, `and`), never GLua's (`!=`, `&&`).
- Short comments that explain *why*.

---

## 8. Testing and definition of done

A step is done when:
1. The owner has tested it (usually solo with bots on `gm_construct` / `gm_flatgrass`) and the results are in that step's file, `sprints/sprint-N/sprint-N-step-M-*.md`.
2. There are no Lua errors in the server or client console.
3. A round reset leaves no leftover entities, timers or hooks.
4. Its settings are in `sh_config.lua`.
5. This file and `PROJECT-SUMMARY.md` are updated if behaviour changed.

---

## 9. Roadmap

| Sprint | Milestone | Contents | Status |
|---|---|---|---|
| 1 | M1 Basic flow | Round flow, spawn spots far apart, growing respawn, loadout, lock, test commands | ✅ **Accepted** 2026-12-02 |
| 2 | M2 Bosses | Bosses, damage, winning, move order, basic HUD (own boss + enemy list) | ✅ **Accepted** 2026-12-03 |
| 5 | Workshop items + menu | Pool from installed weapons, entities, vehicles (off until switched on); F4 menu (everyone looks, admins change), rarity per item, building props by looking at them, vehicles owner-only; see sprints/sprint-5 | 🔨 Planning |
| 7 | Buildings | §3.2e: buildings, money, meth and dealers, objectives, new match flow with build mode, shop; better materials postponed; see sprints/sprint-7 | ✅ **Accepted** 2026-12-04 |
| 8 | Guard talk | §3.2f; see sprints/sprint-8 | ✅ **Accepted** 2026-12-04 |
| 6 | Spawn grid box + top-down building (sprint 6) | A **1600 × 1600** square grid box at your spawn spot (where you and your boss start). Build inside it any time in prep, even if your boss left. Inside the box you **choose between top-down building and normal (first-person) building**. In normal building: **snapping on/off** and **grid lines on/off** (32-unit squares). **Outside the box, near your boss: building works exactly as now** (first person, ~500 units). Nothing existing is removed | ✅ **Accepted** 2026-12-04 |
| – | M3 Items (rest) | Rare drops about every 5 min (the 5 first-prep items were built in sprint 3) | ⏳ Sprint to be chosen |
| 3 | Build/fight cycle | §3.2: prep/fight loop, building, items, scoreboard | ✅ **Accepted** 2026-12-03 |
| 4 | Boss guards | §3.2d: 2 HL2 rebels per boss, guard line on your boss card | ✅ **Accepted** 2026-12-03 |
| 9 | Polish and release | No timer box, version 1.0, drag-in folder with a guide; see sprints/sprint-9 | ✅ **Accepted** 2026-12-04 |

**Out of scope for now:** persistent stats or unlocks, custom maps, custom models and sounds, bosses that fight back.

---

## 10. Decision log

| Date | Decision | Why |
|---|---|---|
| 2026-12-02 | Gamemode built on Sandbox | Needs round control, and Workshop content keeps working |
| 2026-12-02 | Boss is a NextBot that never attacks | It's an objective, not a fighter |
| 2026-12-02 | Item pool built from installed content | Owner wants Workshop integration, not a fixed list |
| 2026-12-02 | Two-step item roll (category, then item) | Big weapon packs don't drown out other items |
| 2026-12-02 | Entities given through a deployer weapon | The player chooses where they go |
| 2026-12-02 | **Free-for-all: one player per boss** | Owner's choice; replaces teams |
| 2026-12-02 | All enemy boss health on the HUD, with player names | Owner's choice |
| 2026-12-02 | 2–8 players, 30 s invincible prep, 20 min round | Owner's choice |
| 2026-12-02 | Respawn 5 s +2 s per death, max 20 s, reset per round | Dying costs more the more often it happens |
| 2026-12-02 | ~~Crowbar + pistol, 150 spare ammo~~ → infinite spare ammo (see below) | Owner's choice |
| 2026-12-02 | Sandbox tools locked during rounds, admins too | Fair play; admins use test commands |
| 2026-12-02 | Build/fight cycle with wood + toolgun (later sprint) | Owner's choice; sprint 1 stays as planned |
| 2026-12-02 | Sprints with a test tracker; the owner accepts each sprint | Owner's workflow |
| 2026-12-02 | ~~Upper-centre "Prep phase" / "Fight phase" text box~~ → removed (see below); no "round over" | Owner's choice |
| 2026-12-02 | Mid-round joiners spectate until the next round | Owner's choice |
| 2026-12-02 | ~~Under 2 players mid-round: 30 s grace, then back to WAITING~~ → replaced: last player left wins, round ends right away | Owner's choice |
| 2026-12-02 | Move your own boss: look + key, it walks there; any time, anywhere, no cooldown | Owner's choice |
| 2026-12-02 | Build only within ~500 units of your own boss; builds stay when the boss moves, cleared each new round | Owner's choice; replaces "near your own spot" |
| 2026-12-02 | Every prep is the build phase, the first prep included: prep → fight → prep → fight → … → scoreboard | Owner's choice |
| 2026-12-02 | Spot distance relative to the map size (1/3 of the walkable size) instead of a fixed 1500 units | Owner: big and small maps shouldn't feel different |
| 2026-12-02 | Pistol has infinite spare ammo (still reloads); replaces 150 spare ammo | Owner's choice |
| 2026-12-02 | Players keep their inventory when they die | Owner's choice |
| 2026-12-02 | Spawn spots: one random set per match, kept through all its preps | Owner's choice |
| 2026-12-02 | Phase text box removed; the timer shows the phase. Round ends with a scoreboard | Owner's choice |
| 2026-12-02 | `gyb_testmode` admin command for short test timers | Owner's choice: test without waiting 20 min |
| 2026-12-02 | 5 random items spawned at your spot at prep start + a rare drop about every 5 min; no 30 s drops, no next-drop countdown | Owner's choice |
| 2026-12-02 | Context menu locked too; weapon pickups allowed; "locked" notice; clean map every match | Owner's choice (step 4) |
| 2026-12-02 | `gyb_start` (waiting / end pause, 2+ players) and `gyb_end` (draw), announced in chat | Owner's choice (step 5) |
| 2026-12-02 | Sprint 2 = bosses (M2). Boss: random citizen, 1000 HP, max 200 dmg/s, G to move, slower than players, stays put; boss dead → no more respawns; last boss left wins; 20:00 → highest boss HP %; respawn near your boss; HUD: own boss + enemy list | Owner's choices |
| 2026-12-02 | Owner who leaves loses: boss removed and counted as destroyed; reconnect = spectate. Boss deaths and wins announced in chat for now | Owner's choice |
| 2026-12-03 | HUD: your boss card + enemy list as designed (fixed order, no LOWEST tag, number badges, hit outline, UNDER ATTACK / CRITICAL, destroyed rows stay) | Owner's choice |
| 2026-12-03 | Sprint 5 = Workshop items + menu: weapons/entities/vehicles, off until picked, rarity chosen in the menu, everyone looks / admins change, F4, props added by looking at them, vehicles owner-only | Owner's choices |
| 2026-12-03 | In the grid box: choose top-down or normal building; normal building has snapping on/off and grid lines on/off | Owner's choice |
| 2026-12-04 | **Sprint 9 (polish and release, version 1.0) accepted** (5/5 tests) | Owner's acceptance |
| 2026-12-04 | Dealer markers show only when a dealer is within 1000 (the distance on the label) | Owner's choice |
| 2026-12-04 | The "Meth 0/5" box is replaced by a simple "Carrying 1/5" line at the bottom centre, shown only while carrying (cash on the same line) | Owner's choice |
| 2026-12-04 | Boss list and scoreboard widened for more than 15 players; compact enemy list with more than 7 enemies (lead's bug fix) | Needed for "more than 8 players" |
| 2026-12-04 | Release (sprint 9): no timer at all (TEST box removed), drag-in folder with a short guide, more than 8 players allowed, test commands stay admin only | Owner's choices |
| 2026-12-04 | **Sprint 7 (buildings) and sprint 8 (guard talk) accepted** (34/34 and 7/7 tests) | Owner's acceptance |
| 2026-12-04 | No separate guard purchase: the Rebel guard card becomes a real extra boss guard (goes to the boss, guard line, talks, takes orders, gone when it dies) | Owner's choice |
| 2026-12-04 | Sprint 8: talk to your guards with E ("How you doing?"); orders per guard: follow me, guard a chosen area, stay close to the boss, nevermind; returned guards go back to the boss | Owner's choices |
| 2026-12-04 | Better materials (sprint 7 step 6) postponed; sprint 7 goes to documentation and acceptance | Owner's choice |
| 2026-12-04 | The shop building is only a table with some items on it and a shopkeeper standing behind it | Owner's choice |
| 2026-12-04 | Shop sells a card bundle ($150, 5 cards) and single items at rarity prices ($50 / $100 / $200 / $400) | Owner's choice |
| 2026-12-04 | Removing and re-placing damaged wood in the fight stays a free repair | Owner's choice |
| 2026-12-04 | The item card column vanishes about 7 s after the reveal; the key box under it is removed | Owner's choice |
| 2026-12-04 | New match flow: 3 min prep, one 20 min fight; item cards only at match start; every 5 min of the fight $100 and dealers move (replaces the prep/fight loop) | Owner's choice |
| 2026-12-04 | Building in the fight in build mode (vulnerable, no weapons); button upper left, B switches | Owner's choice |
| 2026-12-04 | Shop: E on your own shop; buy the exact item card; a new shop is bought in the Buildings tab | Owner's choice |
| 2026-12-04 | J opens a scrollable objectives window with your 3 objectives and details | Owner's choice |
| 2026-12-04 | Objectives HUD: a tab to the right of the boss health, opened with J | Owner's choice |
| 2026-12-04 | Meth flow: E on package → E on dealer gives carried cash → E on own boss turns it into money; cash and meth drop on death; only in fights | Owner's choice |
| 2026-12-04 | Meth: 2 dealers, selling only in fights, carry up to 5, E to pick up and sell | Owner's choices |
| 2026-12-04 | No left-click skip for the card reveal anymore; it plays by itself | Owner's choice |
| 2026-12-04 | Item card reveal moves to the left item column: new cards drop down there one by one; nothing in the middle of the screen | Owner's choice |
| 2026-12-04 | Build menu tabs are named exactly "Buildings", "Materials", "Items", with no counts on the tabs | Owner's choice |
| 2026-12-04 | A removed and re-placed building keeps its damage (no free repair) | Owner's choice |
| 2026-12-04 | Meth package every 40 s (was 60); BUILDINGS tab = scrollable list with 3 info points per building | Owner's choices |
| 2026-12-04 | R removes a whole building (prep only): free ones return to the list, bought ones refund half | Owner's choice |
| 2026-12-04 | Objectives in sprint 7 (after money and meth): 3 random per player, money rewards ($200 lead), pool: 100 boss damage, 5 kills, 5 meth sold, destroy a boss, 20 wood, survive a fight, destroy an enemy building | Owner's choices |
| 2026-12-04 | Shop prices should be cheap (lead's starting numbers in sprint-7.md) | Owner's choice |
| 2026-12-04 | Sprint 7 = buildings: tab first; 1 shop, 2 meth stations, 1 watchtower at start; extra defence bought; 500 HP in fights; money start $500, salary $100, kill $50, meth package $250/60 s; carry to a random dealer NPC, stealable | Owner's choices |
| 2026-12-04 | Grid snapping and grid lines are on by default (Alt / H switch them off) | Owner's choice |
| 2026-12-04 | **Sprint 6 (grid box + top-down) accepted** | Owner's acceptance |
| 2026-12-04 | Placed turrets (and other tippable items) stay upright and frozen, but still shoot | Owner's report |
| 2026-12-04 | Your own things (guards, turrets, item NPCs, placed items, wood) never damage you or your boss | Owner's choice |
| 2026-12-04 | Grid goes back to matching the held prop (one prop fills one cell); replaces the fixed 40-unit squares | Owner's choice |
| 2026-12-04 | Wood frozen by default; physgun unfreezes (grab), right-click freezes; unfrozen stays so in fights; R remains remove | Owner's choice |
| 2026-12-04 | **Toolgun removed** (and its WELD / NO-COLLIDE / REMOVER buttons). Remove your own wood by aiming at it and pressing **R** in prep (frees a slot). Physgun stays | Owner's choice |
| 2026-12-04 | Grid cells are fixed squares (the small crate's size) for all props; all placed wood stays frozen; crates stay in the menu | Owner's choices (replaces prop-sized grid and physics wood) |
| 2026-12-04 | Grid snapping: the grid squares take the held prop's size (replaces fixed 32 units); key hints bottom-centre in prep | Owner's choices |
| 2026-12-03 | Sprint 6 = grid box + top-down: V switches view, top-down WASD + wheel zoom, Q/E rotate; normal building Alt = snap, H = grid lines. Sprint 5 on hold (vehicles, docs) | Owner's choices |
| 2026-12-03 | Spawn grid box 1600×1600: base to build in; top-down + snapping only inside it; near-boss building outside stays as now; next sprint after 5 | Owner's choices |
| 2026-12-03 | Grid snapping (32 units, switchable by key, lines around the spawn spot) comes with top-down building | Owner's choices |
| 2026-12-03 | Future update: optional top-down building view in prep, toggled by a key | Owner's request |
| 2026-12-03 | **Sprint 4 (boss guards) accepted** (9/9 tests, 0 bugs) | Owner's acceptance |
| 2026-12-03 | Sprint 4 = boss guards: 100 HP, random SMG/shotgun/AR2, attack players and NPCs only, kills count for the owner | Owner's choices |
| 2026-12-03 | Every prep gives 5 new random items (not only the first); unused ones carry over | Owner's choice (after sprint 3) |
| 2026-12-03 | **Sprint 3 (build/fight cycle) accepted** (53 passed, 1 covered, 0 bugs) | Owner's acceptance |
| 2026-12-03 | No duplicate items in a player's 5, and no ×2 bundles (one of everything) | Owner's choice |
| 2026-12-03 | Tiers as coloured boxes: Common green, Rare blue, Epic purple, Legendary gold (with the tier word) | Owner's choice |
| 2026-12-03 | Later: an in-game menu to choose which items (cards) and which building props (base + Workshop) can be used | Owner's request |
| 2026-12-03 | Wood prop limit 50 per player (was 20) | Owner's choice |
| 2026-12-03 | Wood props are physics props, never frozen; anyone can knock them around | Owner's choice |
| 2026-12-03 | Build menu wireframe v2.1 accepted by the lead; owner: reveal 5 s (first 2 s, then back to 5 s); lead's defaults for the small open points (hold Q, rotate = Shift + mouse wheel (owner, replaced hold R + mouse), strip prep only, Legendary chat line, duplicates ok) | Owner's change + lead |
| 2026-12-03 | Items are single use and vanish when used; placement with a transparent, no-collision ghost of the model that you aim and confirm | Owner's choice |
| 2026-12-03 | Item rarities Common/Rare/Epic/Legendary at 50/30/15/5 %; one-by-one reveal at the first prep; small HUD strip of your items | Owner's choice |
| 2026-12-03 | 5 items in the first prep, completely random per player, placed from an Items sub-menu of the build menu (wireframe first); base-game list now, Workshop later | Owner's choice; replaces "spawned at your spot" and settles "once per match" |
| 2026-12-03 | Sprint 3 = prep/fight loop: every prep 1 min (first too), invincible in every prep, scoreboard (boss health/death time, kills, deaths, bosses destroyed, boss damage) in the end pause, build menu, ~10 wood props max 20 at 200 health, toolgun weld/no-collide/remover | Owner's choices |
| 2026-12-03 | **Sprint 2 (bosses) accepted** (39 passed, 1 covered, 0 bugs) | Owner's acceptance |
| 2026-12-03 | Phase box shown always (not only in test mode) until release; removed in M6 | Owner's choice |
| 2026-12-03 | Boss guards: every boss gets max 2 HL2 rebel guards each match (later sprint) | Owner's choice |
| 2026-12-03 | A dead guard comes back after 2 minutes | Owner's choice |
| 2026-12-03 | Guards stay close to the boss (follow it) but keep moving around it | Owner's choice |
| 2026-12-02 | **Sprint 1 accepted** (38/40 tests passed, 2 covered, 0 bugs) | Owner's acceptance |
| 2026-12-02 | Work split: rules designer builds rules code, UX/UI designer builds HUD code, lead plans/reviews/guides tests and approves only small technical questions | Owner's choice |
