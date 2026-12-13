# Idle and Run pose guide QA • 2026-11-21

Blender 5.3.0 rendered the approved mannequin on the CPU and saved both actions in a separate scene. The saved scene reopened successfully and passed the same pose checks as the generator.

| Check | Idle | Run |
| --- | --- | --- |
| Individual source PNGs | 40 | 40 |
| Sampled frames per direction | 8 at 8 FPS | 8 at 12 FPS |
| Loop closure from key 9 to key 1 | Maximum bone-matrix difference below 0.000001 | Maximum bone-matrix difference below 0.000001 |
| Ground contact | Both soles on Z = 0 on keys 1–8 | Left foot on keys 1–3, right on keys 5–7, airborne on keys 4 and 8 |
| Largest projected bottom coordinate | 250.35 px | 252.60 px |
| Last rendered row and other frame edges | Transparent on every frame | Transparent on every frame |

- All 80 PNGs decoded as 256 × 256 8-bit RGBA, and every rendered direction contained eight distinct frames. The fixed camera and ground marker kept the shared (128, 236) registration.
- The animation previews decoded to eight distinct frames each, with exact 1/8 s and 1/12 s frame delays and indefinite looping. The side sheets were inspected for pose readability and the eight-direction layouts for direction order.
- Initial Run samples reached the frame edge at the front and diagonal angles. The touchdown was moved closer to the body and the two aerial strides were raised to clear the edge within the approved framing.
- The floor check covers the eight exported integer keys. The editable source has linear interpolation between keys. The in-place Run stride has yet to be matched to in-game movement speed. These outputs are mannequin guides for the paint-over phase.

## Godot regression after the animation export

Godot 4.7.2 passed **419/419** checks with the default clock, zero warnings, and zero errors. The main scene also launched in a headless startup check. A separate accelerated run passed 419/419 but reported an ObjectDB warning about eight instances at shutdown. The warning did not recur with the default clock.

QA used disposable project copies and isolated saves. The copied runner bypassed screenshot capture in headless mode. These Godot results cover the current game and existing sprite renderer. The new animation references are checked separately in Blender.
