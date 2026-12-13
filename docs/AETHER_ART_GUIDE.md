# Aether art guide — Sprite Model Sheet v3 (beginner workflow)

The first Idle and Run sprite pass is available in Godot through F7 → SPRITES. See the [sprite animation README](../assets/characters/aether/source/sprite_animation/README.md) for the current export and review steps.

This guide makes the **next art deliverable**: Aether standing in a neutral pose in the 5 painted directions (S, SE, E, NE, N), ready to view in the game at real size. Idle/Run animation starts only after you approve this sheet.

You do **not** need drawing or 3D skills. Your manual steps are marked **[YOU]**; everything marked **[CLAUDE]** I do for you.

---

## 0. Approved specification (checklist)

| Item | Value |
| --- | --- |
| Directions | S, SE, E, NE, N painted; W, NW, SW = mirrored in the game |
| Canvas | 256 × 256 px PNG, transparent background (RGBA, sRGB) |
| Feet | Bottom centre between the feet at pixel (128, 236) |
| Height | Figure about 220 px tall in the PNG (shows about 110 px in game) |
| Proportions | About 5.5 heads (gameplay); the 7-head design stays for portraits and key art |
| Camera | Seen from about 35° above (3/4 top-down), not eye level, not straight down |
| Lighting | Soft top-front light; no strong left/right light |
| Body only | No weapon, no shadow, no elemental glow or effects, no background |

**Design corrections (approved):**
- No Vision emblem.
- 4–5 small matte gems in #4FB8E8, non-glowing.
- Bold gold shapes instead of fine filigree; at most 2 pendants.
- Front scarf panels shortened to mid-thigh.
- Gold wrist cuffs.
- Matching shoulder armour on both shoulders.
- Chest brooch centred on the collar.
- Braid and back cape centred.

**Palette:** hair #FAD670 · skin #FFDEC2 · outfit #45332B (shadow #2E2220) · gold #EDBF5C · cloth/scarf #F7F2E3 · boots #332621 · eyes #F5AB33 · gems #4FB8E8.

---

## Step 1 — Corrected design sheet (Sheet v3) [YOU, about 15 minutes]

1. Open the AI image tool you used for Design Sheet v2 and upload that sheet.
2. Paste this request:

> Edit this character design sheet. Keep the same character, face, hair, braid, colours and art style. Apply these changes on the front, side and back views:
> 1. Remove the star-shaped "Vision" emblem completely.
> 2. Use only 4–5 small matte blue gems (#4FB8E8), no glow.
> 3. Replace the thin gold line patterns with 2–3 bold, simple gold shapes per garment.
> 4. Keep at most 2 small pendants on the cape.
> 5. Shorten the two front scarf panels to mid-thigh.
> 6. Add a simple gold cuff on each wrist.
> 7. Put identical gold shoulder armour on BOTH shoulders.
> 8. Move the round chest brooch to the centre of the collar.
> 9. Keep the braid and back cape centred.
> 10. Soft, even lighting from the front and above.
> Plain light background.

3. Repeat or ask for fixes until all 10 points are right. Save it as `aether_design_sheet_v3.png`.
4. **[YOU]** Send it to me. **[CLAUDE]** I check it against the list above and point out anything missed.

## Step 2 — 3D pose guide [YOU about 20 minutes, CLAUDE prepares the script]

The pose guide makes every direction share the same camera angle, size and foot position. It is used only as a pose reference and is never shown in the game.

1. **[YOU]** Go to an image-to-3D website (for example Tripo AI or Meshy, both have free tiers). Upload the **front view** cut from Sheet v3. Generate a model and download it as **GLB**.
2. **[YOU]** Install **Blender** (free, blender.org). You only need to open it.
3. **[CLAUDE]** I write a Blender script that does the rest automatically:
    - Imports the GLB and stands it on the ground.
    - Scales it to 220 px.
    - Sets an orthographic camera 35° above.
    - Renders S, SE, E, NE and N to 256 × 256 PNGs with the feet at (128, 236).
4. **[YOU]** In Blender: click the **Scripting** tab → **Open** → choose the script → set the GLB path on the first line → press **Run Script** (▶). Five PNGs appear in the output folder. Send them to me.

Note: I cannot run Blender in my environment, so we will test the script together on your PC the first time.

## Step 3 — AI paint-over, one direction at a time [YOU, about 30 minutes]

For each of the 5 guide renders:

1. In your AI image tool, upload **two images**: the guide render (pose and camera) and Sheet v3 (identity).
2. Paste:

> Repaint the figure in the first image as the character in the second image. Keep exactly the same pose, camera angle, body size and foot position as the first image. High-quality anime 2D, clean dark-brown line art, soft cel shading, soft front-top lighting. No weapon, no shadow, no glow, no background effects. Plain flat light-grey background.

3. Check that the face, hair, braid and outfit match Sheet v3. Regenerate if something drifts.
4. Save as `v3_s.png`, `v3_se.png`, `v3_e.png`, `v3_ne.png`, `v3_n.png`.

A transparent background is not needed: I remove the background for you.

## Step 4 — Normalise and check [CLAUDE]

Send me the 5 images. I will:
- Remove the background (straight alpha, no halo).
- Scale each figure to the same height (about 220 px).
- Place the feet exactly on (128, 236) on 256 × 256 canvases.
- Check the palette against the approved hex colours and list any drift (for example gems turning cyan).
- Produce a single comparison sheet: all 8 directions, including the 3 mirrored ones, at full size and at real game size.

## Step 5 — View it in the game [YOU, 2 minutes]

**[CLAUDE]** I place the five images as one-frame `aether_idle_<dir>.png` strips in `assets/characters/aether/sheets/`.

**[YOU]**
1. In Godot, open the project and press **F5**.
2. Start the Training Arena.
3. Press **F7** until the label says **SPRITES**.
4. Walk in all 8 directions with WASD.

Press F7 again to return to the drawn Aether.

**Approval checklist:**
- [ ] Recognisable as Aether at game size (hair, braid, scarf, amber eyes).
- [ ] Same height and proportions in all 5 painted directions.
- [ ] Feet stay on the shadow when turning; no jumping.
- [ ] Mirrored W, NW and SW look correct (symmetry fixes working).
- [ ] Reads clearly on the stone floor and next to the enemies.
- [ ] No glow, no shadow, no weapon painted in.

When you approve, we move on to Idle and Run (8 frames each, 80 frames total) using the same pose guide.

---

## Reference: debug switch (F7, debug builds only)

| Mode | What you see |
| --- | --- |
| OFF (default) | The drawn (procedural) Aether, exactly as before Milestone 6 |
| SPRITES | Painted strips from `assets/characters/aether/sheets/`; anything missing falls back to the drawn Aether |
| TEST | Magenta TEST blocks (in memory only), for checking directions, mirroring and weapon attachment |
