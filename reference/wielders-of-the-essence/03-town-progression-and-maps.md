# 03 — Town Progression, Maps, Bosses & Procedural Engineering

## Meta-Progression Hub: "From Puddle to Paradise"

![Town Settlement Upgrade Hub](./screenshots/03_town_upgrade_hub.jpg)

Between runs, players return to their persistent swamp settlement. Crucially, *Wielders of the Essence* is **not a free-form grid city builder**—instead, it is a **diegetic, fixed-plot visual upgrade hub**. Clicking any landmark on the stilt-town island opens radial upgrade nodes that show **exact before-and-after stat deltas** and exact material costs (e.g., `Arcane Spear — Projectiles: 1 → 2`, `Essence cost: 15`, `Upgrade cost: 2,000 Gold + 15 Amber`).

### Settlement Currencies & Resource Ledger (7 Total)

Verified directly from the top-right HUD in [Town Upgrade Hub](./screenshots/03_town_upgrade_hub.jpg) and [Run Summary](./screenshots/13_run_summary_screen.jpg):
1. **Gold Coins** — Primary universal upgrade currency (dropped by enemies, chests, events, Greed).
2. **Wood** — Structural building resource (also tradeable in town at escalating market prices).
3. **Stone** — Heavy construction resource for fortifications and higher-tier spires.
4. **Amber / Sun-Resin** — Exotic resource used for spell & spire upgrades.
5. **Purple Crystal** — Rare magical crystal for advanced unlocks.
6. **Glimmerweave / Celestial Spool** — Rare crafting material dropped in chests and late regions.
7. **Blue XP Crystals / Run Experience** — Earned from kills during runs and fed to **The Dormant One** (plus town meta progression).

### Complete Settlement Building Breakdown

Based on official screenshots, devblogs, and late-game player checklists:

| Category | Town Buildings & Max Tiers | Gameplay Function |
| :--- | :--- | :--- |
| **Core Town & Slots** | **Settlement Tier** (Town Hall / Stilts) | Gating progression milestone (`1,500` / `2,200` crystals early); expands **Troop & Spell loadout slot caps** (e.g., bringing 3–4+ troops and spells) and unlocks new plots. |
| **Essence Spires (3)** | **Arcana Spire**, **Creation Spire**, **Destruction Spire** (4 nodes each, up to Tier III) | Unlocks spells of each school, reduces Essence cast thresholds, and adds projectile count / damage / area directly. |
| **Troop Camps (6)** | 6 dedicated Troop Camps (up to Tier III) | Unlocks Hunters, Crawlers, Tremors, Ravagers, Shamans, Eth'dra into the in-run draft pool and boosts their base stats & unit counts. |
| **Wielder Quarters (7)** | 7 Wielder upgrade stations (up to Tier III) | Upgrades individual playable Wielders' starting weapons, health, and signature passive bonuses. |
| **Skill Shrines (16)** | 16 Passive Skill nodes (up to Tier V) | Raises starting levels and cap power of the 16 in-run passive skills (*Brutality*, *Rigor*, *Fury*, *Learning*, *Greed*, etc.). |
| **The Dormant One (Dragon Egg)** | **Egg / Dragon Nest** (up to Tier IX) + Dragon Spell (Tier III) | Fed directly with leftover **Run XP** after every run (even losses). Leveling it hatches the Dragon, unlocking the secret 10th spell (**Breath of the Dragon**) and endgame gates. |
| **Utility & Meta Buildings** | **Tavern**, **Trader**, **Codex**, **Compass** (Tier VII–X), **Buff Shrines**, **Ascension Tower** | **Tavern**: Switch unlocked Wielders; **Trader**: Buy scarce resources like Wood (price increases per purchase); **Codex**: View discovered Synergies; **Compass**: Adds directional edge markers pointing toward Monasteries, Essence Trees, Chests, and Cages; **Ascension Tower**: Unlocks NG+ modifiers after clearing all maps. |

---

## Campaign Maps & Boss Encounters

The campaign spans **five distinct regions** set across the biomes of *Songs of Conquest*, each culminating in a Wave 5 **Final Boss** (plus mid-run **Minibosses** around Wave 2):

| Order | Map Name | Known Biome / Aesthetic | Notable Features & Bosses |
| :---: | :--- | :--- | :--- |
| **1** | **The Marsh Expands** | Swamp / marshland | Opening map; rat & spider swarms, **75-Rat Timed Event**, **Crawler Boss** / Swamp encounters ([Swamp Combat](./screenshots/01_groda_swamp_combat.jpg), [Crawler Boss](./screenshots/11_groda_crawler_boss.jpg)). |
| **2** | **The Heartlands** | Lush forest / clearings | Arleon-inspired woodland; site where **Uncle Rik-Tap** is rescued; **Faey Queen** boss with wide red circular AoE telegraphs ([R'Lac vs. Faey Queen](./screenshots/06_rlac_queen_boss.jpg)). |
| **3** | **Dance of the Vanir** | Snowy northern tundra | Vanir-inspired winter biome; armored **Swine Bosses** & wild boar charges ([Swine Boss](./screenshots/02_swine_boss_fight.jpg)) and giant **Jormr** boss ([Rasc vs. Jormr](./screenshots/14_rasc_jormr_boss.jpg)). |
| **4** | **Words of Wiesh** | Arid savanna / desert | Barya-inspired desert sands; hyena packs, **Dreath** beast boss ([Rik-Tap vs. Dreath](./screenshots/08_riktap_dreath_boss.jpg)), where **R'Lac** is rescued. |
| **5** | **Stoutheart Shall Stand** | Endgame stronghold | Final campaign map gated behind high town upgrades; unlocks post-game **Ascension** upon clearing all maps on higher difficulties. |

*(Note: Official screenshot filenames identify five major boss encounters—**Swine Boss**, **Faey Queen**, **Dreath**, **Crawler Boss**, and **Jormr**—alongside mid-run minibosses and secret puzzles like the Blue Mushroom night-time Easter egg.)*

| | |
| :---: | :---: |
| ![Swine Boss Encounter](./screenshots/02_swine_boss_fight.jpg) | ![Rasc vs Jormr Boss](./screenshots/14_rasc_jormr_boss.jpg) |

---

## Lavapotion's Engineering & Level-Design Architecture

Lavapotion's Steam Devblogs (#2, #3, and *The Remix Update*) reveal four extraordinarily clever engineering solutions that make *Wielders of the Essence* feel crisp and fair—all directly reusable for our own game:

### 1. "Controlled" Random Map Generator (3×3 Grid + Set Pieces + Voronoi)

To capture *Songs of Conquest*'s sense of exploration without spending months hand-crafting huge maps:

| | | |
| :---: | :---: | :---: |
| ![Voronoi + 3x3 Grid](./screenshots/17_devblog_mapgen_voronoi_grid.jpg) | ![Set Piece & Paths](./screenshots/18_devblog_mapgen_setpiece_paths.jpg) | ![Shrine & Road Network](./screenshots/19_devblog_mapgen_shrine_roads.jpg) |

1. **3×3 Sector Grid:** Every map is partitioned into **9 equal sectors**. Designers specify rules per sector (e.g., *"the northeastern sector must contain a major rescue cage or monastery"*), and the generator picks a random position within that sector.
2. **Hand-Authored Set Pieces:** Designed diorama clusters (cages, shrines, ruins, marketplaces, smithies, groves) are stamped onto those sector coordinates so exploration always yields meaningful, readable landmarks.
3. **Voronoi Diagram Biome Regions:** A Voronoi diagram partitions the remaining terrain into semi-organic polygons so forest copses, clearings, mud patches, and obstacles distribute naturally rather than looking like grid tiles.
4. **Speed-Boosted Connecting Roads:** Winding dirt paths connect major Set Pieces. Originally added for visual guidance (*"a subconscious desire to follow the path"*), playtesters thought roads boosted movement speed—so Lavapotion actually added a **speed bonus while running on roads**, organically pulling players from POI to POI!

### 2. Fair Wave & "Anti-Swarm Helper" Spawning

During demo testing, players complained of getting unfairly boxed in by 360-degree swarms. Lavapotion solved this in *The Remix Update* with three systems:
- **Gradual Wave Ramp-Up:** Waves escalate smoothly in spawn rate instead of dumping full enemy counts at second zero.
- **95% Wave-Clear Threshold:** A wave advances as soon as **95% of its enemies are killed**, eliminating tedious backtracking for 1–2 stragglers stuck off-screen.
- **Anti-Swarm Gap Carve-Out:** If the spawner detects the player is completely surrounded on all sides, it intentionally **carves a subtle small gap on one edge of the screen**—giving attentive players a tactical escape lane to dash through without feeling cheap.

### 3. Z-Sorting & POI Readability Fixes

In Devblog #3, Lavapotion noted chests, books, and cages frequently disappeared behind hordes or tall boss sprites. Their fix combined **strict Z-sorting priority** for interactive map objects, **distinct ground glow beacons**, and **screen-edge Compass arrows** showing both icon type (Chest, Magnet, Shrine, Pickaxe, Swirl/Monastery) and exact distance in meters (`46m`, `94m`, `180m`).

---

## Difficulty Progression & Ascension Mode (NG+)

![Run Summary Screen](./screenshots/13_run_summary_screen.jpg)

- **Standard Difficulty Ladder:** Each map scales across multiple difficulties (**Normal → Challenging → Overwhelming → W.T.F.**), multiplying enemy health, aggression, and resource/Gold payouts (after clearing a new best difficulty, Patch 1.1.3 automatically suggests stepping up to the next tier).
- **Ascension Mode (Unlocked Post-Campaign):** A customizable New Game+ ruleset featuring:
  - **Boons** (player-chosen buffs: e.g., extra starting troops, boosted Essence generation, extra shops).
  - **Curses** (voluntary handicaps: e.g., tougher enemies, restricted Wielder slots, higher pressure).
  - Additional Ascension steps and **multiple in-run shops**, letting players tailor their own risk-reward challenge runs—though players noted the transition resets town progression in exchange for starting fresh with modifiers, which is an important design lesson for our own project (see [Doc 04](./04-ui-art-and-design-lessons.md)).
