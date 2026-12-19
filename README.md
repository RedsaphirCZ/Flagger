# Flagger

A vexillological roguelike deckbuilder for **Godot 4.8**. Your deck is 40 real-world flags.
Raise formations of up to five flags to beat a score target. Hire Diplomats who bend the
scoring rules, and survive eight antes of escalating Crises.

![Scoring a hand](docs/screenshots/scoring.png)

## Running it

1. Open the folder in Godot 4.8 (Project Manager → Import → `project.godot`).
2. Press **F5**.

The game uses the Compatibility renderer, so it runs on modest GPUs and exports to the web.

## How it plays

**Flags are cards.** Each flag has:

| Attribute | Acts like | Values |
|---|---|---|
| Pattern | rank | Stripes, Bars, Cross, Disc, Star, Wedge |
| Continent | suit | Europe, Asia, Africa, Americas, Oceania |
| Colours | tags for synergies | red, white, blue, green, yellow, black, orange |
| Prestige | card value | pattern base + 2 per colour |

**Each round** you draw 8 flags. You get 4 hands to **Raise** (play) up to 5 flags and
3 **Retires** (discards). Score = (formation Prestige + scoring flags' Prestige) × Mult.

**Formations**, roughly weakest to strongest:

| Formation | Needs | Base |
|---|---|---|
| Lone Flag | anything | 5 × 1 |
| Twin Banners | 2 of a pattern | 10 × 2 |
| Double Alliance | 2 + 2 of patterns | 20 × 2 |
| Triple Standard | 3 of a pattern | 25 × 3 |
| Coalition | 3 + 2 of patterns | 30 × 3 |
| World Tour | 5 flags, 5 different continents | 35 × 4 |
| Quad Standard | 4 of a pattern | 50 × 5 |
| Continental Union | 5 flags, one continent | 50 × 5 |
| Grand Parade | 5 of a pattern | 80 × 8 |

A hand always scores as the most valuable formation it makes at your current levels.

**Run structure:** each ante has a *Briefing*, a *Summit* (×1.5 target) and a *Crisis*
(×2 target plus a rule twist such as Embargo, Colour Ban, Quorum or Sanctions). Clear
ante 8 to win. Between rounds you visit the **Embassy Market**:

- **Diplomats** (35, in 3 rarities): passive allies. For example, *Crimson Envoy* gives
  +3 Mult per scored red flag, *Globetrotter* gives ×3 on a World Tour, and *Old Map*
  grows with every hand you raise.
- **Treaties**: level up one formation.
- **Edicts**: stamp flags with Gold, Wax, Silver or Ink, or annex and exile flags to
  shape your deck.

Money comes from blind rewards, unused hands and interest ($1 per $5 held, capped).

## Project layout

```
scripts/
  game.gd              autoload: run state and every rule (pure logic, no UI)
  sfx.gd               autoload: chiptune sounds synthesised at startup
  main.gd              root: screen switching, background, CRT, popups, tooltips
  data/                flags, formations, diplomats, dispatches, crises
  ui/                  card widgets, sidebar, inventory bar, procedural flag art
  screens/             title, blind select, round, shop, game over
shaders/               rippling background, CRT post-process, flag cloth shading
tools/autotest.gd      headless bot simulation and screenshot harness
```

There are no image assets. All flags, cards and portraits are drawn procedurally. To
add a flag, add an entry to `scripts/data/flag_data.gd`. To add a Diplomat, add an
entry to `scripts/data/diplomat_data.gd`. Most effects are pure data (`cond` + `add`).

## Testing

```bash
# 200 bot runs through the rules engine; prints how far they got
godot --headless --path . -- --autotest --sim=200

# drive the real UI and save screenshots (needs a display or xvfb-run)
godot --path . -- --autotest --shots=/tmp/flagger-shots
```

## Credits

- Font: [Pixelify Sans](https://github.com/eifetx/Pixelify-Sans) under the SIL Open Font
  License (`assets/fonts/OFL.txt`).
- Flag designs are simplified renderings of national flags.
