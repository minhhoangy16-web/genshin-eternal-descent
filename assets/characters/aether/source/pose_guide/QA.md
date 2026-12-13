# Neutral pose guide QA • 2026-11-21

## Eight-direction review

Blender 5.3.0 reopened the saved scene and exported eight 256 × 256 RGBA PNGs and a 2180 × 356 contact sheet. The five original views matched the rerender at every RGBA pixel. SW, W, and NW matched the horizontal flips of SE, E, and NE pixel for pixel, including alpha. The contact sheet was visually checked in the supplied order E, SE, S, SW, W, NW, N, NE.

## Original five-view measurements

Blender 5.3.0 on Windows, Cycles CPU, 24 samples with denoising. Generation and a second render from the saved `.blend` both succeeded. The second render matched the delivered five transparent guides and contact sheet in all visible RGB and alpha values.

The saved file reopened with 16 bones. The mesh measures 1.760 units from the ground to the crown and 0.320 units from chin to crown, a ratio of **5.500 heads**. Both soles have vertices at ground level (Z = 0). Rotating the left forearm bone by 0.4 radians moved the hand 0.100 Blender units.

| View | Turntable yaw | Facing in frame | Width × height at alpha ≥ 50% | Lowest visible row |
| --- | ---: | --- | ---: | ---: |
| S | 0° | Toward the viewer | 80 × 220 px | 245 |
| SE | 45° | Toward the viewer and right | 63 × 224 px | 249 |
| E | 90° | Right profile | 33 × 222 px | 248 |
| NE | 135° | Away from the viewer and right | 63 × 219 px | 245 |
| N | 180° | Away from the viewer | 80 × 213 px | 239 |

- All five guides passed the 256 × 256, 8-bit RGBA, transparent border and clipping checks. The five subjects were reviewed together on the contact sheet.
- The orthographic camera stays at **35°** and uses a single scale for all views. The ground pivot projects to **(128.00, 236.00)** each time.
- The lowest occupied pixel is 3–13 px below the ground pivot. The sole closest to the camera projects below the pivot, and the visible height varies with the angle. The five frames retain their shared camera and registration so the guides can be reused for later poses.
- The rig uses rigid parts and forward kinematics. Highly bent poses may expose seams between parts. Idle and Run production await approval of this neutral pose.

Godot 4.7.2 passed **419/419** headless checks before and after the change. The isolated post-change test loaded the main scene and the existing south sprite. A separate F7 input test loaded all five idle strips, entered TEST mode, and restored the procedural renderer and hand placement. Godot screenshot capture was bypassed in the temporary headless runs.
