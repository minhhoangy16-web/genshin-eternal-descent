# Development Log

## 2026-12-13 — Claude: More natural leg motion for Aether

- Minh found the leg motion stiff. Both versions of the run were reworked.
- Procedural Aether (default view): each leg now has a thigh, a shin and a
  boot. The foot stays planted while the body passes over it, then kicks up
  behind and swings forward; the knee bends forward and the far leg is drawn a
  shade darker. Step rate went from 14 to 18 so the feet slide less.
- 3D model run (F7 → SPRITES, then F8): re-rendered with a planned foot path
  and two-bone IK instead of hand-set joint angles. 10 frames at 28 fps
  (was 8 at 12 fps, far too slow for the 360 px/s move speed), short flight
  phase, toe stays on the floor during stance, heel lifts before push-off.
- Icons and portraits stay as placeholders for now (Minh's call).
- QA: 448 passed, 0 failed, no script errors.

## 2026-12-13 — Claude: Aether 3D rig, UI icons and portraits

- Rigged the v4 Aether model directly in Blender with a script (24 bones including braid and cape), so the Mixamo step and its Adobe sign-in are no longer needed. Keyed an Idle and a Run cycle and rendered both in the five painted directions with a toon shader and outline: 80 frames in `assets/characters/aether/sheets_3d/`, same strip and JSON format as the painted strips, with per-frame hand anchors.
- In a debug build, F7 → SPRITES then F8 swaps the 3D Idle/Run strips in (label "SPRITES 3D"); F8 again goes back. The painted strips stay the default. Pipeline, blend file and an 8-direction preview GIF are in `assets/characters/aether/source/model3d/rig/`.
- New `Emblems` class: drawn emblems for the eight blessing givers and Duo (feather, geo crystal, flame, maple leaf, chili, raven, raindrop and blade, sprout, linked rings) replace the letter placeholders everywhere icons appear (doors, map, reward cards, shop, HUD). Fifteen category badges (Normal Attack, Dash, Reaction, Defense and so on) show on each reward card, coloured by element.
- Reward cards have a glow band, corner brackets and rarity gems (1 to 4).
- NPC portraits are redrawn: layered hair, anime-style eyes with each character's eye colour, collar and one accessory each (Venti's flowered cap, Lisa's witch hat, Amber's ribbon, Bennett's goggles, Furina's small top hat, Nahida's leaf clip and side tail, Zhongli's tassel, Katheryne's headpiece).
- New art gallery scene `scenes/tests/icon_gallery.tscn` (run with `-- --save` to write `docs/icon_gallery.png`).
- New QA checks for emblems, badges, portraits and the F8 3D strips. The full regression passed 448/448 (441 before) with no script errors or warnings.

## 2026-12-13 — Claude: Interactive NPC dialogue

- Venti, Katheryne, Lisa and Amber now have a topic menu. A pending story talk plays first and ends in the menu; with nothing pending, the NPC greets you and the menu opens right away. Each topic plays a short exchange in the same box and returns to the menu. Goodbye or Esc ends the talk.
- Station functions stay one choice away: "Show me the records", "Open the archives" and "Take me to the training grounds". The first meetings still open the records and archives directly, and Amber still offers training, as before.
- Topics use the same `when` conditions as talks. Conditions can now also check victories, chambers cleared, upgrade ranks, archive unlocks (by id, count or kind), real weapon unlocks, deaths and bosses maximums, and already-seen talks or topics. Asked topics are saved and new ones are marked "(new)". The menu shows at most four topics; asked ones make room when more are available.
- New content in `data/dialogue/hub.json`: 18 conditional talks (4 Venti, 5 Katheryne, 5 Lisa, 4 Amber), 17 idle lines and 20 topics (5 per NPC). All original talk ids and lines are unchanged.
- Encounter guests (Bennett, Furina, Nahida, Venti) have three openings each, picked with the run's rng, and say a short reaction above their heads after your choice. Choice ids and effects are unchanged.
- The dialogue box can continue with new lines without closing (`play()`), supports up to nine numbered choices stacked above the panel, and has an optional Esc choice (`cancel_id`).
- New QA section `_test_dialogue_topics()` (22 checks). The full regression passed 441/441 (419 before) with no script errors or warnings.

## 2026-11-22 — Codex: Sword charge hold, dash and transition polish

- Added 100 frames across ten one-shot strips for sword charge hold and sword dash. The held pose blends on aim changes and the dash uses a trailing sword with a shorter visual transition.
- Aligned blended gloves while keeping the ground line anchored. This reduces foot drift from translating the complete sprite during a pose transition.
- The focused QA passed 109/109 headless and 111/111 in OpenGL. Captured a complete run, four-hit combo and recovery, plus charge and dash stills under `assets/characters/aether/source/sprite_animation/`.
- The full default-timing Godot regression passed 419/419 in a headless copy with no errors or warnings.

## 2026-11-22 — Codex: Sword strike animation and transitions

- Added five one-shot sword actions with 16 frames in each of five source directions. Mirroring covers all eight directions. The visible glove moves with the arm and torso, and the sword grip and trails use the animated anchor.
- Aligns the two sprite poses at the hand during a 75 ms transition into and out of a sword strike. The procedural character also draws a moving elbow and wrist.
- Tuned wind-up and the lead leg's weight shift after reviewing the supplied sword gameplay clip. Godot sprite QA passed 81/81 headless and 83/83 in OpenGL. The full regression passed 419/419. Captured a real running, slash and recovery sequence in `assets/characters/aether/source/sprite_animation/sword_swing_in_game.png`.

## 2026-11-21 — Codex: Gold sword and carry poses

- Built an editable gold sword model in Blender and imported its transparent sprite. Added a distinct run pose with the sword arm up at the shoulder.
- When the room is empty, the equipped weapon floats behind the running player and eases back into the hand when the player stops. Actions use the original weapon state. Added a procedural shoulder arm alongside the painted pose.
- Asset QA passed 37/37 headless and 38/38 with a game capture. See `assets/characters/aether/source/weapon_model/README.md`.
- Full Godot regression passed 419/419. A default-clock diagnostic repeat also passed 419/419, with zero warnings and no recurrence of the first run's polygon triangulation errors.

## 2026-11-21 — Codex: Enhanced Aether Idle and Run in Godot

- Animated the project's Model Sheet v4 artwork using the approved Blender motion. Saved the original static PNG and JSON pairs as source assets.
- Exported 80 RGBA frames across the five underlying directions, with per-frame grips and consistent (128, 236) registration. Installed ten mipmapped sprite strips. The debug renderer uses the existing mirroring and F7 mode switch.
- Godot production-asset QA passed 24/24 headless and 25/25 in OpenGL Compatibility. Captured Idle and both Run facings with the actual sword attachment.
- Full Godot 4.7.2 regression passed 419/419 headless at default timing, with no warnings or errors.
- Pending visual approval of the cutout animation. Visible foot sliding can still occur at base movement speed. See `assets/characters/aether/source/sprite_animation/README.md` for the preview and build instructions.

## 2026-11-21 — Codex: Idle and Run pose references

- Built two editable Blender actions from the approved neutral rig. Idle is eight frames at 8 FPS, and Run is eight frames at 12 FPS. Rendered 80 transparent 256 × 256 PNGs in the five painted directions and made eight-direction previews with the three mirrored views.
- Preserved the orthographic 35° camera and projected ground pivot. Adjusted touchdown and aerial reach so the Run silhouette fits the approved frame in every direction.
- QA confirmed complete output, loop closure from key 9 to key 1, grounded Idle feet, two Run aerial keys, and transparent borders on all renders. Both actions passed validation after reopening the saved Blender file.
- Post-export Godot 4.7.2 regression passed 419/419 headless checks with the default clock, zero warnings and zero errors. An accelerated pass also passed 419/419 but logged an ObjectDB warning at shutdown. See the animation QA report for the run conditions.
- See `assets/characters/aether/source/pose_guide/animation/` for the files, commands, and QA. The reference loops are ready for review before paint-over.

## 2026-11-21 — Codex: Eight-direction neutral review sheet

- Updated the pose-guide script and contact sheet to match the supplied direction order E, SE, S, SW, W, NW, N, NE.
- Exported SW, W, and NW as horizontal flips of SE, E, and NE. Blender rerendered the five originals from the saved scene, and all five matched the existing PNGs at every RGBA pixel. All three new 256 × 256 RGBA guides passed exact mirror checks.
- Updated the pose-guide README, QA report, and Codex handoff. The neutral sheet is ready for review.

## 2026-11-21 — Codex: Blender Neutral Pose Guide

- Built a reusable neutral mannequin with an editable 16-bone armature. Blender 5.3.0 rendered S, SE, E, NE, and N on the CPU at 256 × 256 RGBA.
- Measured 5.500 heads in 3D. The fixed 35° orthographic camera places the ground pivot at (128, 236) in all five images. The silhouettes measure 213–224 px tall. The nearest sole reaches 3–13 px below the pivot depending on the view.
- Reopened the saved Blender file, tested the armature, and reproduced all six images at the visible-pixel level. The source files, contact sheet, README, and measurements are under `assets/characters/aether/source/pose_guide/`.
- Godot 4.7.2 passed 419/419 headless checks before and after the pose guide. The main scene launched, and an independent F7 input check loaded the five existing idle strips and restored procedural mode and hand placement after cycling through TEST.
- Pending owner approval of the neutral contact sheet before the Idle and Run pose pass. See `docs/CODEX_HANDOFF.md` for commands and scope.

## 2026-11-21 — Milestone 6: Sprite Model Sheet v4 replaces v3 (for review)

- Model Sheet v4 processed the same way: cut out, SE/E/NE mirrored to face right (the sheet draws them facing left), one scale (220 px), feet on (128, 236).
  - The game frames `aether_idle_<dir>.png` now show v4.
  - v3 and v4 originals are kept in `source/`.
- v4 fixes from v3:
  - Only 1 dangling ornament (braid tip).
  - 4 gems.
  - A higher camera angle, closer to the 35° target.
- Open points:
  - Proportions are now about 3.5–4 heads (more chibi than the approved 5.5).
  - The procedural sword looks long next to the smaller body.
  - Hand anchors are estimates.
- **QA: 419 / 419 passed, 0 errors.** In-game view of all 8 directions: `docs/qa_m6_sprite_directions.png`.

## 2026-11-21 — Milestone 6: Sprite Model Sheet v3 in the game (for review)

- Received Enhanced Aether Design Sheet v3 and Sprite Model Sheet v3 (S, SE, E, NE, N). Originals kept in `assets/characters/aether/source/` (a `.gdignore` file keeps Godot from importing them).
- The sheet's SE, E and NE views face left (they are really SW, W and NW). Because the design is now symmetric, they were mirrored to face right; the art was not changed.
- Cut out, background removed (straight alpha), one uniform scale (220 px tall), feet on (128, 236) in 256×256 frames: `assets/characters/aether/sheets/aether_idle_<dir>.png`.
  - Each has a JSON with an estimated hand position.
  - These are one-frame previews, not the final idle animation.
- New QA helper saves all 8 directions in game: `docs/qa_m6_sprite_directions.png`.
- **QA: 419 / 419 passed, 0 errors** (a first run hit a GDScript type-inference error in the new helper; fixed).
- Open review points:
  - 3 dangling ornaments instead of 2.
  - About 6 gems instead of 4–5.
  - Camera is closer to eye level than 35°.
  - Proportions about 4.5–5 heads.
  - Hand anchors are estimates.

## 2026-11-21 — Milestone 6: engine preparation for sprite art (Aether)

**Approved art direction:** Enhanced Aether (Design Sheet v2 with corrections), 5.5-head gameplay sprites, 8 directions (5 painted + 3 mirrored), 256×256 frames, feet anchored at (128, 236), about 110 world px tall. Weapons are separate sprites; no element glow on the body. See the "Aether — Production Plan v2" doc.

**Built (visual only; all behind a debug switch, procedural Aether stays the default)**
- `scripts/player/direction8.gd`: picks 1 of 8 picture directions from the 360° aim, dash or movement vector, with a 6° anti-flicker band. W, NW and SW reuse the mirrored E, NE and SE strips.
- `scripts/player/aether_sprite.gd`: sprite renderer with the same entry point as `AetherArt.draw_body`.
  - Loads `assets/characters/aether/sheets/aether_<anim>_<dir>.png` plus `.json` (fps, loop, anchor, per-frame hand, grip angle, weapon behind, impact).
  - Missing animation → idle; missing files → procedural Aether.
- `scripts/player/aether_visual_layer.gd`: child layers. Order: shadow/charge ring → character (hit-flash shader) → trails.
- `scripts/combat/weapons/weapon_sprites.gd`: optional weapon PNGs from `assets/weapons/`, grip placed on the painted hand.
- `shaders/hit_flash.gdshader`: white hit flash for textures.
- `player.gd`: picture direction + animation clock (run speed follows movement speed). Drawing is split into `_draw_character` / `_draw_front_fx`, called in the same order as before when the switch is OFF.
- `afterimage.gd` and `weapon_art.gd`: one-line hooks for sprite mode.

**Debug switch:** F7 (debug builds only) cycles OFF → SPRITES (real art, falls back when none) → TEST (in-memory magenta TEST frames labelled "SPRITE TEST", never saved to disk) → OFF.

**Not changed:** movement, combat, damage, hitboxes (`weapon.hand_pos` is draw-only), weapon behaviour, stats, save system, `player.tscn`, `aether_art.gd`, HUD, menu, `project.godot`.

**QA (Godot 4.7.2): 419 / 419 passed, 0 errors, 0 warnings.** That is the 391 existing tests plus 28 new visual-system tests: direction mapping and hysteresis, mirroring, JSON loading and validation, frame timing, fallbacks, hand-anchor maths, weapon layering, hit-flash shader, afterimages, switching back OFF.
- Snapshots: `docs/qa_m6_sprite_test_run_e.png`, `qa_m6_sprite_test_idle_n.png`, `qa_m6_procedural_restored.png`.
- Fixed during QA: one new test pressed dash through `Input.action_press`, which the player does not listen to (it buffers real input events). It now uses the input buffer like the existing dash test. This was a test bug, not a game bug.

**Known limits**
- No production art yet; SPRITES mode currently shows the procedural Aether.
- Painted bow has no animated string yet (Phase C).
- Mipmaps for imported sheets must be enabled in the import settings when the first real strips arrive.

**Next:** Aether Sprite Model Sheet v3 (S, SE, E, NE, N; static pose), see `docs/AETHER_ART_GUIDE.md`. Idle/Run production only after its approval.

## 2026-11-21 — Milestone 5: Mondstadt hub and meta progression (v0.8)

**Built**
- **Mondstadt hub** (`scenes/hub/hub.tscn`, `scripts/hub/`): a walkable plaza (walk and dash; no attacks) with houses, a windmill, a fountain, lanterns and flowers. Press E near:
  - Statue of the Seven: permanent upgrades.
  - Domain Gate: choose weapon + Traveler element, then begin a descent.
  - Venti: story and hints.
  - Katheryne: records board.
  - Lisa: archives (unlocks).
  - Amber: training grounds.
- **The hub evolves** with progress:
  - One lantern lights up per descent started (up to 6).
  - Cecilia flowers bloom for every upgrade rank.
  - Knights' banners appear and the Domain Gate turns golden after Maguu Kenki falls; his mask hangs on the guild board.
  - Lisa's corner glows once you own an unlock.
- **Complete loop:** main menu (Start Journey / Continue), then Mondstadt, then a descent, then the Victory or Game Over summary, then "Return to Mondstadt". Abandoning a descent also goes through the summary and keeps the Starglitter earned.
- **Permanent upgrades** (`scripts/meta/meta_db.gd`, Statue of the Seven), each with rising costs:
  - Vitality (+10 Max HP ×5)
  - Might (+5% ATK ×5)
  - Windborne Steps (−8% dash cooldown ×3)
  - Guild Stipend (+30 starting Mora ×4)
  - Dandelion Tea (heal 4% after each chamber ×3)
  - Elemental Insight (+8% reaction damage ×3)
  - Archon's Favor (better blessing rarity ×2)
  - Statue's Grace (rise again once at 50% HP)
- **Unlockable content** (Lisa's archives):
  - The 4 newer blessing givers (Xiangling, Fischl, Xingqiu, Nahida).
  - The 5 newer artifact sets.
  - The Geo element.
  - Locked givers and artifacts never appear in a descent. Venti, Zhongli, Bennett and Kazuha plus 8 artifacts are available from the start.
- **Geo Traveler** (new element, chosen at the Domain Gate; unlocked by defeating Maguu Kenki or in the archives):
  - Starfell Sword: a meteor hits where you aim and leaves a solid stone construct for 8 s.
  - Wake of Earth: 4 rock shockwaves; it also shatters constructs for bonus damage.
  - Geo on elemental auras means Crystallize shields.
- **NPC encounters during descents:** one "Encounter" chamber at chamber 3 (map icon: a pink speech bubble), with two choices each:
  - Bennett: risky shortcut — lose 25% HP for an Epic+ blessing.
  - Furina: wager — double or halve your Mora.
  - Nahida: +15% reaction damage, or a Rare+ blessing.
  - Venti: heal 35%, or a Rare+ Venti blessing.
- **Dialogue system** (`scripts/ui/dialogue_box.gd`):
  - Portrait, name, typewriter text over several lines, and reply choices (keys 1/2).
  - Hub conversations live in `data/dialogue/hub.json` with conditions (first visit, after a fall, after the boss, unlocks), so the story advances as you play. Seen conversations are saved.
- **Save system:**
  - Autosaves after every change to `user://progress.cfg`. The previous good save is kept as `progress_backup.cfg`.
  - A corrupted save is recovered from the backup.
  - Wrong value types are ignored and ranks are clamped. Missing files start fresh.
  - Saved: upgrades, unlocks, element, dialogue, run history (last 8), deaths, total kills and Starglitter spent.
- **Records board:** lifetime statistics plus the last 8 descents (outcome, weapon, element, chambers, time, kills).

**QA (Godot 4.7.2):**
- **Run 1 crashed in an older save test**, and it was a real bug: the new loader only refreshed fields that were already in memory, so a partial or old save could miss fields. **Fixed:** loading now always starts from the full set of default fields.
- **Run 2: 390 / 391.** The backup was never used because a file full of garbage still "opened" as a save, plus one warning (a variable named `tr`). **Fixed:** a save now counts only if it really contains progress data; the variable was renamed.
- **Final run: 391 / 391, 0 errors, 0 warnings** (63 new Milestone 5 checks).
- Visually checked: hub (`docs/qa_hub.png`), Venti dialogue (`qa_hub_dialogue.png`), Statue upgrades (`qa_upgrades.png`), evolved plaza (`qa_hub_evolved.png`), Venti encounter in a descent (`qa_event.png`), Geo Traveler (`qa_geo.png`).

**Note:** QA runs on a clean save and restores your real save afterwards (now also writing the backup copy).

## 2026-11-21 — Milestone 4: Maguu Kenki and the complete run (v0.7)

**Built**
- **Maguu Kenki** (`scripts/enemies/maguu_kenki.gd`): the boss of chamber 9, in his own arena, Kenki's Shrine. He has 2600 HP and three phases at 100%, 66% and 33%.
  - **Phase 1:**
    - Kenki Combo: 3 slashes, each shown by a red wedge first.
    - Gale Dash: a line telegraph, then a dash along it.
    - Wind Burst: an area attack around him.
  - **Phase 2:** faster, plus two new attacks:
    - Frost Crescents: a fan of Cryo projectiles. Cryo hits chill (slow) the Traveler.
    - Shadow Clones: two clones that dash through your position after a line telegraph.
    - He also chains Gale Dash straight into a Kenki Combo.
  - **Phase 3:**
    - Frostfall: Cryo strikes rain around you and leave frost patches.
    - Kenki's Judgment: he leaps to the centre and charges for 2.3 s. Everything except a safe ring around him gets hit. While charging he is VULNERABLE (+30% damage). Phase 3 opens with this move, then it returns every 5th attack.
  - **Phase changes:** damage can't skip a phase. He is immune for 1.8 s and knocks you back.
  - **Poise bar:** hits wear it down; reactions and heavy hits wear it much faster. When it breaks he is stunned for 3.5 s and takes +30% damage.
  - **Elemental play:** he resists Frozen (60% shorter). The arena has two Hydro puddles, and his own frost patches can be Swirled for reactions.
- **Boss HUD:** a large health bar with phase marks and colours, a poise bar, and phase / IMMUNE / VULNERABLE / POISE BROKEN labels. Phase banners appear on each change.
- **Complete run:** start the game, 8 chambers, then Maguu Kenki in chamber 9, then the Victory screen. Dying at any point leads to the Game Over screen.
- **Victory / Game Over screen** (`scripts/ui/run_summary.gd`):
  - Statistics: weapon, time, chambers, kills, damage dealt and taken, highest hit, Mora earned, reactions and top 3 reactions, boss fight time.
  - The full build list, coloured by rarity.
  - Game Over names who defeated you and in which chamber.
- **Rewards and records:**
  - Starglitter (kept forever, to be spent in the hub in Milestone 5): victory gives 100 + 10 per chamber + Mora/10; defeat gives a smaller amount.
  - Saved records: bosses defeated, best boss time, best clear time ("NEW BEST TIME!").
  - The main menu shows Starglitter, descents completed and boss defeats.
- **Fixes found during QA:** Frost Crescents and Abyss Mage fireballs flew above the Traveler's hitbox when fired level with you; they now aim at the body. "Damage taken" now counts only HP actually lost.

**QA (Godot 4.7.2):** first run 327 / 328. The one failure was a real bug (Frost Crescents could never hit); it was fixed, together with the same Abyss Mage aiming issue. Final run: **328 / 328, 0 errors, 0 warnings**. Visually checked: boss fight with the finisher telegraph and boss bar (`docs/qa_boss_finisher.png`), Victory screen (`docs/qa_victory_screen.png`), Game Over screen (`docs/qa_game_over.png`), main menu records line.

## 2026-11-21 — Milestone 3: Elemental combat (v0.6)

**Built**
- **All 12 reactions with their own tactical effect** (`scripts/combat/reactions.gd`):
  - Vaporize / Melt: ×2 or ×1.5 depending on which element hits second, with a coloured burst.
  - Overloaded: explosion with heavy knockback.
  - Superconduct: Cryo burst; enemies take +40% physical damage for 8 s.
  - Electro-Charged: 4 shocks that jump to nearby Wet enemies.
  - Frozen: the enemy can't move or attack; heavy hits (charged attacks, Claymore) Shatter it for bonus damage. Frozen enemies carry Cryo, so Swirl spreads the cold.
  - Burning: Pyro damage over time.
  - Bloom: a Dendro Core that bursts after 5 s. Electro nearby turns it into a homing seed (Hyperbloom); Pyro nearby makes a big explosion (Burgeon).
  - Crystallize: a crystal shard you walk over for a shield.
  - Swirl: unchanged; now also scales with reaction blessings.
- **Enemy status visuals**: ice block, flames, electric sparks, shred mark; a reaction name pops up for each reaction.
- **Elemental enemies**: 5 Slimes (Pyro, Hydro, Electro, Cryo, Dendro) with a telegraphed leap slam. They always carry their element and leave an elemental puddle when they die. Abyss Mage now comes in Pyro, Hydro, Cryo and Electro; each shield is immune to its own element and weak to its counter-element.
- **Room hazards** (`scripts/rooms/hazard.gd`): Hydro puddle, Pyro embers (light burn), Cryo frost (slows you), Electro static, Dendro grass, a Pyro vent and an Electro pylon (both erupt after a clear warning). Palm Vortex and Gust Surge absorb the element of the hazard they pass over.
- **Chambers have an elemental theme**: shown as a gem on the map. Slimes and mages use that element; hazards use one that reacts with it. Hazards grow from 1 to 3 per chamber with depth.
- **4 new blessing givers** (6 blessings each):
  - Xiangling (Pyro): Guoba companion, Pyro infusions, Vaporize/Melt/Overloaded bonuses.
  - Fischl (Electro): Oz companion, dash lightning, Electro on crits.
  - Xingqiu (Hydro): Rain Screen orbiting swords, Hydro infusions, Frozen bonus.
  - Nahida (Dendro): Dendro infusions, Bloom and Burning bonuses, Dendro dash.
- **Other new rewards**: Zhongli Geo blessings for Crystallize, Venti and Kazuha reaction blessings, 5 new Duo blessings and 5 new artifacts (Crimson Witch, Thundering Fury, Heart of Depth, Deepwood, Archaic Petra).
- **Systems**:
  - Infusion blessings: keys such as `pyro_charged` and `electro_crit` add an extra elemental hit, with a short cooldown per enemy.
  - Element damage bonuses: `<element>_dmg`.
  - Per-reaction bonuses: `rx_<reaction>`, plus `reaction_dmg` for all reactions.
  - The run summary counts reactions and names your favourite.

**QA (Godot 4.7.2):** 293 / 293 passed on the first run (58 new elemental checks covering every reaction, infusions, companions, dash blessings, slimes, mage variants, every hazard type, chamber themes). The run showed 2 GDScript warnings (an unused variable, a parameter name); both were fixed and the re-run was clean: **293 / 293, 0 errors, 0 warnings**. Visually checked: reaction showcase snapshot (`docs/qa_reactions.png`), an Electro chamber (`docs/qa_elemental_chamber.png`), and the map with element gems and the new givers in the real game.

## 2026-11-21 — Milestone 2: Roguelite descent (v0.5)

**Built**
- **Descent map** (`scripts/roguelite/run_state.gd`): 9 chambers per run, branching graph (1-3-3-3-3-3-3-2-1), every chamber reachable, no dead ends. Fixed beats: rest at chamber 4, an elite at chamber 5, Marjorie's shop at chamber 6, an elite or treasure at chamber 7, a rest or shop at chamber 8, the Guardian at chamber 9.
- **Chambers** (`scripts/rooms/run_room.gd`): 6 room templates (Ruins Court, Long Hall, Cross Shrine, Broken Terrace, Wind Garden, Sanctuary) with their own size, pillars and floor tint. Waves grow with depth; enemies get tougher with depth; elites have 1.7× HP, 1.25× damage, a gold ring and give 2× Mora. The Guardian chamber has 3 waves.
- **Doors**: exits on the top wall stay sealed until the reward is claimed; each door shows the next chamber's reward icon; E to enter (fade transition). HP, energy, Mora and blessings carry over.
- **Rewards**: each door promises a reward. Blessing / refinement / artifact → reward screen with 3 cards (keys 1/2/3); Mora and Max HP are instant.
- **Blessings** (`data/blessings/boons.json`, `scripts/roguelite/boon_db.gd`): 4 givers × 6 (Venti, Zhongli, Bennett, Kazuha) + 2 Duo blessings, 4 rarities (Common/Rare/Epic/Legendary, 60/28/10/2; elites give at least Rare). Each effect is data: a modifier key or a stat change. Owned blessings are never offered again.
- **Weapon refinements** (Weapon Milestone E, part 1): 4 per weapon, offered only for the equipped weapon (e.g. Triple Edge, Lightning Flurry, Piercing/Splitting arrows, Chain Spell).
- **Artifacts**: 8 sets (Viridescent, Gladiator, Noblesse, Emblem, Blizzard, Wanderer, Millelith, Berserker) from treasure vaults and the shop.
- **Rest chambers**: Statue of the Seven heals 40% Max HP. **Shop**: Marjorie sells Sweet Madame (heal), Hash Brown (+Max HP), an Artifact Box and a blessing; purchases need a confirm click.
- **Map screen**: Tab / M shows the whole path, the route taken, the current chamber and reachable exits, with a legend.
- **HUD**: Mora counter, owned blessing icons, shield bar, interaction prompt. **Run summary** on death or victory (chambers, time, kills, blessings, Mora).
- **Combat hooks** for blessings: damage bonuses by attack type, shields, kill-heal, dash gust, wind echo, crit echo, low-HP and shielded bonuses, larger vortex, burst heal, Swirl buff and larger Swirl.
- **Unlock rules changed**: Claymore = clear 5 chambers in descents (total); Polearm = complete a descent (defeat the Guardian). The Training Arena (main menu) is kept for practice and no longer unlocks weapons.

**QA (Godot 4.7.2):** first run 234/235 — the one failure was a too-strict test (a training kill can still unlock the Bow by its own kill rule); the test was narrowed. Final run **235 / 235 passed, 0 errors, 0 warnings** (78 new Milestone 2 checks: map over 60 seeds, blessing data, every hook, full chamber flow, doors, map, shop, rest, treasure, elite, guardian victory, death). Visually checked: main menu, Chamber 1, map screen, defeat summary; snapshots of the reward cards, shop and "Choose your path" banner are saved to `docs/qa_*.png`.

## 2026-11-21 — Weapon Milestone D: Catalyst (v0.4)

**Built**
- `catalyst_behavior.gd` + `data/weapons/catalyst.tres`. All 5 weapons are now playable.
- Normal attack: 4-step chant of homing elemental orbs (single, single, twin, large bursting orb). Every hit applies the Traveler's element; +20% elemental damage (`elemental_damage_bonus`, new WeaponData field).
- Charged attack: hold to grow an elemental field at the cursor (90 → 140 px radius, up to 520 px away); release to detonate — area damage that pulls enemies to the centre.
- Signature "Attunement": when an orb Swirls Pyro/Hydro/Electro/Cryo, orbs and fields add a hit of that element for 6 s (orb colour changes).
- Projectiles: homing, reaction source passing, extra elemental hit, orb visuals.
- Unlock you can earn now: trigger 15 Swirls (saved, progress on the card). New `GameState.weapon_unlocked` signal shows the banner mid-run.

**QA (Godot 4.7.2):** 157 / 157 passed on the first run (19 new Catalyst checks), 0 errors, 0 warnings. Visually checked: weapon select (Catalyst card + progress) and the charging field in a real run.

## 2026-11-21 — Weapon Milestone C: Bow (v0.3)

**Built**
- `bow_behavior.gd` + `data/weapons/bow.tres`.
- Normal attack: 4-step volley (single, single, double, triple fan); Aether keeps 55–65% move speed while shooting; small recoil.
- Mouse aiming with light aim-assist (arrows bend to an enemy within ~12° of the cursor, up to 950 px).
- Charged (aimed) shot with 3 levels shown by a dashed aim line + 3 pips above Aether: Lv0 quick shot, Lv1 gold power shot (pierces 3), Lv2 elemental arrow (Traveler's element, pierces 5, bursts in a 95 px explosion on every hit → Swirl from range).
- Player projectile system extended: arrows, charge levels, on-hit explosions, hitstop.
- Bow unlock you can earn now: defeat 10 Hilichurl Shooters (saved across runs, progress shown on the weapon card, banner when unlocked).
- Fix: the weapon select panel covered the menu title — title now hides while the panel is open.

**QA (Godot 4.7.2):** 138 / 138 passed on the first run (24 new Bow checks), 0 errors, 0 warnings. Weapon select screen checked visually.

**Not yet verified by eye:** the Bow charge aim-line visuals during a real fight (enemies interrupted the screenshot attempt) — covered by automated checks only.

## 2026-11-21 — Weapons update A+B (v0.2)

Design update received: PART 10 replaced with a Hades-style multi-weapon system (see DESIGN_PLAN §6b).

**Built**
- Weapon architecture: `WeaponData` resources + `WeaponBehavior` attack components; player controller refactored to delegate all attacks to the equipped weapon.
- Sword migrated to the new system (+ new charged forward crescent slash and wind blades).
- Claymore: heavy 4-hit combo, super armor, 1.75× shield damage, hold-to-spin charged attack ending in an elemental shockwave slam.
- Polearm: fast 5-hit combo with an elemental 3-hit flurry, invulnerable piercing lunge + wind lance.
- Player projectile system (wind blades, wind lances) — foundation for Bow/Catalyst.
- Weapon select screen (main menu → New Run): all 5 weapons shown, locked ones with requirements, stat ratings, descriptions.
- Saved progression (user://progress.cfg): weapon unlocks, clear count, best time, last selected weapon; corrupted file handled.
- Unlock notifications on victory; HUD shows the equipped weapon.
- QA suite extended with ~40 weapon/unlock checks.

**QA (Godot 4.7.2, 00:49)**
- Run 1: 112/113 — only failure was the test itself (the new "weapon unlocked" banner delays the Victory screen by 2.6 s; the test now waits for it and also checks the unlock announcement).
- Run 2: **114 / 114 passed, 0 errors, 0 warnings.**
- Not visually checked yet: the weapon select screen layout (a launcher window covered the screen centre during testing).

**Pending**
- Human playtest of weapon feel and balance.

## 2026-11-21 — Milestone 1 QA pass (v0.1.1)

**How it was tested**
- Opened the project in Godot 4.7.2 on the creative director's PC (project auto-upgraded from 4.3 format).
- Ran the game manually: main menu, settings panel, New Run, arena, defeat screen — all load and display correctly.
- Built an automated QA suite (`scenes/tests/qa_runner.tscn`, run with F6). It drives every Milestone 1 mechanic in code and writes `docs/QA_REPORT.txt`.
- **Result: 66 / 66 checks passed. 0 script errors, 0 warnings in the editor.**

**Bugs found and fixed**
| # | Severity | Issue | Fix |
|---|---|---|---|
| 1 | High (balance) | All 4 Hilichurls could attack at once; an idle Traveler died in ~15 s. | Hades-style attack slots: max 2 enemies wind up/attack simultaneously (`MAX_ATTACKERS`). Verified by QA. |
| 2 | Low | 3 GDScript warnings (unused `_strafe_t` in base class, 2× integer division). | Fixed. |
| 3 | Low (visual) | Dark panel behind the main menu had a hard vertical edge. | Replaced with a soft gradient fade. |
| 4 | Infra | Godot was scanning its own .exe folder inside the project. | Added `.gdignore` to that folder. |

**Test hooks added (no gameplay change)**
- `player.aim_override` (aim without a mouse) and `arena.auto_start` (disable waves) — used only by the QA scene.

**Still unverified / limits**
- "Feel" (responsiveness, difficulty) needs a human playtest — automated tests check behaviour, not fun.
- Main-menu gradient fix was not visually re-checked.

## 2026-11-20 — Milestone 1 build (v0.1)

**Done**
- Wrote the design plan, risk list and roadmap (`docs/DESIGN_PLAN.md`).
- Created the Godot 4 project (GL Compatibility renderer for broad PC support, 1920×1080 base resolution, opens at 1600×900).
- Built every Milestone 1 system (see `docs/FEATURES.md`).
- Static review pass: explicit types where Godot can't infer them, no hard-coded node paths (scenes build their children in code), all scene/script/resource paths cross-checked.

**Not yet verified (no Godot in the build environment)**
- The project has not been opened in the Godot editor yet. First playtest = first real run.
- Balance numbers (HP, damage, cooldowns) are first guesses.

**Decisions**
- Hits use distance + angle checks against the "enemies" group instead of temporary Area2D nodes: instant, frame-perfect and immune to the one-frame delay of Area2D overlap detection.
- Inputs are buffered from `_unhandled_input` so hitstop (time slowdown) never eats a button press.
- Enemies are interrupted (staggered) by heavier hits, then get 0.8 s of stagger immunity so they can't be stun-locked forever — keeps them threatening.

**Next**
- Fix anything reported from the first playtest.
- Then Milestone 2: rooms, door choice, rewards, blessings.
