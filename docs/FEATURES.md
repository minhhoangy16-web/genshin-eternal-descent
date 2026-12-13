# Feature Checklist

Legend: [x] implemented (code written) · [~] partial · [ ] pending
Status 2026-11-21: Milestones 1–5, weapons A–D and the Milestone 6 engine preparation verified in Godot 4.7.2 by the automated QA suite (419/419 pass, see docs/QA_REPORT.txt).

## Milestone 1 — Core combat prototype
- [x] Godot 4 project, folder structure, autoloads, input map (WASD, mouse, Space, Q, E, Esc)
- [x] Main menu (New Run, Continue [disabled until saves], Settings, Credits, Exit) with animated Mondstadt scene
- [x] Settings: master volume, fullscreen, screen shake (saved to user://settings.cfg; corrupt file → defaults)
- [x] Aether: procedural anime-style art, idle/walk bob, attack/charge/dash/hurt/death poses
- [x] Smooth camera, mouse look-ahead, room limits, trauma screen shake
- [x] 4-hit normal combo with buffering, lunges, knockback, hitstop, sparks, trails
- [x] Charged attack (hold LMB): windup ring, 360° slash, heavy knockback
- [x] Dash: i-frames, passes through enemies, cancels attacks/casts, afterimages, cooldown
- [x] Anemo Skill — Palm Vortex: pull, Anemo ticks, final burst, element absorption
- [x] Anemo Burst — Gust Surge: travelling/bouncing tornado, drags enemies, repeated damage, absorption
- [x] Energy system (hits, skill, kills) and Energy Recharge stat
- [x] PlayerStats resource with all requested stats (HP, ATK, ATK speed, crit, move speed, elemental bonus, ER, dash CD, DMG reduction)
- [x] Hilichurl, Hilichurl Shooter, Abyss Mage (Pyro shield) with telegraphs, hit reactions, deaths, summon circles
- [x] Elemental aura system + Swirl (spreads element, AoE damage, absorption)
- [x] All reactions have tactical effects (Milestone 3)
- [x] Arena: Mondstadt ruin floor, back wall, banners, lanterns, broken pillars, wind sigil, ambient particles, vignette
- [x] 3 waves, heal between waves, victory/defeat screens with run stats
- [x] HUD: HP (with damage lag), energy, dash, skill cooldown, burst charge, wave/enemy counter, timer, banners, help line (F1)
- [x] Pause menu (Resume, Restart, Main Menu, Quit)
- [x] Synthesised SFX for all actions
- [x] Max 2 simultaneous enemy attackers (Hades-style pacing)
- [x] Automated QA suite: scenes/tests/qa_runner.tscn (F6) → docs/QA_REPORT.txt

## Weapons update A+B (v0.2) — QA 114/114 passed in Godot 4.7.2
- [x] Data-driven weapon architecture (WeaponData + WeaponBehavior), player refactored
- [x] Sword (4-hit combo, crescent charged slash, wind blades)
- [x] Claymore (heavy combo, super armor, shield breaker, spin + shockwave slam)
- [x] Polearm (fast combo, elemental flurry, piercing lunge + wind lance)
- [x] Player projectile system (wind blade, wind lance)
- [x] Weapon select screen with locked weapons + requirements
- [x] Saved weapon unlocks + notifications (rules updated in Milestone 2)
- [x] Bow (Weapon Milestone C): volley, move-while-shooting, aim assist, 3-level charged shot, elemental bursting arrow, unlock via 10 Shooters — QA 138/138
- [x] Catalyst (Weapon Milestone D): homing elemental orbs, +20% elemental dmg, cursor field charged attack, Attunement, unlock via 15 Swirls — QA 157/157 · [~] Weapon upgrade pools done in M2; weapon mastery (E part 2) pending

## Milestone 2 — Roguelite foundation (v0.5) — QA 235/235 passed in Godot 4.7.2
- [x] Run state (HP, energy, Mora, blessings, stats carried between chambers)
- [x] 9-chamber branching map, all chambers reachable, fixed rest/shop/elite beats, Guardian at the end
- [x] 6 room templates, depth-scaled waves and enemy stats, elite enemies
- [x] Doors sealed until the reward is claimed, reward icon on each door, E to enter, fade transition
- [x] Reward selection screen (3 cards, rarity colours, keys 1/2/3)
- [x] Blessings: Venti, Zhongli, Bennett, Kazuha (6 each) + 2 Duo blessings, 4 rarities
- [x] Weapon refinements: 4 per weapon, matched to the equipped weapon (Weapon Milestone E, part 1)
- [x] 8 artifacts (treasure vault, shop)
- [x] Mora from enemies and Mora chambers; Max HP chambers
- [x] Rest chamber (Statue of the Seven, heal 40%)
- [x] Marjorie's shop (4 items, confirm before buying, not enough Mora → refused)
- [x] Map screen (Tab / M) with route, current chamber and legend
- [x] HUD: Mora, blessing icons, shield bar, interaction prompt
- [x] Run summary on death / victory; Abandon Descent in pause menu
- [x] Unlocks moved to descents (Claymore: 5 chambers; Polearm: finish a descent); Training Arena kept for practice
- [ ] Weapon mastery levels (Weapon Milestone E, part 2)
- [ ] Mid-run save / Continue (Milestone 5)

## Milestone 3 — Elemental combat (v0.6) — QA 293/293 passed in Godot 4.7.2
- [x] Vaporize, Melt (order-dependent amplification)
- [x] Overloaded (explosion + knockback), Superconduct (physical shred)
- [x] Electro-Charged (ticks + chains to wet enemies)
- [x] Frozen (immobilise) + Shatter on heavy hits; Frozen carries Cryo for Swirl
- [x] Burning (damage over time)
- [x] Bloom → Dendro Cores; Hyperbloom (homing seeds); Burgeon (big blast)
- [x] Crystallize → shard pickup → shield
- [x] Enemy reaction status visuals (ice, flames, sparks, shred mark)
- [x] 5 elemental Slimes (telegraphed leap, elemental puddle on death)
- [x] Abyss Mage element variants (Pyro, Hydro, Cryo, Electro) with counter-element shield weaknesses
- [x] Room hazards: puddle, embers, frost, static, grass, vent, pylon (telegraphed)
- [x] Anemo interaction: Palm Vortex / Gust Surge absorb hazard elements
- [x] Chamber elemental themes (map gem), reacting hazard elements, hazards scale with depth
- [x] New givers: Xiangling, Fischl, Xingqiu, Nahida (6 blessings each)
- [x] Companions: Guoba, Oz, Rain Screen
- [x] Infusion blessings (element on normal/charged/skill/burst/crit), element damage bonuses, per-reaction bonuses
- [x] 5 new Duo blessings, 5 new artifacts, Zhongli Crystallize blessings, Venti/Kazuha reaction blessings
- [x] Run summary: reactions triggered + favourite reaction
- [ ] Traveler element selection (other Traveler elements) — Milestone 5 (hub)
- [ ] Mitachurl / Ruin Guard / Fatui enemies — planned with Milestone 4 content

## Milestone 4 — Boss and complete run (v0.7) — QA 328/328 passed in Godot 4.7.2
- [x] Maguu Kenki: 3 phases, 7 attack patterns, all telegraphed
- [x] Phase transitions (no skipping, immunity, shockwave, banners)
- [x] Poise bar → stun + bonus damage; reactions/heavy hits break it faster
- [x] Elemental side: Cryo attacks chill the Traveler, frost patches, Frozen resistance, Hydro puddles in the arena
- [x] Dedicated boss arena (Kenki's Shrine) as chamber 9
- [x] Boss HUD (health with phase marks, poise, state labels)
- [x] Victory screen and Game Over screen with run statistics and build list
- [x] Run statistics: damage dealt/taken, best hit, Mora earned, reactions, boss time, killer
- [x] Starglitter reward + records (bosses defeated, best times) shown on the main menu
- [ ] Mitachurl / Ruin Guard / Fatui Agent enemies (content pass)

## Milestone 5 — Hub and meta progression (v0.8) — QA 391/391 passed in Godot 4.7.2
- [x] Mondstadt hub scene (walk + dash, E to interact, Esc menu)
- [x] Statue of the Seven: 8 permanent upgrades with ranks and rising costs
- [x] Lisa's archives: unlock givers, artifacts, the Geo element
- [x] Katheryne's records board: lifetime stats + last 8 descents
- [x] Venti / Katheryne / Lisa / Amber dialogue with conditions; seen conversations saved
- [x] Interactive topic menus for the four hub NPCs: 5 topics each, unlocked by progress, return to the menu after each topic, Goodbye/Esc to leave; records, archives and training stay one choice away
- [x] 18 more conditional story talks and 17 more idle lines (first fall, victories, weapon and archive unlocks, Maguu Kenki, number of descents)
- [x] Amber → Training Arena
- [x] Domain Gate: weapon + element selection, begin descent
- [x] Hub evolves visually (lanterns, flowers, banners, golden gate, trophy, library glow)
- [x] Return to Mondstadt after victory, defeat or abandoning
- [x] Geo Traveler: Starfell Sword (construct) + Wake of Earth
- [x] Encounter chambers: Bennett, Furina, Nahida, Venti (2 choices each, 3 openings each, a reaction line after the choice)
- [x] Dialogue box with portraits, typewriter text, choices (up to 9, Esc to leave in the hub)
- [x] Autosave + backup save, corruption recovery, type-safe loading
- [x] Upgrades applied to every descent; Statue's Grace revive; Archon's Favor rarity luck; Dandelion Tea chamber heal
- [ ] More Traveler elements (Electro, Dendro, Hydro, Pyro)
- [ ] New room variants / enemy variants as unlocks

## Milestone 6 — Art integration (in progress) — engine prep QA 419/419 passed
- [x] Visual-only 8-direction picker (360° aim/movement → 8 pictures, anti-flicker)
- [x] Sprite renderer + strip/JSON metadata loader, procedural fallback
- [x] Per-frame hand anchors for separate weapon sprites; weapon behind/front flag
- [x] Hit-flash shader and separate character / front-effect layers
- [x] Debug switch F7: OFF / SPRITES / TEST (procedural is the default)
- [x] Aether Sprite Model Sheet v4 (S, SE, E, NE, N) — source artwork for the animated preview
- [x] Idle + Run style test (80 frames) — in game (F7 → SPRITES), with frame-specific weapon anchors
- [x] Aether 3D rig in Blender (no Mixamo): Idle + Run rendered from the v4 model in 5 directions, F8 swaps them in
- [x] Natural run legs: procedural legs with knee, planted stance and back kick; 3D Run re-rendered with IK (10 frames, 28 fps)
- [x] Drawn emblems for all blessing givers and Duo, 15 category badges, rarity frames on reward cards
- [x] Redrawn NPC portraits (eye colours, layered hair, one accessory each)
- [~] Weapon sprites + attachment validation (Phase C) — gold sword sprite, shoulder Run and floating carry verified. Remaining painted weapon sprites are pending.
- [~] Full animation set (Phase D) — four sword combo steps, charge hold and release, and sword dash. Other actions, portraits, and key art are pending.

## Pending (later milestones)
- [ ] Music, sprite art, balancing (M6)
