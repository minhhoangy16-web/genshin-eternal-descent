# Codex handoff

## 2026-11-22 — Sword charge hold and dash

- `assets/characters/aether/sheets/aether_sword_{charge_hold,dash}_*` adds ten one-shot strips. `build_sprites.py --sword-ready-only` reproduces the 100 new frames and grips.
- `player.gd` routes Sword to the new poses and interpolates direction changes while charging. The dash blade trails the travel direction. `aether_art.gd` supplies the procedural grip and `aether_sprite.gd` anchors the ground line during blends.
- `aether_sprite_assets_qa.gd` now verifies swing-to-dash cancellation in all eight directions and the full buffered combo. QA passed 109/109 headless and 111/111 in OpenGL. The sprite animation folder holds the in-game APNG and charge/dash stills.
- Full regression passed 419/419 at normal timing in a temporary headless copy, with no errors or warnings.

## 2026-11-22 — Sword strike animation and transitions

- `assets/characters/aether/sheets/aether_{slash_a,slash_b,thrust,overhead,charge_release}_*` adds 25 one-shot strips and frame-specific grips. `build_sprites.py --attacks-only` generates them from staged arm, torso, and leg motions using the existing artwork.
- `player.gd` selects the sword clip from the combat state and combo index. `aether_sprite.gd` samples normalized strike time, while the player interpolates the grip and blade angle when leaving or entering the strike. `aether_art.gd` draws the moving arm for procedural mode.
- `aether_sprite_assets_qa.gd` verifies the assets, recovery and grip in both render modes. QA passed 81/81 headless and 83/83 in OpenGL, with 419/419 in the full game regression. The sprite animation folder contains the captured sequence and stills.

## 2026-11-21 — Gold sword and carry animation

- `assets/characters/aether/source/weapon_model/` contains the editable sword, Blender export script, game capture, and rebuild notes. `assets/weapons/sword.png` is the live 192 × 64 sprite. The existing weapon loader's (24, 32) grip matches the render.
- `assets/characters/aether/sheets/aether_run_shoulder_*` contains five strips, JSON anchors, and import settings. The sprite build script uses the approved Run action and a bent sword arm. The existing mirroring supplies the other three views.
- `scripts/player/player.gd` chooses carry presentation from movement and local enemies. After the last enemy leaves, any equipped weapon floats while running. The model bobs and eases in and out. `aether_art.gd` supports the shoulder arm in procedural mode and `aether_sprite.gd` loads the extra Run pose.
- `scripts/combat/weapons/weapon_art.gd` and `weapon_sprites.gd` load the new sword and draw its charging glow. The carry pose is calculated from combat state, movement, and enemy presence for presentation.
- `scripts/tests/aether_sprite_assets_qa.gd` now covers the additional art and state transitions. Tested 37/37 headless and 38/38 with a live OpenGL viewport capture. See the [weapon model notes](../assets/characters/aether/source/weapon_model/README.md) for the test coverage and reproduction command.
- The full game suite passed 419/419 in a disposable headless copy. A default-clock diagnostic repeat also passed 419/419 and did not reproduce the first run's three polygon triangulation errors.

## 2026-11-21 — Enhanced Aether sprite preview in Godot

The project's painted Model Sheet v4 asset now animates in SPRITES mode. The offline builder maps the approved Idle and Run pose data onto the artwork. It preserves the painted head and costume features and uses articulated cutouts for the larger Run motions. The static art and metadata are archived in `assets/characters/aether/source/sprite_animation/rest/`.

| Changed files | Purpose |
| --- | --- |
| `assets/characters/aether/sheets/aether_idle_*` and `aether_run_*` | Ten 2048 × 256 RGBA strips, matching frame JSON, and mipmap import settings |
| `assets/characters/aether/source/sprite_animation/build_sprites.py` | Offline sprite authoring and export from the saved Blender actions |
| `assets/characters/aether/source/sprite_animation/aether_*preview*.png` | Readable previews, including a capture from the live OpenGL game viewport |
| `assets/characters/aether/source/sprite_animation/README.md` | Build, viewport QA, and review instructions |
| `scripts/tests/aether_sprite_assets_qa.gd` and its UID, `scenes/tests/aether_sprite_assets_qa.tscn` | Validate actual production assets and simulate F7 and movement |
| `docs/DEVLOG.md`, `docs/FEATURES.md`, `docs/AETHER_ART_GUIDE.md`, `docs/CODEX_HANDOFF.md` | Track the completed milestone |

Asset QA passed 24/24 in headless Godot and 25/25 with the graphical capture. East Run used the frame's grip, west Run mirrored it, and releasing movement restored Idle. F7 returned to procedural rendering. The full regression passed 419/419 in a headless copy at default timing, with no warnings or errors. See the [sprite animation README](../assets/characters/aether/source/sprite_animation/README.md) to reproduce the outputs. Pending review covers Run stride, cutout seams in deep bends, and the next weapon artwork phase.

## 2026-11-21 — Idle and Run pose references

After the owner approved the neutral sheet, Codex authored a subtle Idle cycle and an in-place Run cycle in a separate editable Blender file. The cycles use the approved camera and ground marker and export 80 individual transparent pose references across the five painted directions. The eight-direction previews show the three additional mirrored views.

| File or folder under `assets/characters/aether/source/pose_guide/animation/` | Purpose |
| --- | --- |
| `aether_idle_run_pose_guide.blend` | Editable Idle and Run actions |
| `aether_pose_animation_blender.py` | Action generation, export, framing and foot checks |
| `frames/` | 40 Idle and 40 Run source PNGs, grouped by direction |
| `idle_8_directions.png`, `run_8_directions.png` | Looping previews at 8 and 12 FPS |
| `idle_side_frames.png`, `run_side_frames.png` | East-facing pose sequences for review |
| `README.md`, `QA.md` | Reproduction commands, timing, and QA results |

Blender exported and reopened the file successfully. Both loops close on key 9, while the renderer samples keys 1–8. Idle keeps both feet grounded. Run has two aerial keys and alternating left/right contacts. All 80 renders passed framing and RGBA validation.

Post-export Godot regression passed 419/419 checks in a temporary headless copy at default timing, with zero warnings and errors. An accelerated run passed the same checks with an ObjectDB warning at shutdown. The default run did not reproduce it.

Use the [animation README](../assets/characters/aether/source/pose_guide/animation/README.md) to reproduce or revise the actions. Review the two loops for timing, arm swing, and stride before using these guides for the Aether paint-over pass. After paint-over, prepare strip and hand-anchor metadata for Godot and validate movement speed against the visible stride.

## 2026-11-21 — Eight-direction review sheet

The pose guide script now writes eight transparent images and presents them in the supplied order E, SE, S, SW, W, NW, N, NE. The new files are `guide_SW.png`, `guide_W.png`, and `guide_NW.png`. They are horizontal flips of SE, E, and NE. The script and contact sheet were updated alongside the [README](../assets/characters/aether/source/pose_guide/README.md) and [QA report](../assets/characters/aether/source/pose_guide/QA.md).

The render command below produces all eight directions. Blender reopened the same neutral scene. The five originals matched the rerender pixel for pixel, and the three new PNGs matched the expected flips in RGBA. The contact sheet was checked visually. This follow-up covered the pose guide export, so the Godot regression results below refer to the initial delivery. Idle and Run production remains pending owner approval.

## 2026-11-21 — Blender neutral pose guide

Codex built and rendered a neutral mannequin for the five painted directions. The editable Blender file contains a 16-bone armature, a fixed orthographic camera at 35°, and a turntable that rotates the mannequin around the ground pivot. The mannequin uses rigid parts and simple front/back markers to make the silhouette and direction easy to read. Blender 5.3.0 at `D:\blender\blender.exe` rendered on the CPU. This workspace has no Git metadata.

| File | Purpose |
| --- | --- |
| `assets/characters/aether/source/pose_guide/aether_pose_guide.blend` | Editable mannequin, rig, camera, and lighting |
| `assets/characters/aether/source/pose_guide/aether_pose_guide_blender.py` | Generates a fresh neutral scene or renders a saved pose |
| `assets/characters/aether/source/pose_guide/guide_{S,SE,E,NE,N}.png` | Five raw transparent references for paint-over |
| `assets/characters/aether/source/pose_guide/aether_pose_guide_contact_sheet.png` | Approval sheet with ground-pivot guides |
| `assets/characters/aether/source/pose_guide/README.md` | Windows commands and instructions for editing the rig |
| `assets/characters/aether/source/pose_guide/QA.md` | Blender measurements and known limitations |
| `docs/DEVLOG.md` | Prepended the Codex entry to the project log |
| `docs/CODEX_HANDOFF.md` | This handoff |

The art guide's older GLB workflow remains a historical reference. For this pipeline, use [the pose guide README](../assets/characters/aether/source/pose_guide/README.md). The parent `source/.gdignore` already excludes the files from Godot imports.

### Reproduce

From the project root in PowerShell, build a fresh guide in a separate folder.

```powershell
& 'D:\blender\blender.exe' --background --factory-startup --threads 4 --python-exit-code 1 --python '.\assets\characters\aether\source\pose_guide\aether_pose_guide_blender.py' -- --output (Join-Path $env:TEMP 'aether-pose-preview')
```

For versioned pose edits, the README includes the command for re-rendering an existing `.blend`.

### Validation

- Blender generated five 256 × 256 transparent RGBA PNGs. A second render from the saved file matched the visible pixel values and alpha of all five guides and the contact sheet. The measured ratio is 5.500 heads. Both soles reach ground level and the rig moved the hand in a pose check.
- All views share the (128, 236) projected ground pivot and the same camera scale. Silhouette heights are 213–224 px. The closest sole reaches 3–13 px below the pivot as the model turns.
- Godot 4.7.2 passed 419/419 checks before and after the change, with no warning or error lines. The main scene launched in the post-change smoke test. A headless F7 input test loaded five existing idle strips, cycled through the built-in test mode, and restored procedural mode and hand placement.
- The Godot checks used scratch copies with isolated save paths. In the copied suite, screenshot waits are bypassed in headless mode and the runner exits after reporting. The original suite and its historical report remain in the project.

### Owner approval

Review [the neutral contact sheet](../assets/characters/aether/source/pose_guide/aether_pose_guide_contact_sheet.png) for the stance, body proportions, and readability across directions. Once approved, use the same `.blend` framing to prepare Idle and Run references. For animation, check seams where rigid parts bend and monitor the ground pivot on both planted and airborne frames. Idle and Run production is pending.
