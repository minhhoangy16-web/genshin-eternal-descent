# Aether motion review • approval draft • 22 November 2026

[Play the two-second timing proof](../assets/characters/aether/source/pose_guide/animation/idle_run_approval.png). Left is Idle, right is Run. Both use the east view of the existing 5.5-head mannequin, the 35° orthographic camera and a fixed ground pivot. The common 24 Hz preview clock shows two idle cycles and three run cycles in real time. Only the comparison was assembled for this review. All its character imagery comes from the project’s Blender action renders.

## What transfers from Hades

In the public sword clip, the facing and broad direction of a swing remain legible as the effects around the blade change. For Aether, judge the action once with effects hidden: a viewer should be able to name the attack direction from the shoulder, wrist and stance alone. Then restore the trail to check that it reinforces the same motion. This is a qualitative observation. All times below come from Aether’s actions or Godot resources. [Gameplay reference](https://www.youtube.com/shorts/KD35_KJZXhU)

Supergiant’s development feature documents modeling and rigging. Art director Jen Zee also describes the use of motion capture as a starting point for some animation. Our application is to solve balance and foot placement on one original rig, then check how each projection reads at play size. For Aether, the braid, split scarf and sword hand provide secondary directional cues. [Inside Hades — 3D Modeling & Rigging](https://www.youtube.com/watch?v=cYJ6d1ifSqA) · [Jen Zee interview](https://mcvuk.com/business-news/behind-the-art-of-hades-we-value-artistic-integrity-and-excellence-in-artistic-craft-at-supergiant-however-were-first-and-foremost-a-game-design-led-team/)

## Locomotion to approve

| Keys | Idle • 125 ms per key | Run • 83⅓ ms per key |
|---|---|---|
| 1–2 | Low resting chest, begin inhale | Left touchdown, accept weight through bent knee |
| 3–4 | Chest rises, shoulders follow | Left toe pushes off, both feet airborne on 4 |
| 5–6 | Breath peaks on 5, gentle release | Right touchdown and compression, left heel recovers |
| 7–8 | Settle toward the first pose | Right push-off, both feet airborne on 8, left reaches forward |

Keep both idle soles planted. Counter-swing the run arms and stagger the lifted boot in height at passing poses so the profile reads as two legs. Preserve gait phase through a moving strike and through direction changes. At full movement speed, check one planted sole against a floor tile: an in-place preview alone cannot establish slip distance. The previous 16 FPS sprint experiment is a separate comparison.

Author S, SE, E, NE and N with identical key numbering. Mirror SE→SW, E→W and NE→NW. Use 256×256 cells, pivot (128,236), and continuous world aim. Verify front, profile and back at display scale, especially the far boot and where the back cape overlaps the wrist. [Existing eight-view run proof](../assets/characters/aether/source/pose_guide/animation/run_8_directions.png)

## Combat and rendering contract for Claude Code

The body resolver in scripts/player/aether_sprite.gd selects a directional strip, frame and flip. Keep weapon art separate. Each strip JSON supplies frame_size, anchor, fps, loop and frames. Each frame records hand in source pixels, weapon_behind for draw order, and impact for visual annotation. Convert hand minus anchor through the body's existing mirrored and blended transform exactly once. Compare the glove, hilt and trail origin on contacts and during blends. The moving sword can use a different leg-facing direction from the upper body.

scripts/combat/weapons/weapon_behavior.gd advances strike events when elapsed state time crosses each scheduled hit divided by attack speed. Its strike resolves geometry, then applies confirmed-hit sound, hitstop and shake. Use the same timebase for anticipation, contact pose, follow-through and recovery. A sprite frame must never deal damage. Keep swing trails visible on misses and reserve target reactions for confirmed hits.

| Sword step at base speed | Contact / duration | Pose and effect cue |
|---|---|---|
| First and reverse cut | 80 / 300 ms each | Fold elbow before contact, open shoulder through arc, recover toward the next grip |
| Thrust | 100 / 340 ms | Bring wrist to center, extend along line, retract elbow before shoulders square |
| Overhead finisher | 170 / 520 ms | Raise grip, lower hips into contact, let braid and cape settle late |
| Charged release | 120 / 460 ms | Release the held silhouette into a wide arc, preserve planted or moving lower body |

Values come from data/weapons/sword.tres. At normal gameplay rate compare the first physics tick crossing each threshold against the displayed contact pose. Also test at modified attack speed, on a miss, on a confirmed hit, and when buffering the next swing. Weapon-specific proposals: claymore loads through deeper hips and recovers with both arms; polearm leads with the front hand along a narrow thrust line; bow holds a stable bow arm and snaps the string hand on projectile release; catalyst separates the casting-hand opening from the projectile’s later impact. For each, read its own resource and behavior before authoring keys.

Dash uses DASH_TIME = 160 ms in scripts/player/player.gd. Show the directional lean immediately on entry, lengthen the silhouette during travel and bring feet under the hips at exit. Trail copies should trail the actual travel vector. Check all eight exits into Run and attack-cancel into Dash; the existing visual blend and invulnerability timers have separate purposes.

## Approval and handoff

Review the two loops at native speed, then check keys 4 and 8 in profile for flight and boot separation. Approve breathing amplitude, stride length and weight transfer before paint-over. Validate weapon overlap with an empty-hand silhouette and with the separate sword visible. Remaining tests include ground slip at gameplay speed, contact versus hitbox overlays and visibility against combat VFX. This review adds only this document and the compact mannequin preview. Existing painted sheets, combat resources, and Claude’s runtime code were left intact.
