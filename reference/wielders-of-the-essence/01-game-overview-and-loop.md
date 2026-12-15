# 01 — Game Overview & Core Gameplay Loop

## High-Concept Pitch

**Wielders of the Essence** is a **single-player bullet-heaven (horde survival) roguelite fused with incremental town building**, created by **Lavapotion** as a fast-paced spin-off of their turn-based fantasy strategy game *Songs of Conquest*.

While *Songs of Conquest* asks players to deliberate over hex-grid battles for hours, *Wielders of the Essence* distills the same universe (**Aerbor**), chunky 2.5D HD pixel art, **Wielders**, **Troops**, and **Essence magic** into **8-minute survival sprints** bridged by a cozy, tangible settlement upgrade loop—explicitly inspired by the incremental hit *Shelldiver*.

> **Studio Design Mantra:** *"First the chaos, then the calm."* — Short, high-intensity runs feed loot into a persistent town that visually grows *"from puddle to paradise"*, turning impossible early swarms into power fantasies within a tight 8–20 hour arc.

---

## Core Design Pillars

1. **Compact 8-Minute Runs, Finite Campaign Arc**
   Instead of 30-minute *Vampire Survivors* marathons, each map run is tuned for ~8 minutes across 5 escalating waves plus a final boss. Players can finish a session in a coffee break and immediately spend their spoils.
2. **Every Run Counts (Zero-Waste Meta Loop)**
   Even a failed run brings home every Gold coin, Wood, Stone, Amber, Glimmerweave, Celestial Spice, and XP Crystal collected. Furthermore, leftover run XP feeds **The Dormant One** (a mysterious Dragon Egg in town), guaranteeing forward momentum even after a brutal loss.
3. **Three-Layer Combat Synergy (Hero + Army + Essence Magic)**
   Unlike standard auto-shooters where floating weapons are independent, your **Allied Troops** fight autonomously on the battlefield **and** generate colored **Essence** (`Arcana`, `Creation`, `Destruction`). That Essence both unlocks spells of the matching school and directly accelerates their automatic cast rate.
4. **Controlled Exploration Inside Runs**
   Maps are not empty arenas. Exploring procedural maps rewards players with **Treasure Chests** (trinkets + bulk resources), **Shrines / Monasteries**, **Cages** (unlocking new Wielders), **Resource Nodes**, **Timed Events**, and **In-Run Marketplaces** to spend Gold mid-run.
5. **Diegetic Settlement Progression**
   Between runs, upgrades are not buried in an abstract spreadsheet. Every unlock constructs or upgrades physical pixel-art buildings on stilts in your swamp town, visibly transforming a muddy campsite into a bustling fantasy settlement.

---

## Macro & Micro Gameplay Loop

```mermaid
flowchart TD
    Start["First Launch: Guided Tutorial Run (Designed Loss)"] --> EggBargain["Teleported to The Dormant One (Dragon Egg)"]
    EggBargain --> TownHub["Town Settlement Hub (Calm Phase)"]

    subgraph TownLoop ["Between-Run Meta Progression"]
        TownHub --> FeedEgg["Feed Run XP to The Dormant One (Hatch / Level Dragon)"]
        TownHub --> BuildTown["Spend Gold & 5 Exotic Resources on Fixed-Plot Buildings"]
        BuildTown --> UnlockContent["Unlock Troops, Spells, 16 Passive Skills, Compass, Tavern, Codex"]
        TownHub --> SelectRun["Tavern & Map Portal: Pick Wielder, Map & Difficulty / Ascension"]
    end

    SelectRun --> RunStart["Enter Procedural Map (~8-Minute Chaos Phase)"]

    subgraph RunLoop ["In-Run Combat & Exploration Loop"]
        RunStart --> Explore["Follow Roads (+Speed) & Compass POIs"]
        Explore --> Fight["Auto/Aimed Wielder Attack + Allied Troops + Essence Auto-Spells"]
        Fight --> Drops["Collect XP Gems, Gold & Crafting Resources"]
        Drops --> LevelUp["Level-Up Draft: Choose Troop, Spell, Passive Skill, Gear, or Synergy (+Rerolls)"]
        Explore --> POIs["Open Chests (3 Trinkets), Buy Gear at Marketplace, Clear Shrines & Events"]
        LevelUp --> Fight
        POIs --> Fight
        Fight --> Waves["Clear 5 Waves (95% Kill Threshold) -> Spawn Map Boss"]
    end

    Waves -->|"Boss Defeated or Wielder Falls"| Summary["Run Summary: Stat Deltas, DPS Breakdown, Wave Timeline, Kept Loot"]
    Summary --> TownHub
```

---

## Opening Onboarding: The Guided-Loss Tutorial

Rather than dumping mechanics via text walls, the opening run teaches through failure and narrative framing:
- You start with **G'Roda** (the iconic frog Wielder) in *The Marsh Expands* with no troops and minimal stats.
- After tasting a couple of early level-ups (e.g., *Rejuvenation*, *Greed*), the escalating swarm overwhelms you in a **scripted/expected defeat**.
- Upon dying, you awaken beside **The Dormant One** (an ancient glowing Egg), which absorbs your banked run XP and strikes a bargain: feed it Essence/XP from runs and raise a settlement around it, and it will teach you to command troops and wield magic.
- Returning to town immediately lets you raise the **Settlement to Tier 1**, build the **Hunter** camp, and step back into the portal with an actual ally at your side—creating an immediate, memorable power contrast between Run 0 and Run 1.

---

## Controls, Input & Accessibility

Lavapotion explicitly designed *Wielders of the Essence* to feel great on both **PC (Mouse + Keyboard)** and **Steam Deck / Controllers** (achieving full Steam Deck Verified status):

| System | Implementation Details |
| :--- | :--- |
| **Movement** | WASD / Arrow Keys / Left Analog Stick; walking on dirt roads grants a subtle **movement speed bonus**. |
| **Primary Aiming** | Supports **Auto-Aim** (prioritizing nearby threats for melee, patched in 1.1.0), **Manual Directional Aim** (mouse cursor / right stick for sweeping attacks like G'Roda's blade or Cheekham's bow), plus **Mouse-Only** and **Keyboard-Only** play modes. |
| **Interaction** | Stand briefly inside POI rings (chests, shrines, cages, shops) to activate—scaled directly by the **Interaction Speed** stat (boosted by trinkets like *Tools of the Master Mason* `+60%`). |
| **Visual Accessibility** | Toggleable **HUD density** (`Normal`, `Minimal`, `Hidden` added in Patch 1.1.0), **Ultrawide HUD narrowing**, **customizable Wielder & allied troop outline colors**, **aim cursor style/size**, **Depth-of-Field toggle**, **subtitle & text size options**, and **color alternatives**. |
| **Audio & QoL** | Independent music/SFX sliders with proper audio ducking, plus optional **Twitch Chat Integration** allowing viewers to vote on level-up draft cards. |
