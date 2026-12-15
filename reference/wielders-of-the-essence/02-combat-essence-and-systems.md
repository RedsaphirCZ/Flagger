# 02 — Combat Architecture, Essence, Roster & Synergies

## The Three-Layer Combat Engine

Every run in *Wielders of the Essence* layers **three distinct damage and utility engines** on top of each other, each visible on the HUD and tracked separately on the post-run DPS meter:

1. **Wielder Signature Attack & Equipment:** Your hero's personal weapon (melee cleave, bow volley, shield bash, etc.), scaled by **Equipment** slots (blades, bows, gloves, boots, armor, shields) bought in shops or drafted on level-up.
2. **Allied Troops (Autonomous Squad):** Recruited units that physically march behind/around you, attack independently, tank/knock back foes, **and act as Essence batteries**.
3. **Essence-Powered Auto-Spells:** Automatic spells drawn from three magical schools (**Arcana**, **Creation**, **Destruction**) plus a hidden ultimate.

---

## The Signature Mechanic: The Essence Engine

In *Songs of Conquest*, units generate colored Essence points during turn-based combat to fuel spellcasting. *Wielders of the Essence* translates that mechanic into real-time bullet-heaven scaling:

![Chain Lightning & Essence UI](./screenshots/04_chain_lightning_combat.jpg)

Look at the top-left HUD under the Wielder portrait in the screenshot above:
- **Three Colored Essence Orbs:**
  - **Arcana (Cyan Star)** — e.g., `2/s`
  - **Creation (Gold/Yellow Triangle)** — e.g., `1/s`
  - **Destruction (Red Flame/Pyramid)** — e.g., `5/s`
- **Dual Function of Essence:**
  1. **Unlock Gate:** Having at least one source of an Essence type (usually by recruiting a troop of that school, or finding an Essence-granting item/shrine/Wielder trait) unlocks that school's spells in your level-up draft pool.
  2. **Cooldown / Cast-Rate Scaling:** Each active spell on the left HUD has an **Essence charge bar**. The higher your Essence generation rate (`X/s`) in that school, the faster the bar fills and the more frequently the spell fires automatically.
- **Why Power Scaling Gets "Insane" (as seen in Wanderbots' video `PCYgU4Ci0bU`):**
  Because **Troop Count × Troop Tier × Essence Talismans/Equipment** multiplies Essence/sec while **Duration**, **Area**, and **Projectile Count** scale each cast, late-run builds hit critical mass where high-tier spells like *Meteor Strikes*, *Chain Lightning*, *Vortex*, or *Cold Snap* overlap continuously—creating a *"semi-perpetual meteor shower"* across the entire screen.

---

## Playable Wielders Roster

The Steam store page advertises *"six Wielders"*, while launch reviews and community discussions identify **seven playable Wielders** (including **Uncle Rik-Tap**, rescued during the campaign). Each Wielder changes your starting weapon, movement speed, and **Troop vs. Spell slot budget**:

| Wielder | Archetype / Visual | Unlock Method | Weapon & Playstyle Notes |
| :--- | :--- | :--- | :--- |
| **G'Roda** | Starting frog Wielder carrying a green banner | Unlocked at start | Balanced melee cleave (*Blade* sweep shown in [Swamp Combat](./screenshots/01_groda_swamp_combat.jpg)); balanced troop & spell slots. |
| **P'Cha** | Beefy armored tortoise Wielder | Rescued during campaign | Slow, tanky, forgiving; heavy stomp/AoE attack that scales strongly with **Area** (pairs naturally with *Tremors* and *Spread*). |
| **Cheekham** | Ranged frog archer | Rescued during campaign | Fires multi-arrow piercing volleys ([Cheekham Combat](./screenshots/10_cheekham_ranged_combat.jpg)); excels at high single-target/line DPS and benefits from nearly all shrines except Range/Area. |
| **Uncle Rik-Tap** | Grizzled elder toad Wielder | Rescued on *The Heartlands* | Heavy frontline/toxic variant ([Rik-Tap vs. Dreath](./screenshots/08_riktap_dreath_boss.jpg)); note store copy counts 6 Wielders while player discussions & official screenshot filenames confirm Rik-Tap as the 7th playable hero. |
| **Rasc** | Bird-mounted frog commander | Rescued during campaign | Above-average movement speed, narrow attack pattern, and **expanded Troop capacity**—seen commanding **5 simultaneous troop slots** in [Rasc vs. Jormr](./screenshots/14_rasc_jormr_boss.jpg). |
| **M'Sugna** | Cloaked spellcaster frog/amphibian | Rescued during campaign | Pure magic glass cannon: trades away Troop slots for **massive Spell capacity**—seen running **7 simultaneous spells** with `0` troop slots in [M'Sugna Spellcaster](./screenshots/07_msugna_spellcaster.jpg). |
| **R'Lac** | Horned red dragonkin with club & shield | Rescued during campaign | Hard-mode / challenge pick ([R'Lac vs. Faey Queen](./screenshots/06_rlac_queen_boss.jpg)); melee attacks interrupt ranged foes (Patch 1.1.3), and synergy **Unleashed Essence** grants Essence directly from each held spell without needing troops. |

*(Note: A few early community threads mention **Eth'dra** near starting loadouts; most guides and synergy tables classify **Eth'dra** as an allied projectile troop rather than a Wielder.)*

---

## Allied Troops

Recruited during runs via level-up drafts (after unlocking their **Troop Camp** in town). Up to 6 Troop Camps exist in town (upgradeable Tier I–III):

| Troop | Essence Provided | Combat Behavior | Notes & Synergies |
| :--- | :--- | :--- | :--- |
| **Hunter** | **Destruction ×2** | Spear-wielding frog infantry arriving in packs; pokes enemies at mid-melee range | First starter troop unlocked in town; reliably fuels *Cold Snap* & *Lightning*; can increase unit count via upgrades. |
| **Tremor** | **Arcana + Destruction** | Small frog riding a giant spider; stomps to deal AoE damage & knockback | Verified directly in [Level-Up Cards](./screenshots/05_level_up_cards.jpg) (`Attacker — Tier 2`). Strong crowd control around the Wielder. |
| **Ravager** | **Destruction + Creation** | Aggressive melee rusher | Chases down threats; spreads *Firewalk* flames via **Trail of Embers**; can gain frog riders via upgrades. |
| **Crawler** | **Creation** | Burrowing swamp worm / acid-spitter | Sprays acid and leaves corrosive puddles; pairs with **Greed** (*Cutpurse Swarm*) for gold & extra chests. |
| **Shaman** | Support caster *(multi-school/buff)* | Chants to buff allies & debuff nearby enemies | Enables **Widened Eye** (`+20% Area`), **Roaring Chant** (`+100% Shaman Damage`), and **Exalted Chant** (upgrades Eth'dra). |
| **Eth'dra** | Projectile caster *(Arcana/support)* | Fires ranged magical projectiles | Pairs with *Arcane Spear* (**Borrowed Edge**: `+1 Pierce`) and *Learning* (**Diligent Study**: drops XP gems while fighting). |
| **Chelun** *(Devblog #3)* | Frontline tank | Giant turtle marching in front of the Wielder | Blocks/pushes ahead of hero; grows to gigantic size at max tier. |

---

## Spells & Essence Schools

Lavapotion's *Swamp Magic!* devblog confirms **3 Essence schools with 3 core spells each**, plus a **10th secret/Egg spell** (**Breath of the Dragon**) unlocked via **The Dormant One** (total 10 spells). Based on official posts, community guides, and direct inspection of the HUD badges in our screenshots:

| Spell | Essence / Observed Badge | Behavior & Scaling Notes |
| :--- | :--- | :--- |
| **Cold Snap** | **Destruction** *(Red Triangle in HUD)* | Damages enemies in an area and freezes them solid cyan; frozen foes take amplified bonus damage. |
| **Lightning Bolt** | **Destruction** | High-impact lightning strike tearing into clustered foes. |
| **Chain Lightning** | **Destruction** *(Red Triangle in `04_chain_lightning_combat.jpg`)* / *(listed Arcana in some community wikis)* | Arcs electricity rapidly across dozens of nearby enemies; devastating against targets frozen by *Cold Snap*. |
| **Rupture** | **Destruction** *(Confirmed in `13_run_summary_screen.jpg` DPS log)* | Area debuff/damage spell appearing alongside *Cold Snap* in G'Roda's summary screen (`78 DPS`). |
| **Meteor Strikes** | **Creation** *(Gold Triangle in `07_msugna_spellcaster.jpg`)* | Bombards enemy swarms with explosive meteors; scales into screen-blanketing showers with high Creation Essence & Duration. |
| **Firewalk** | **Creation** *(Gold Triangle in `11_groda_crawler_boss.jpg`)* | Leaves blazing trails of fire beneath your feet as you move; duration updates extend active Firewalk (Patch 1.1.3). |
| **Caustic Exhale** | **Creation** *(Gold Triangle in `07_msugna_spellcaster.jpg`)* | Emits toxic clouds/puddles around the Wielder; scales with **Area**. |
| **Arcane Spear** | **Arcana** *(Blue Star in `01_groda_swamp_combat.jpg` & Arcana Spire `03_town_upgrade_hub.jpg`)* | Fires bouncing projectiles that ricochet off screen edges (`Projectiles: 1 → 2` at town upgrade). |
| **Celestial Orb** | **Arcana** *(Blue Star in `07_msugna_spellcaster.jpg` & Arcana Spire)* | Orbiting/explosive magical spheres around the Wielder. |
| **Vortex** | **Arcana** *(Blue Star in `07_msugna_spellcaster.jpg`)* | Pulls scattered enemies tightly into a shrinking ring of arcane energy—sets up massive AoE bursts on bosses and waves. |
| **Breath of the Dragon** | **Tri-School / Egg Unlock** | Secret 10th spell gained upon hatching **The Dormant One**; a dragon swoops overhead carpeting the battlefield in fireballs. |

*(Note: Some community wikis list 9 named spells because early launch notes split Vortex/Rupture differently; visual inspection of `07_msugna_spellcaster.jpg` and `13_run_summary_screen.jpg` confirms all of the above icons/effects in actual game builds.)*

---

## Passive Skills, Equipment & Level-Up Drafting

![Level-Up Draft Screen](./screenshots/05_level_up_cards.jpg)

On each level-up, the player picks 1 of 3 cards (with **Rerolls** available), filling limited loadout slots shown at the top of the HUD (**up to 10 Passive Skill diamond slots** plus dedicated **Equipment** and **Troop/Spell** slots):

- **16 Town-Upgradeable Passive Skills** (each upgradeable up to Tier V in town):
  - **Offense:** *Brutality* (raw Damage %), *Fury* (Attack Speed / fire rate), *Precision* (Crit Chance / accuracy), *Spread* (Area / multi-target coverage), *Might*.
  - **Defense & Sustain:** *Rigor* (Max Health `+20% → +40%`, verified in screenshot), *Rejuvenation* (HP/s regeneration), *Protection* (damage reduction / armor), *Thorns*.
  - **Utility & Economy:** *Learning* (XP Multiplier %), *Gathering* (Pickup Range in meters), *Greed* (More Gold % & drops), *Swiftness / Speed* (movement speed), *Duration*, *Interaction Speed*, *Barter* (shop discount %).
- **Equipment Items** (e.g., *Blade*, *Bow*, *Claws*, *Boots*, *Gloves*, *Armor*, *Shield*): Direct flat or percentage combat stats (`Damage 20 → 40`) that appear both in level-up drafts and in **In-Run Marketplaces**.

---

## Synergies / Superpowers (All 28 Known Combinations)

Introduced in the June 2026 *Superpowers Unlocked!* update, combining specific **Troops + Skills**, **Troop + Troop**, **Troop + Spell**, or **Wielder + Spell/Troop** triggers automatic **Synergies**—displayed in a two-row grid in the **Codex** (and as glowing square cards on the Summary screen without consuming extra passive slots).

### Launch Synergies (19 Original Grid Entries)

| # | Synergy Name | Requirements | Effect |
| :---: | :--- | :--- | :--- |
| 1 | **Widened Eye** | Hunter + Shaman | Spells and allied attacks gain **+20% Area** |
| 2 | **Digesting Earth** | Crawler + Tremor | Tremors poison every enemy hit with corrosive bile |
| 3 | **Driven Herd** | Tremor + Ravager | Wielder and all troops deal **+20% Damage** |
| 4 | **Trained Pack** | Ravager + Hunter | Ravagers deal **+20% Damage** |
| 5 | **Hissing Ground** | Shaman + Crawler | Corrosive puddles form near the Shaman when enemies get close |
| 6 | **Storm-Touched** | Hunter + Rigor | Hunters deal **+20% Damage** |
| 7 | **Diligent Study** | Eth'dra + Learning | Eth'dra periodically drop XP gems while fighting |
| 8 | **Exalted Chant** | Eth'dra + Shaman + Fury | Shaman's chant upgrades Eth'dra attacks |
| 9 | **Cutpurse Swarm** | Crawler + Greed | Crawler attacks drop extra Gold and occasionally spawn Treasure Chests |
| 10 | **Worldshaper** | Tremor + Arcana + Creation + Destruction | Tri-school Tremor enhancement *(community discovery)* |
| 11 | **Scavenger's Reach** | Ravager + Gathering | Ravagers gain **+7.5m Pickup Range** |
| 12 | **Roaring Chant** | Shaman + Brutality | Shaman attacks deal **+100% Damage** |
| 13 | **Cheekham's Lesson** | Hunter + Cheekham | Hunters gain **Destruction Essence** |
| 14 | **Borrowed Edge** | Eth'dra + Arcane Spear | Eth'dra projectiles gain **+1 Pierce** |
| 15 | **Brood-Mother's Call** | Crawler + P'Cha | Brood-mother periodically surfaces to crush the densest enemy pack |
| 16 | **Heaving Weight** | Tremor + M'Sugna | Special M'Sugna + Tremor combo *(community discovery)* |
| 17 | **Trail of Embers** | Ravager + Firewalk | While *Firewalk* is active, every Ravager leaves a trail of fire behind it |
| 18 | **Dragging Mark** | Shaman + Rupture | Special Shaman + Rupture combo *(community discovery)* |
| 19 | **Unleashed Essence** | R'Lac + Any Spell | Each spell held by R'Lac grants Essence of its own school directly |

### Patch 1.1.0 Synergies (+9 Post-Launch Additions)

Patch 1.1.0 expanded the synergy pool by 9 more combinations:
- **Charged Prey** *(Hunter + Chain Lightning)*
- **Creeping Frost** *(Cold Snap + Area)*
- **Call of the Marsh**, **Leaden Bile**, **Warlord's Mount**, **Blood Mark**, **Steady Ground**, **Acid Craters**, and **Overflow**

---

## In-Run Chests, Marketplace & Trinkets

| | |
| :---: | :---: |
| ![Treasure Chest Modal](./screenshots/09_treasure_chest_loot.jpg) | ![In-Run Marketplace](./screenshots/12_in_run_marketplace.jpg) |

- **56+ Trinkets (Passive Relics):** Found by standing next to Treasure Chests until the interaction ring fills. Chests award **up to 3 trinkets** plus Gold and Town Building Materials simultaneously.
  - *Observed examples & rarities:* **Tools of the Master Mason** (*Epic*: `+60% Interaction Speed`), **Dragonscale Crown** (*Legendary*: `+30% Duration`), **Arcane Tome** (*Epic*: `+15% Experience`), **Ancient Ember** (`+30% XP`), **Circlet of Swift Winds** (`+30% Attack Speed`), **Mirror of the Moon** (`+Range`), **Talisman of Destruction Essence** (`+1 Destruction Essence`).
- **In-Run Marketplace:** Merchants spawn on the map selling **6 rarity-tiered Gear items** (`Common` 60g → `Rare` 110g → `Epic` 170g → `Legendary` 340g, discounted by your **Barter %** stat), with **Reroll** support. Even Legendary gear such as **Gloves of Eternity** (`+15% Attack Speed, +30% Crit Bonus, +10% Crit Chance, +1 Creation Essence`) can directly feed your spellcasting engine.
- **Map Shrines & Events:** Standing inside **Shrines / Essence Trees** or rescuing **Guarded Cages** grants permanent run buffs, extra Essence, or unlocks new Wielders; timed events (such as *"Kill 75 rats before the timer expires"*) reward bonus chests or trigger mini-bosses.
