"""Render the east-facing sprint study with the approved Aether cutout rig."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_sprites as art
import numpy as np

root = Path(__file__).resolve().parents[2]
destination = root / "spritecook_preview"
rig = art.ArtRig("E")
# Knee and ankle offsets from the hip: contact, compression, push, flight,
# heel recovery, knee drive, extension, reach. Opposite boot is half a cycle ahead.
steps = [(17, 35, 32, 68), (12, 33, 15, 71), (3, 34, -9, 73),
         (-10, 33, -32, 64), (-19, 28, -42, 43), (-9, 24, -32, 30),
         (13, 20, -9, 38), (28, 24, 21, 49)]
frames = []
for i in range(8):
    bob = (0, 3, 1, -4)[i % 4]
    offsets = {j: (0, bob) for j in ("pelvis", "neck", "head", "head_tip")}
    for j in ("neck", "head", "head_tip"):
        offsets[j] = (12 if j == "neck" else 16, bob + 3)
    for side, phase in (("R", i), ("L", (i+4) % 8)):
        points = np.array(rig.registration["leg."+side])
        hip = points[0] + (0, bob)
        kx, ky, ax, ay = steps[phase]
        ankle = hip + (ax, ay)
        targets = [hip, hip + (kx, ky), ankle, ankle + (13, 7)]
        offsets.update(zip(art.limb_points("leg", side), np.array(targets)-points))
        points = np.array(rig.registration["arm."+side])
        shoulder = points[0] + (12, bob+3)
        swing = np.cos(phase*np.pi/4)
        elbow = shoulder + (-17*swing-4, 21)
        wrist = elbow + (15-7*swing, -10)
        targets = [shoulder, elbow, wrist, wrist+(5,-4)]
        offsets.update(zip(art.limb_points("arm", side), np.array(targets)-points))
    rest = {j: np.zeros(2) for j in offsets}
    pose = {j: np.asarray(v)/art.MOVEMENT_SCALE for j,v in offsets.items()}
    frames.append(art.straight_rgba(rig.frame("Run", rest, pose, i+1)[0]))
assert len({f.tobytes() for f in frames}) == 8
assert all(not any(edge.any() for edge in (f[0,:,3], f[-1,:,3], f[:,0,3], f[:,-1,3])) for f in frames)
art.write_png(destination / "sprint_e.png", np.concatenate(frames, axis=1))
rgb = [np.uint8(f[:,:,:3]*(f[:,:,3:]/255) + np.array([53,59,70])*(1-f[:,:,3:]/255)) for f in frames]
art.write_animated_png(Path(__file__).resolve().parent / "sprint_e_review.png", rgb, 16)
