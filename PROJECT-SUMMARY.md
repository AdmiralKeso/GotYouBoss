# GotYouBoss: project summary

*Everything we've discussed so far, in one place. Last updated: 4 December 2026.*

---

## 1. The idea in one sentence

**Every player has their own boss to protect, and tries to kill everyone else's boss. The last boss standing wins.**

It's a **Garry's Mod gamemode** built on top of Sandbox, so weapons and entities from the Workshop keep working.

---

## 2. How a match works now

| Topic | Now |
|---|---|
| Players | Free-for-all, 2–8, one boss each. Last boss standing wins; at the end of the fight the highest boss health % wins |
| Timing | **3 min prep** (invincible, build your base), then **one 20 min fight**, then the scoreboard |
| Your boss | Never fights; 1000 health; send it somewhere with **G**; 2 rebel guards protect it; **E** on a guard to talk and give orders |
| Items | **5 random cards at the start**; more from the shop. Rarity: Common, Rare, Epic, Legendary |
| Building | **Q** menu: Buildings, Materials (wood, 50 pieces), Items. Near your boss or in your spawn square (top-down with **V**) |
| Build mode | In the fight press **B**: you can build but not shoot, and you can still be killed |
| Buildings | Shop, 2 meth stations and a watchtower free; 500 health each |
| Money | $500 to start, $100 every 5 min, kills, boss damage, meth, objectives |
| Meth | Take packages (**E**) → sell to a dealer for cash → hand the cash to your boss. Dropped when you die |
| Objectives | 3 random ones, $200 each; **J** shows them |
| Shop | **E** on your shop: card bundle, single cards, ammo, extra buildings |
| Item menu | **F4**: choose which items (also Workshop) and building props are used |

All numbers are in `gamemodes/gotyouboss/gamemode/sh_config.lua`. Full decisions: `AGENTS.md`.

---

## 3. Sprints

| Sprint | Contents | Status |
|---|---|---|
| 1 | Basic flow | ✅ Accepted |
| 2 | Bosses | ✅ Accepted |
| 3 | Building, items, scoreboard | ✅ Accepted |
| 4 | Boss guards | ✅ Accepted |
| 5 | Workshop items + menu | ⏸️ Vehicles and documentation left |
| 6 | Spawn square + top-down building | ✅ Accepted |
| 7 | Buildings, money, meth, objectives, build mode, shop | ✅ Accepted |
| 8 | Talking to your guards | ✅ Accepted |
| 9 | Polish and release (version 1.0) | ✅ Accepted |

**Later:** better building materials, rare drops, sprint 5 vehicles, playtests with friends.

---

## 4. How we work together

| Who | Does |
|---|---|
| **You** (game designer) | Final say; tests every step; accepts each sprint |
| **Project lead** (Claude) | Plans, asks you, briefs the designers, reviews their code, gives you short tests |
| **Rules designer** | Builds the rules code |
| **UX/UI designer** | Designs and builds the HUD and menus |

No code without your yes. Steps are small and each has its own file in `sprints/`.

---

## 5. Testing

The test link into Garry's Mod has been removed. The finished version is `release/gotyouboss`: drag it into Garry's Mod's `gamemodes` folder (see its README). Usual setup on `gm_construct`: `bot`, `gyb_end`, `gyb_start`. `gyb_testmode 1` gives short timers.
