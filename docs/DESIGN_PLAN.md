# Genshin: Eternal Descent — Design Plan & Technical Roadmap

*"Hades, if Zagreus were the Traveler, the gods were Teyvat's characters, and combat revolved around elemental reactions."*

## 1. Design analysis

| Pillar | Hades reference | Genshin identity | Our interpretation |
|---|---|---|---|
| Combat feel | Instant inputs, dash-cancel, hitstop | Normal / Charged / Skill / Burst kit | Buffered inputs, dash cancels everything, 4-hit combo + hold-to-charge |
| Build variety | Boons from gods | Elements & artifacts | Blessings from Genshin characters + artifact-set effects |
| Tactics | Enemy telegraphs, crowd control | Elemental reactions | Auras on enemies; reactions give tactical effects (spread, shields, stun), not just multipliers |
| Structure | Chamber → reward → door choice | Domains | "The Abyssal Domain": a self-rebuilding Mondstadt ruin |
| Meta | House of Hades, Mirror | Teyvat NPCs | Mondstadt hub, permanent upgrades, element unlocks |

## 2. Technical risks and how they're handled

| Risk | Mitigation |
|---|---|
| No real sprites/animations yet | All characters/enemies/effects are drawn procedurally (outlined anime-style shapes). Art is isolated in `*_art.gd` / `_draw_body()` so sprites can replace it without touching gameplay. |
| Combat feel is hard to get right | Input buffering, dash-cancel, hitstop, shake, squash, trails built in from day one; numbers are in data tables (`COMBO`, `PlayerStats`). |
| Reaction system explosion (12 reactions) | Generic `ElementalAura` + `Reactions` dispatcher. Swirl fully done now; others resolve already and get their tactical effects in Milestone 3. |
| Godot not available to the AI for testing | Code written defensively (explicit types, no fragile node paths — nodes built in code). Remaining runtime verification is done by the creative director following `HOW_TO_PLAY_VI.md`. |
| Scope creep | Strict milestones; content expansion only after Milestone 6. |
| Hitstop breaking input | Inputs captured in `_unhandled_input` and buffered, not polled per physics frame. |

## 3. Simplifications for the first playable

- Fixed 3-wave arena instead of a room graph (graph comes in Milestone 2).
- Only Anemo Traveler; architecture lets Skill/Burst scripts be swapped per element.
- Synthesised sound effects (no files) until real audio is sourced.
- No save system yet (settings already save).
- Angled view is faked with a tall back wall, y-sorted characters and vertical character art.

## 4. Architecture

```
res://
  autoload/        GameState (input, settings, hitstop, shake, FX spawning)
                   Audio (synthesised SFX, Audio.play("id"))
  scenes/          thin .tscn wrappers (main menu, arena, player, enemies)
  scripts/
    player/        player.gd (state machine), player_stats.gd (Resource), aether_art.gd
    combat/        elemental_aura.gd, reactions.gd, palm_vortex.gd, gust_surge.gd
    enemies/       enemy_base.gd (+ hooks), hilichurl, hilichurl_shooter, abyss_mage, ground_layer
    projectiles/   enemy_projectile.gd
    rooms/         combat_arena.gd, arena_floor.gd, pillar.gd
    ui/            hud.gd, main_menu.gd, overlay_menu.gd, pause_controller.gd, ui_style.gd
    effects/       fx.gd, damage_number.gd, afterimage.gd
    systems/       element.gd, art.gd, game_camera.gd
  data/characters/ aether_base_stats.tres (editable in Inspector)
```

**Core rules**
- Every player hit goes through `player.deal_damage()` → `enemy.take_hit(hit_dict)` → aura/reaction → damage. Blessings will hook here.
- Enemies extend `enemy_base.gd` and override small hooks (`_ai_move`, `_begin_attack`, `_on_attack_start`, `_draw_body`, `_draw_telegraph`).
- Every dangerous enemy attack has a ground telegraph drawn on `GroundLayer` (below characters).
- Physics layers: 1 = world, 2 = player, 3 = enemies (bit value 4).

## 5. Core gameplay systems (Milestone 1)

- **Traveler**: 4-hit combo (sweep, sweep, thrust, wide finisher), hold LMB for a 360° charged slash, dash (0.16 s, i-frames, passes through enemies, cancels anything), Palm Vortex (pull + ticks + burst, absorbs elements), Gust Surge (travelling, bouncing tornado).
- **Enemies**: Hilichurl (melee smash, red circle telegraph), Hilichurl Shooter (kites, aim line that locks before firing), Abyss Mage (Pyro shield, fireball volley, eruption circle, blink).
- **Elements**: Abyss Mage carries a permanent Pyro aura → Swirl spreads Pyro to other enemies and lets the vortex/tornado absorb Pyro.
- **Feel**: hitstop, screen shake, sparks, damage numbers, crit numbers, afterimages, sword trails, hit flash, squash & stretch.

## 6b. Weapons (replaces master-prompt PART 10 — update of 2026-11-21)

**Philosophy:** like Hades' Infernal Arms, each weapon changes *how* you fight, not just numbers. Aether starts with the Sword; other weapons are unlocked permanently and chosen before a run (no switching mid-run).

**Architecture (implemented)**
- `WeaponData` Resource per weapon (`data/weapons/*.tres`): name, type, descriptions, base damage / speed / range multipliers, crit bonus, shield multiplier, super armor, charge time, UI ratings, combo steps, charged attack, behaviour script, art, unlock requirement.
- `WeaponBehavior` (attack component) — data-driven hit shapes: `arc` sweep, `line` thrust, `circle` around Aether, `point` slam. Subclasses add signatures: `sword_behavior`, `claymore_behavior`, `polearm_behavior`.
- The player controller only asks the equipped weapon to begin/update attacks; it never contains weapon logic. A new weapon = new .tres (+ optional small subclass).
- Weapons use `player.current_element`, so every future Traveler element works with every weapon automatically.

| Weapon | Identity | Combo | Charged | Element integration | Status |
|---|---|---|---|---|---|
| Sword | Balanced, fast, medium reach, +5% crit | 4 hits: sweep, sweep, thrust, wide finisher | Forward crescent slash, heavy knockback | Finisher + charged release piercing wind blades | **Done** |
| Claymore | Slow, wide, heavy; super armor; 1.75× vs shields | 4 hits: two wide sweeps, overhead ground slam, spinning sweep | Hold = spin (repeated hits, slow walk); release = slam | Spin-finisher slam releases an elemental shockwave (crowd control) | **Done** |
| Polearm | Fast, long, narrow; +12% crit; single-target | 5 hits: thrust, thrust, sweep, 3-hit flurry, lunge thrust | Invulnerable lunge that pierces the whole path | Flurry applies the element; lunge fires a wind lance | **Done** |
| Bow | Ranged, mouse aimed, aim assist, move while shooting | 4-step volley (1,1,2,3 arrows) | 3-level aimed shot; Lv2 elemental arrow pierces + bursts | Lv2 arrows carry the element and Swirl from range | **Done** |
| Catalyst | Elemental specialist, +20% elemental dmg, weak physically | 4-step homing orb chant (1,1,2, big bursting orb) | Grow a field at the cursor, detonate + pull inward | Every hit applies the element; Attunement absorbs swirled elements for 6 s | **Done** |

**Unlocks (saved in user://progress.cfg)**
- Sword — start. Claymore — clear 5 chambers in descents (total). Polearm — complete a descent (defeat the Guardian). *(Changed in Milestone 2; the Training Arena no longer unlocks weapons.)*
- Bow — defeat 10 Hilichurl Shooters (saved; Amber's Ranged Trial can replace this once NPC events exist). Catalyst — trigger 15 Swirls (saved; Lisa's Elemental Trial can replace this once story events exist).
- Locked weapons stay visible with their requirement; unlocks show a banner and appear on the victory screen.
- Prototype setting "unlock all weapons" (on by default during development) lets testers try finished weapons early.

**Weapon roadmap**
| Step | Content | Status |
|---|---|---|
| A | Architecture, Sword on the new system, selection data | Done |
| B | Claymore + Polearm with unique combos, charged attacks, art | Done |
| C | Bow, player projectile system, mouse aiming, charged shots | Done |
| D | Catalyst, elemental projectiles, weapon–element interactions | Done |
| E | Weapon mastery (cosmetics, extra upgrade options, small bonuses), weapon-specific upgrade pools | Upgrade pools done (M2, 4 refinements per weapon); mastery pending |

**Weapon-specific upgrades and artifacts** follow the master-prompt examples (e.g. Sword "every third attack creates an extra slash", Claymore "charged attacks explode", Polearm "crits trigger a second strike"). They are added to the reward pools in Milestone 2, alongside weapon-themed artifact effects (Bow projectile damage, Claymore stagger, Polearm speed, Sword combo, Catalyst application).

## 6c. Roguelite structure (Milestone 2)

- **RunState** (`GameState.run`) owns everything that lasts for one descent: stats, HP, energy, Mora, blessings, the map and the current chamber. The player loads from it when a chamber starts and saves to it when leaving through a door.
- **Map**: 9 depths (sizes 1-3-3-3-3-3-3-2-1), links between neighbouring columns so every node is reachable; fixed beats at depths 3–8, Guardian at depth 9. Each node stores its type (combat/elite/treasure/healing/shop/guardian) and the reward it gives.
- **Blessing data** lives in `data/blessings/boons.json`. Every effect is either `{"mod": key, "v": [4 rarity values]}` (read by combat code through `player.mod(key)`) or `{"stat": field, "op": add|mult, "v": [...]}`. Adding a blessing needs no code if it reuses an existing modifier key.
- **Rooms**: `run_room.gd` extends the arena; templates set size, pillars and tint; waves are generated from depth; doors, the reward orb, the statue, the merchant and chests are `interactable.gd` nodes (E to use).

## 6d. Elemental combat (Milestone 3)

- **Reactions** live in `Reactions` (static). `trigger()` runs one when `ElementalAura.apply()` reports it. Reaction damage uses the triggering hit's `base_attack`. Reaction-made damage carries `no_aura: true`, so it can never chain into endless reactions.
- **Statuses** live on `EnemyBase`: `frozen_t`, `shred_t`, `ec_t`, `burn_t`. Freezing interrupts wind-ups and skips the AI. `freeze_resist` is ready for bosses.
- **Dendro Cores** (`dendro_core.gd`) and **Crystal Shards** (`crystal_shard.gd`) are world objects. Cores react to Electro or Pyro landing within 130 px (`Reactions.touch_cores`). At most 6 cores exist at once.
- **Hazards** (`hazard.gd`) apply elements through `EnemyBase.apply_element()`, which has a 1.2 s cooldown per enemy to stop puddle spam. Vents and pylons cycle idle → warn (1.1 s telegraph) → erupt.
- **Blessing modifier conventions**:
  - `<element>_<tag>`: infusion; tags are normal, charged, skill, burst and crit.
  - `<element>_dmg`: element damage bonus.
  - `rx_<reaction>`: one reaction's bonus. `reaction_dmg`: all reactions.
  - Companions: `guoba`, `oz`, `rain_screen`; their speed: `guoba_speed`, `oz_speed`.
  - Dash: `dash_lightning`, `dash_dendro`.
  - Reaction extras: `ec_chain`, `hyperbloom_extra`, `core_shield`.
- **Chamber themes**: every map node has an `element`. `run_room.gd` builds the waves from it and picks hazard elements that react with it (`REACT_PAIRS`).

## 6e. Boss (Milestone 4)

- **Maguu Kenki** extends `EnemyBase`.
  - Attack choice: `_choose_pattern()` picks from a pool by phase and distance. `forced_pattern` lets QA or scripts pick the next attack. `_chain` handles combos.
  - Helpers: `boss_strike.gd` (delayed ground strikes) and `kenki_clone.gd` (telegraphed clone dashes). Neither is an enemy, so neither can be hit.
- **Phases:** `_modify_incoming()` clamps damage at the 66% and 33% thresholds and starts the transition: 1.8 s of immunity, a knockback shockwave and the `phase_changed` signal, which the room uses for the banner.
- **Poise:** each hit wears it by 35% of the damage, plus 60% more for reaction damage, plus 18 for heavy hits. When empty: a 3.5 s stun and ×1.3 damage taken.
- **Readability rules:** every attack has a ground telegraph of at least 0.42 s, the finisher's is 2.3 s, and the finisher always has a safe zone.
- **Run end:** `run_room._show_end_screen()` awards Starglitter once, records the boss defeat and shows `run_summary.gd`. Run statistics live on `RunState`, filled by the player's damage pipeline and `add_mora()`.

## 6f. Hub and meta progression (Milestone 5)

- **Scene flow:** main menu → hub (`scenes/hub/hub.tscn`) → `run_room` chambers → summary → hub. `GameState.HUB_SCENE` is the home scene. The Training Arena is reached from Amber.
- **Persistence** (`GameState.progress`, ConfigFile):
  - Every key is type-checked on load against the defaults. Upgrade ranks are clamped to their maximum.
  - `save_progress()` copies the last good file to `progress_backup.cfg` before writing. `load_progress()` falls back to the backup.
  - `default_progress` keeps a clean copy (QA runs on it and restores the real save afterwards).
- **MetaDB** (`scripts/meta/meta_db.gd`): upgrade and unlock catalogue. `apply_to_run()` turns upgrade ranks into stats and modifiers on a fresh `RunState`:
  - `chamber_heal`, `rarity_luck`, `revives`.
- **Gating:** `GameState.is_giver_available()` and `is_artifact_available()` filter map providers, shop blessings and artifact offers. `is_element_available()` gates the Domain Gate.
- **Elements:** the player chooses the Skill/Burst scripts by `current_element`:
  - Anemo: `palm_vortex` / `gust_surge`.
  - Geo: `starfell_sword` / `wake_of_earth`.
  - A new element = 2 scripts + an entry in `MetaDB.ELEMENTS` and an unlock.
- **Dialogue:** `data/dialogue/hub.json`. For each NPC, `talks` (id, `when` conditions, lines) are played once, in order; otherwise random `idle` lines. Encounter chamber texts live in `run_room.EVENTS`.

## 6. Roadmap

| Milestone | Content | Status |
|---|---|---|
| 1 Core combat | Movement, combo, charged, dash, Anemo kit, 3 enemies, arena, HUD, menus, SFX | **Done — QA passed** |
| 1.5 Weapons A–D | Weapon architecture, all 5 weapons, weapon select, saved unlocks | **Done — QA passed** |
| 2 Roguelite foundation | Room templates, door choice + map, rewards (3 cards), blessings (Venti, Zhongli, Bennett, Kazuha + duos), weapon refinements, artifacts, Mora, healing & shop rooms | **Done — QA 235/235** |
| 3 Elemental combat | All 12 reactions with tactical effects, elemental slimes + mage variants, room hazards, chamber themes, Xiangling/Fischl/Xingqiu/Nahida blessings, companions, infusions | **Done — QA 293/293** |
| 4 Boss & full run | Maguu Kenki (3 phases, 7 patterns, poise), boss arena, victory/game-over, run stats, Starglitter | **Done — QA 328/328** |
| 5 Hub & meta | Mondstadt hub, permanent upgrades, unlocks, save/load + backup, NPC dialogue + encounters, Geo element | **Done — QA 391/391** |
| 6 Polish | Sprites (SpriteCast/SpriteCook candidates), animation, audio, balancing, performance | Next |
| 7 Expansion | More elements, NPCs, regions, bosses | |

## 7. Software required

- **Godot Engine 4.3 or newer — "Standard" version (not .NET)** from godotengine.org. Nothing else is required.

## 8. Missing tools / assets

- No Godot available in the AI's workspace → runtime testing is done by the director (5-minute checklist in `HOW_TO_PLAY_VI.md`).
- No image-generation tool used → art is procedural placeholder (intentional, swappable).
- No audio library → sounds are synthesised in code; replace via `Audio._sounds` ids.
