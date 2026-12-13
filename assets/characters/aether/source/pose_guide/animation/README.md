# Aether Idle and Run pose references

Open `idle_8_directions.png` or `run_8_directions.png` in a browser to see the loop at playback speed. These are animated PNGs. Use `idle_side_frames.png` and `run_side_frames.png` to compare the eight east-facing poses side by side.

| Clip | Exported frames per view | Rate | Loop length |
| --- | ---: | ---: | ---: |
| Idle | 8 | 8 FPS | 1 s |
| Run | 8 | 12 FPS | ⅔ s |

The 80 individual 256 × 256 RGBA PNGs are under `frames/<idle or run>/<S,SE,E,NE,N>/01.png…08.png`. The previews also include SW, W, and NW flipped from SE, E, and NE. The camera stays orthographic at 35°, the ground pivot stays at (128, 236), and the run is in place. In the previews, the faint horizontal line marks the pivot's screen height.

## Edit in Blender

Open `aether_idle_run_pose_guide.blend`. It opens with the Run action active at frame 1. Select `Mannequin rig` and switch the Dope Sheet to **Action Editor**. Choose **Aether Idle** or **Aether Run** in the action menu. Set the scene rate to 8 FPS for Idle or 12 FPS for Run when playing from the timeline. Key 9 repeats key 1 to close the loop. The delivery samples keys 1–8.

## Export in PowerShell

From the project root, render the actions from the saved animation file to a separate directory.

```powershell
$blender = 'D:\blender\blender.exe'
$guide = Resolve-Path 'assets\characters\aether\source\pose_guide'
$script = Join-Path $guide 'animation\aether_pose_animation_blender.py'
$blend = Join-Path $guide 'animation\aether_idle_run_pose_guide.blend'
$output = Join-Path $env:TEMP 'aether-animation-preview'

& $blender --background $blend --threads 6 --python-exit-code 1 --python $script -- --from-actions --output $output
```

To build the two actions from the neutral source and render them, open the neutral file in the command.

```powershell
$neutral = Join-Path $guide 'aether_pose_guide.blend'
& $blender --background $neutral --threads 6 --python-exit-code 1 --python $script -- --output $output
```

Add `--check-only` after `--` to check the loop closure, foot contacts, and projected framing without generating image files. The exporter checks the contact pattern of the supplied cycles. Keep the intended planted and airborne keys when adjusting the released actions.
