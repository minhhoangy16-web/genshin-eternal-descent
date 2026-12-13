# Gold sword and weapon carry

`golden_sword.blend` contains the editable sword model. Its separate meshes cover the faceted blade, swept gold guard, blue enamel, wrapped grip, and pommel. The gold-and-ivory palette follows the visual reference. The geometry and decorative details were designed for this project.

Godot uses `assets/weapons/sword.png`, a 192 × 64 RGBA render pointing east with a grip at (24, 32). The texture works with both the default character and the F7 sprite mode.

## Preview in the game

- With the sword equipped, run while an enemy is present. The character raises the grip and carries the blade across the shoulder. The sprite animation uses 40 additional frames across five source directions and mirrors the other three.
- Run in Mondstadt or through a room after clearing its last enemy. The equipped weapon moves away from the hand, follows behind the character, and bobs. It eases back into the hand when movement stops.
- Starting an attack, charge, dash, or cast returns the weapon to its usual pose. The carry logic affects drawing only.

`sword_carry_game.png` shows an idle grip, floating carry, and both shoulder facings in the Godot viewport.

## Rebuild

From the project root, render the editable model and PNG to a temporary folder.

```powershell
$blender = 'D:\blender\blender.exe'
$tool = Resolve-Path 'assets\characters\aether\source\weapon_model\build_sword.py'
$output = Join-Path $env:TEMP 'aether-gold-sword'
& $blender --background --factory-startup --threads 3 --python-exit-code 1 --python $tool -- --output $output
```

The sprite exporter in the adjacent `sprite_animation/` folder builds the `run_shoulder` sheets alongside Idle and Run. Add `--shoulder-only` after the output argument to export only the five shoulder sheets and metadata.

## Validation

- Blender reopened the editable model with 19 meshes and reproduced the installed sword sprite pixel for pixel.
- Godot imported the gold PNG and five shoulder strips with mipmaps. The asset scene passed 37/37 headless and 38/38 in OpenGL with its screenshot.
- Tests covered the sword's authored grip, all eight animation directions, the raised grip and mirrored blade angle, float carry when a room empties, a floating bow, and the return to the combat grip on attack.
- The full game suite passed 419/419 on both default-clock headless runs. The first logged three polygon triangulation errors. The diagnostic repeat logged no polygon errors or warnings. An accelerated diagnostic run passed 419/419 with the previously observed ObjectDB warning at shutdown.
