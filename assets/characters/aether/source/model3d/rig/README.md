# Aether 3D rig and sprite render (Claude, 2026-12-13)

This folder replaces the Mixamo step from the earlier plan. The v4 model
(`../aether_v4_fixed.glb`) is rigged and animated directly in Blender by a
script, so no Adobe account is needed.

## Files

- `aether_rig_render.py` — the whole pipeline: imports the GLB, builds a
  24-bone armature (spine, head, arms, legs, three braid bones and two cape
  bones), skins the mesh with distance-based weights, keys an Idle and a Run
  cycle, and renders 256 x 256 sprite strips with a toon shader and outline.
- `aether_v4_rigged.blend` — the rigged model with both actions, for editing
  by hand in Blender (Dope Sheet → Action Editor → `idle` / `run`).
- `aether_3d_idle_run_8dir.gif` — preview of both cycles in all 8 directions
  (the 3 left-facing directions are mirrors, as in the game).

## Output

`res://assets/characters/aether/sheets_3d/aether_{idle,run}_{s,se,e,ne,n}.png`
plus JSON, in the same format as the painted strips (8 frames, anchor
128,236, per-frame `hand` and `weapon_behind`). In a debug build press F7 until
the label reads SPRITES, then F8 to swap these strips in (label: SPRITES 3D).
Press F8 again to go back to the painted strips.

## Re-rendering

Blender 4.2+ or the `bpy` Python module (tested with bpy 5.3.1):

```
python aether_rig_render.py --src ../aether_v4_fixed.glb \
    --out ../../../sheets_3d --anims idle,run --dirs s,se,e,ne,n \
    --frames 8 --res 512 --samples 16
```

Environment knobs: `AETHER_EL` (camera elevation in degrees, default 35) and
`AETHER_FRINGE` (how far the front hair is lifted so the face reads from
above, default 1.0). After rendering, open Godot once so it imports the PNGs,
and keep `mipmaps/generate=true` in the `.import` files like the painted
strips.

## Known limits

- Only Idle and Run are animated. Attacks, dash and charge still use the
  painted strips, so mixing both sets in SPRITES 3D mode is a preview only.
- The skin weights are automatic; very wide poses can pinch at the shoulders.
  Small fixes are easiest in the `.blend` with Weight Paint.
