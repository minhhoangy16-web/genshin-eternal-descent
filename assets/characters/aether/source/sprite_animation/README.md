# Enhanced Aether Idle and Run sprites

This pass animates the project's supplied Model Sheet v4 artwork using the approved Blender poses. Idle preserves the full painted silhouette and adds the guide's breathing and weight shift. Run separates the artwork into a head, coat, arms and legs, then reposes those layers using the projected rig joints. The original five PNGs and their metadata are archived byte for byte in `rest/`.

## Preview in Godot

Open the game in a Godot debug build, enter Amber's Training Arena, and press **F7** once from the default rendering mode to show **SPRITES**. Move in the eight directions and release movement to return to Idle. F7 cycles to **TEST** and then to the default procedural body.

| Clip | Source directions | Frames per strip | Rate |
| --- | --- | ---: | ---: |
| Idle | S, SE, E, NE, N | 8 | 8 FPS |
| Run | S, SE, E, NE, N | 8 | 12 FPS |
| Run with sword at shoulder | S, SE, E, NE, N | 8 | 12 FPS |

Godot reflects SE, E, and NE for SW, W, and NW. The renderer loads the fifteen locomotion strips and their per-frame hand coordinates from `assets/characters/aether/sheets/`. Each frame is 256 × 256 RGBA with a shared origin of (128, 236). Weapon graphics are drawn separately by the weapon renderer. The animated PNGs and three-panel capture in this folder show the original Idle and Run previews. See the [gold sword and carry notes](../weapon_model/README.md) for those poses and their game capture.

## Rebuild in PowerShell

Run from the project root. The generator writes the strips, JSON metadata and previews into a staging folder.

```powershell
$blender = 'D:\blender\blender.exe'
$aetherSource = Resolve-Path 'assets\characters\aether\source'
$pose = Join-Path $aetherSource 'pose_guide\animation\aether_idle_run_pose_guide.blend'
$builder = Join-Path $aetherSource 'sprite_animation\build_sprites.py'
$output = Join-Path $env:TEMP 'aether-sprite-rebuild'
& $blender --background $pose --threads 4 --python-exit-code 1 --python $builder -- --output $output
```

The matching `aether_idle_*{.png,.json}` and `aether_run_*{.png,.json}` files can replace their counterparts in `sheets/` after review. Godot imports them with the existing mipmap settings. The QA scene is `res://scenes/tests/aether_sprite_assets_qa.tscn`. Opening it in a debug build runs the asset, input, grip, and carry checks automatically. Pass an absolute PNG output path after `--` to write a comparison from a graphical run.

## Original Idle and Run pass QA

- Blender generated 80 distinct transparent frames. The exporter rejected clipped borders, and validation checked each per-frame grip against its own frame's alpha.
- Godot 4.7.2 imported all ten lossless textures with mipmaps. The production asset QA passed 24/24 checks headless and 25/25 with the OpenGL viewport capture. It exercised all eight directions, both frame rates, F7 mode switching, east-to-west mirroring, and the real weapon grip.
- The full game regression suite passed 419/419 with no errors or warnings. It ran headless at default timing in a temporary project copy with an isolated save. Screenshot capture was bypassed in that copy.
- The Run cycle uses painted cutout layers. Some bent poses expose overlaps in the source art. At the nominal 360 world pixels per second, the visible backward sweep of the planted foot is shorter than the player's travel during the stance, so some foot sliding remains.

## Sword strikes

The four sword combo steps and charged release each use a directional one-shot animation. Five authored directions supply the eight game directions through mirroring. Each strip has 16 frames. The game samples them against normalized combat time so the arm and grip stay in phase when attack speed changes.

The sword, body and trail share the visible hand anchor. A 75 ms transition blends the old and new positions with the sprites aligned at the grip when entering or leaving a sword strike. The procedural character draws its own dynamically bent arm against the same visual grip.

To rebuild the 25 attack strips, append `--attacks-only` to the build command above. In the graphical QA scene, pass a comparison PNG output path and an existing frame directory after `--` to record the frame samples. `sword_swing_in_game.png` is a looping APNG recorded in Godot, and `sword_swing_review.png` shows stills.

The wind-up, weight shift and follow-through use the movement principles visible in [Boon Visuals on the Sword | Hades](https://www.youtube.com/shorts/KD35_KJZXhU) as reference.

The focused Godot tests passed 81/81 headless and 83/83 in OpenGL, including the grip during the first swing, recovery into running, charged release, and the procedural arm. The full default-timing regression passed 419/419.

## Sword charge, dash and grounded transitions

- Holding a charge uses twelve frames over a 180 ms visual wind-up. It keeps the final pose and blends when the aim crosses into a different direction.
- Dash uses eight frames over the existing dash duration. The sword trails the darting character and stays attached to the hand. Entering dash uses a shorter 45 ms blend. Other sword pose transitions use 75 ms.
- During blending, the visual transform keeps the ground line in place while moving the glove toward the interpolated grip. Run can still slide at full movement speed because its authored stride is short.

Append `--sword-ready-only` to the Blender build command to generate the ten charge and dash strips. The captured Godot sequence `sword_combo_in_game.png` shows the four attacks and recovery into Run, and `sword_charge_dash_review.png` includes stills of held charge and dash.

Focused QA passed 109/109 headless and 111/111 with OpenGL. It verified all eight directions, buffering and recovery of the live four-hit combo, changing aim during charge, and cancelling a swing into dash with the sword aligned to the glove. The full default-timing regression passed 419/419 in an isolated headless copy with no errors or warnings.
