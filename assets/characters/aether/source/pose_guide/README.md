# Aether Blender pose guide

Open `aether_pose_guide.blend` in Blender to review the neutral mannequin. The file opens in the south-facing camera view. To edit a pose, turn on **Show Overlays** in the 3D viewport, select **Mannequin rig** in the Outliner, and switch to **Pose Mode**. Save edits as a separate Blender file if you want to keep the delivered neutral pose available.

The eight transparent pose references follow the review order E, SE, S, SW, W, NW, N, NE. Blender renders S, SE, E, NE, and N. The script creates SW, W, and NW by flipping SE, E, and NE horizontally, as the Godot renderer does. The dashed line and tick on the contact sheet mark the ground pivot at (128, 236). At 35° elevation, the closest visible part of a sole can project below that pivot.

The approved neutral scene is also the source for the [Idle and Run pose references](animation/README.md).

## Render on Windows

Open PowerShell in the project root. The script uses Blender's bundled Python packages and renders with Cycles on the CPU.

```powershell
$blender = 'D:\blender\blender.exe'
$guide = Resolve-Path 'assets\characters\aether\source\pose_guide'
$script = Join-Path $guide 'aether_pose_guide_blender.py'
$blend = Join-Path $guide 'aether_pose_guide.blend'
$output = Join-Path $env:TEMP 'aether-pose-preview'

& $blender --background $blend --threads 4 --python-exit-code 1 --python $script -- --from-blend --output $output
```

The command renders the pose saved in `$blend` and writes eight guides plus the contact sheet to `$output`. Set `$blend` to your edited file to render that pose. To build a fresh neutral scene and the same image set in the output folder, run the generator instead.

```powershell
& $blender --background --factory-startup --threads 4 --python-exit-code 1 --python $script -- --output $output
```

Keep the camera at 35°, the same orthographic scale, and the turntable origin at ground level so that later poses use the same framing. The mesh is made of rigid parts attached to bones, with forward kinematics for posing. The parent `source/.gdignore` keeps this folder outside Godot's asset importer.
