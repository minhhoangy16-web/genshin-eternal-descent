"""Rig the project-owned Enhanced Aether artwork to the approved Blender poses."""

import argparse
import json
import math
from pathlib import Path
import sys

import bpy
import numpy as np

HERE = Path(__file__).resolve().parent
POSE_GUIDE = HERE.parent / "pose_guide"
sys.dont_write_bytecode = True
sys.path[:0] = [str(POSE_GUIDE), str(POSE_GUIDE / "animation")]
from aether_pose_guide_blender import (ANCHOR, DIRECTIONS, MIRRORED_DIRECTIONS,
                                     REVIEW_ORDER, SIZE, draw_text, project, read_render, write_png)
from aether_pose_animation_blender import FRAME_COUNT, CLIPS, select_action, write_animated_png


# Source art registration in frame pixels. R/L are anatomical, not screen sides.
# Each arm lists shoulder, elbow, wrist, palm. Legs list hip, knee, ankle, toe.
ART = {
    "S": {
        "head": (127, 71), "head_cut": ((0, 0), (255, 0), (255, 70), (153, 75),
                                     (143, 79), (112, 79), (100, 74), (0, 70)),
        "neck": (127, 83), "pelvis": (127, 153),
        "coat": ((113, 72), (142, 72), (150, 91), (151, 112), (161, 168),
                 (150, 177), (137, 153), (118, 153), (104, 177), (94, 167), (105, 104), (105, 88)),
        "arm.R": ((103, 95), (95, 120), (91, 139), (91, 149)),
        "arm.L": ((151, 95), (159, 120), (164, 139), (164, 149)),
        "leg.R": ((115, 145), (113, 181), (108, 219), (107, 233)),
        "leg.L": ((140, 145), (144, 181), (146, 219), (148, 233)),
    },
    "SE": {
        "head": (143, 72), "head_cut": ((0, 0), (255, 0), (255, 76), (163, 77),
                                     (150, 83), (129, 83), (115, 77), (0, 72)),
        "neck": (143, 87), "pelvis": (137, 155),
        "coat": ((125, 76), (151, 75), (161, 84), (161, 108), (171, 152),
                 (160, 161), (148, 150), (137, 151), (120, 177), (112, 164), (116, 103)),
        "arm.R": ((116, 105), (111, 130), (106, 146), (106, 156)),
        "arm.L": ((161, 90), (167, 108), (171, 122), (170, 132)),
        "leg.R": ((128, 150), (125, 183), (126, 218), (131, 232)),
        "leg.L": ((151, 146), (149, 170), (151, 195), (161, 206)),
    },
    "E": {
        "head": (131, 69), "head_cut": ((0, 0), (255, 0), (255, 82), (144, 82),
                                     (118, 77), (100, 77), (0, 69)),
        "neck": (127, 91), "pelvis": (125, 151),
        "coat": ((108, 77), (139, 78), (147, 98), (148, 147),
                 (141, 150), (129, 135), (102, 169), (92, 151), (100, 114)),
        "arm.R": ((124, 111), (123, 131), (124, 149), (126, 159)),
        "arm.L": ((134, 105), (136, 126), (139, 143), (141, 152)),
        "leg.R": ((122, 154), (122, 183), (123, 220), (138, 232)),
        "leg.L": ((134, 152), (130, 175), (135, 192), (147, 200)),
    },
    "NE": {
        "head": (111, 73), "head_cut": ((0, 0), (255, 0), (255, 74), (133, 76),
                                     (117, 85), (98, 83), (86, 75), (0, 73)),
        "neck": (111, 92), "pelvis": (111, 156),
        "coat": ((96, 76), (123, 79), (133, 98), (128, 118), (130, 166),
                 (128, 175), (111, 171), (91, 179), (82, 171), (90, 112), (89, 91)),
        "arm.R": ((130, 108), (137, 131), (142, 150), (142, 161)),
        "arm.L": ((89, 100), (86, 119), (83, 132), (84, 142)),
        "leg.R": ((120, 154), (125, 187), (126, 218), (135, 232)),
        "leg.L": ((100, 157), (99, 179), (99, 205), (99, 211)),
    },
    "N": {
        "head": (127, 74), "head_cut": ((0, 0), (255, 0), (255, 73), (153, 74),
                                     (139, 82), (117, 82), (102, 74), (0, 72)),
        "neck": (127, 87), "pelvis": (127, 155),
        "coat": ((110, 76), (144, 76), (152, 92), (147, 107), (155, 160),
                 (154, 178), (142, 172), (127, 190), (112, 172), (100, 178),
                 (98, 168), (108, 109), (103, 92)),
        "arm.R": ((151, 95), (158, 122), (164, 141), (164, 150)),
        "arm.L": ((102, 95), (95, 122), (90, 140), (90, 148)),
        "leg.R": ((141, 153), (145, 184), (146, 218), (145, 232)),
        "leg.L": ((113, 153), (109, 184), (108, 218), (109, 232)),
    },
}

Y, X = np.mgrid[:SIZE, :SIZE].astype(np.float32) + 0.5
GRID = np.stack((X, Y), axis=-1)
CLEAR = np.zeros((SIZE, SIZE, 4), dtype=np.float32)
MOVEMENT_SCALE = 0.82
SHOULDER_CLIP = "Run_Shoulder"
SPRITE_CLIPS = {**CLIPS, SHOULDER_CLIP: CLIPS["Run"]}
ATTACK_FRAMES = 16
SWORD_READY = {"sword_charge_hold": 12, "sword_dash": 8}
# Direction-relative arc, first contact time and full duration from Sword's
# existing action data. The frames are sampled by normalized combat time.
SWORD_ACTIONS = {
    "slash_a": (-1.5, 1.3, 0.08, 0.30, 0.0),
    "slash_b": (1.3, -1.5, 0.08, 0.30, 0.0),
    "thrust": (-0.2, 0.2, 0.10, 0.34, 1.0),
    "overhead": (-2.6, 2.6, 0.17, 0.52, 0.0),
    "charge_release": (-1.75, 1.75, 0.12, 0.46, 0.0),
}
HEADING = {"E": 0.0, "SE": math.pi / 4, "S": math.pi / 2,
           "NE": -math.pi / 4, "N": -math.pi / 2}


def ease(value):
    value = min(max(value, 0.0), 1.0)
    return value * value * (3.0 - 2.0 * value)


def attack_motion(clip, direction, frame):
    start, end, contact, duration, thrust = SWORD_ACTIONS[clip]
    progress = (frame - 1) / (ATTACK_FRAMES - 1)
    sweep = 1.0 - (1.0 - min(progress * duration / (1.8 * contact), 1.0)) ** 3
    heading = HEADING[direction]
    angle = heading + start + (end - start) * sweep
    pose_weight = ease(progress / 0.16) * ease((1.0 - progress) / 0.34)
    lean = math.sin(sweep * math.pi / 2.0) * pose_weight
    windup = math.sin((1.0 - sweep) * math.pi / 2.0) * pose_weight
    reach = (13.0 + 8.0 * math.sin(sweep * math.pi) + 12.0 * thrust * math.sin(sweep * math.pi))
    return (math.cos(heading), math.sin(heading)), angle, pose_weight, lean, windup, reach


def vector(point):
    return np.asarray(point, dtype=np.float32)


def circle_path(start, end, start_width, end_width):
    """Antialiased tapered capsule used as a cutout or seam under its artwork."""
    start, end = vector(start), vector(end)
    displacement = end - start
    fraction = np.clip(((GRID - start) @ displacement) / max(displacement @ displacement, 1), 0, 1)
    delta = GRID - (start + fraction[..., None] * displacement)
    width = start_width + fraction * (end_width - start_width)
    return np.clip(width + 0.65 - np.linalg.norm(delta, axis=-1), 0, 1)


def polygon(points):
    boundary = np.ones((SIZE, SIZE), dtype=np.float32) * SIZE
    inside = np.zeros((SIZE, SIZE), dtype=bool)
    for start, end in zip(points, (*points[1:], points[0])):
        a, b = vector(start), vector(end)
        edge = b - a
        t = np.clip(((GRID - a) @ edge) / (edge @ edge), 0, 1)
        boundary = np.minimum(boundary, np.linalg.norm(GRID - (a + t[..., None] * edge), axis=-1))
        if a[1] != b[1]:
            crossing = (Y > a[1]) != (Y > b[1])
            inside ^= crossing & (X < a[0] + (Y - a[1]) * edge[0] / edge[1])
    return np.clip(0.5 + np.where(inside, boundary, -boundary), 0, 1)


def over(canvas, part):
    canvas[:] = part + canvas * (1.0 - part[..., 3:])


def sample(texture, u, v):
    u = np.clip(u - 0.5, 0, SIZE - 1.001)
    v = np.clip(v - 0.5, 0, SIZE - 1.001)
    x, y = u.astype(np.int32), v.astype(np.int32)
    dx, dy = (u - x)[..., None], (v - y)[..., None]
    return ((texture[y, x] * (1 - dx) + texture[y, x + 1] * dx) * (1 - dy)
            + (texture[y + 1, x] * (1 - dx) + texture[y + 1, x + 1] * dx) * dy)


def axis_basis(start, end, stretch):
    unit = end - start
    length = max(np.linalg.norm(unit), 0.1)
    unit /= length
    side = np.array((-unit[1], unit[0]), dtype=np.float32)
    return np.stack((unit * length if stretch else unit, side), axis=-1)


def transform(texture, start, end, target_start, target_end, stretch=True):
    start, end, target_start, target_end = map(vector, (start, end, target_start, target_end))
    original = axis_basis(start, end, stretch)
    posed = axis_basis(target_start, target_end, stretch)
    if abs(np.linalg.det(posed)) < 0.05:
        posed = original
    uv = (GRID - target_start) @ np.linalg.inv(posed).T @ original.T + start
    return sample(texture, uv[..., 0], uv[..., 1])


def painted_layer(art, mask, shade=1.0):
    layer = art.copy() * mask[..., None]
    layer[..., :3] *= shade
    return layer


def solid(mask, rgb):
    return np.concatenate((mask[..., None] * vector(rgb), mask[..., None]), axis=2)


def coat_warp(texture, source_neck, source_hip, target_neck, target_hip, sway):
    down = np.clip((Y - target_neck[1]) / (target_hip[1] - target_neck[1]), 0, 1.35)
    move = (target_neck - source_neck) + down[..., None] * (
        (target_hip - source_hip) - (target_neck - source_neck)
    )
    loose = np.clip((Y - target_hip[1] + 14) / 44, 0, 1) ** 2
    return sample(texture, X - move[..., 0] - sway[0] * loose,
                  Y - move[..., 1] - sway[1] * loose)


def projected_rig(scene, rig):
    result = {}
    for bone in rig.pose.bones:
        head = rig.matrix_world @ bone.head
        tail = rig.matrix_world @ bone.tail
        result[bone.name] = vector(project(scene, head))
        result[bone.name + "_tip"] = vector(project(scene, tail))
    return result


def limb_points(kind, side):
    parts = ("upper_arm", "forearm", "hand", "hand_tip") if kind == "arm" else ("thigh", "shin", "foot", "foot_tip")
    return tuple(f"{name[:-4]}.{side}_tip" if name.endswith("_tip") else f"{name}.{side}" for name in parts)


def mask_limb(art, kind, source):
    if kind == "leg":
        widths = ((11, 10), (10, 7.5), (7, 5.5))
    else:
        widths = ((12.5, 5.0), (5.5, 5.5), (5.7, 6.8))
    sheath = []
    for index, (w0, w1) in enumerate(widths):
        m = circle_path(source[index], source[index + 1], w0, w1)
        if kind == "leg":
            # Pale scarf panels in the leg crop belong to the coat layer.
            alpha = np.maximum(art[..., 3], 0.001)
            pale = (art[..., 2] / alpha > 0.61) & (art[..., 0] / alpha > 0.76)
            m = m * (~pale | (Y > 192))
        elif index > 0:
            # A sliver of the pale scarf can overlap the gauntlet in the art.
            alpha = np.maximum(art[..., 3], 0.001)
            red, _, blue = (art[..., channel] / alpha for channel in range(3))
            m = m * ~((blue > 0.68) & (red - blue < 0.22))
        sheath.append(painted_layer(art, m))
    return sheath


def paint_limb(canvas, kind, source, target, cutouts, shade):
    if kind == "leg":
        widths = ((9.8, 8.4), (8.8, 6.3), (6.2, 5.0))
        colors = ((0.24, 0.16, 0.13), (0.20, 0.125, 0.105), (0.23, 0.15, 0.11))
    else:
        widths = ((8.2, 4.3), (4.6, 4.0), (4.9, 5.4))
        colors = ((0.69, 0.42, 0.28), (0.21, 0.13, 0.10), (0.19, 0.11, 0.095))
    for index, (radii, color) in enumerate(zip(widths, colors)):
        a, b = target[index:index + 2]
        over(canvas, solid(circle_path(a, b, *radii), vector(color) * shade))
        layer = transform(cutouts[index], source[index], source[index + 1], a, b, stretch=index < 2)
        layer[..., :3] *= shade
        over(canvas, layer)


class ArtRig:
    def __init__(self, direction):
        self.direction = direction
        self.registration = ART[direction]
        self.art = read_render(HERE / "rest" / f"aether_idle_{direction.lower()}.png").copy()
        self.art[..., :3] *= self.art[..., 3:]
        self.head = painted_layer(self.art, polygon(self.registration["head_cut"]))
        self.coat = painted_layer(self.art, polygon(self.registration["coat"]))
        self.limbs = {}
        for kind in ("arm", "leg"):
            for side in ("L", "R"):
                # The profile art occludes most far-side joints. Reuse the
                # symmetric near-side cloth there with a lower value.
                source = self.registration[f"{kind}.{side if direction != 'E' else 'R'}"]
                self.limbs[kind, side] = (source, mask_limb(self.art, kind, source))

    def frame(self, clip, rest, pose, frame, layer=None):
        shift = {name: (point - rest[name]) * MOVEMENT_SCALE for name, point in pose.items()}
        neck, pelvis = map(vector, (self.registration["neck"], self.registration["pelvis"]))
        behind = self.direction in ("NE", "N")
        attack = attack_motion(clip, self.direction, frame) if clip in SWORD_ACTIONS else None
        running = clip in ("Run", SHOULDER_CLIP)
        if running:
            heading = HEADING[self.direction]
            travel = vector((math.cos(heading), .15 * math.sin(heading)))
            # Lead from the chest while the pelvis continues over the planted foot.
            for joint, amount in (("neck", 6), ("head", 7), ("head_tip", 8),
                                  ("upper_arm.L", 6), ("upper_arm.R", 6)):
                shift[joint] += travel * amount
        ready = clip in SWORD_READY
        if ready:
            forward = vector((math.cos(HEADING[self.direction]), math.sin(HEADING[self.direction])))
            progress = (frame - 1) / (SWORD_READY[clip] - 1)
            dash = clip == "sword_dash"
            weight = (0.32 + 0.68 * math.sin(math.pi * progress)) if dash else ease(progress)
            drive = forward * (13 if dash else -6) * weight + vector((0, 9 if dash else 5)) * weight
            for joint, strength in (("pelvis", .40), ("neck", 1), ("head", 1.1), ("head_tip", 1.3),
                                    ("upper_arm.R", 1), ("upper_arm.L", .9), ("forearm.L", .6),
                                    ("hand.L", .55), ("hand.L_tip", .55)):
                shift[joint] += drive * strength
            for side, stride in (("R", 1.0), ("L", -0.7)):
                for part, strength in (("thigh", .2), ("shin", .65), ("foot", 1), ("foot_tip", 1)):
                    joint = f"foot.{side}_tip" if part == "foot_tip" else f"{part}.{side}"
                    shift[joint] += forward * stride * (19 + 10 * progress if dash else 7) * weight * strength
                    if dash and part != "thigh":
                        shift[joint] += vector((0, -(8 if side == "R" else 4) * weight))
        if attack:
            (forward_x, forward_y), angle, weight, lean, windup, reach = attack
            shoulder_turn = math.cos(angle) * weight
            drive = 11.0 * lean - 7.0 * windup
            for name, strength in (("pelvis", .4), ("neck", 1), ("head", 1.1), ("head_tip", 1.4),
                                   ("upper_arm.R", 1), ("upper_arm.L", .9), ("forearm.L", .6),
                                   ("hand.L", .6), ("hand.L_tip", .6)):
                shift[name] += vector(((forward_x * drive + 4 * shoulder_turn) * strength,
                                      (0.55 * forward_y * drive + 4 * lean - 5 * windup) * strength))
            for side, step in (("R", 1.0), ("L", -0.55)):
                for name, strength in (("thigh", .3), ("shin", .7), ("foot", 1), ("foot_tip", 1)):
                    joint = f"foot.{side}_tip" if name == "foot_tip" else f"{name}.{side}"
                    bend = 4 * lean if name == "shin" and side == "R" else 0
                    shift[joint] += vector((forward_x * 16 * step * lean * strength,
                                            forward_y * 7 * step * lean * strength + bend))
        if clip == "Idle":
            wrist, palm = map(vector, self.registration["arm.R"][2:])
            hand = wrist * 0.3 + palm * 0.7
            influence = np.clip((221 - Y) / 89, 0, 1)
            blend = np.clip((Y - 76) / 70, 0, 1)[..., None]
            move = ((1 - blend) * shift["head"] + blend * shift["pelvis"]) * influence[..., None]
            picture = sample(self.art, X - move[..., 0], Y - move[..., 1])
            hy, hx = np.clip(hand.astype(int)[::-1], 0, SIZE - 1)
            return picture, hand + move[hy, hx], behind

        canvas = CLEAR.copy()
        far, near = ("L", "R") if self.direction != "N" else ("R", "L")
        posed = {}
        for (kind, side), (source, cutouts) in self.limbs.items():
            points = self.registration[f"{kind}.{side}"]
            joints = limb_points(kind, side)
            poses = [vector(p) + shift[j] for p, j in zip(points, joints)]
            if kind == "leg" and running:
                # Planted keys stay on their original ground track. Ease the
                # returning thigh down; carry the boot under the hip.
                step = (frame - 1 + (4 if side == "R" else 0)) % FRAME_COUNT
                recovery = (0, 0, 0, .35, .85, 1, .7, .25)[step]
                poses[1] += vector((0, 11 * recovery))
                for index in (2, 3):
                    # Extend behind at toe-off, then fold the heel behind the
                    # low knee. Keep touchdown coordinates from the rig.
                    sweep = (0, 0, 0, -9, -14, -8, 1, 5)[step]
                    lift = (0, 0, 0, 2, 7, 8, 3, 0)[step]
                    poses[index] += vector((travel[0] * sweep, 0)) + vector((0, 9 * recovery - lift))
            if kind == "arm":
                # The palm lies partway down the short hand bone.
                poses[3] = vector(points[3]) + (shift[joints[2]] + shift[joints[3]]) * 0.5
                if running:
                    phase = math.tau * (frame - 1) / FRAME_COUNT
                    swing = math.cos(phase) * (1 if side == "R" else -1)
                    shoulder = poses[0]
                    elbow = shoulder + travel * (15 * swing - 5) + vector((0, 21))
                    wrist = elbow + travel * (14 + 2 * swing) + vector((0, -7 - 7 * swing))
                    poses[1:] = [elbow, wrist, wrist + travel * 5 + vector((0, -3))]
                if clip == SHOULDER_CLIP and side == "R":
                    sign = -1 if self.direction == "S" else 1
                    shoulder = poses[0]
                    motion = math.sin(math.tau * (frame - 1) / FRAME_COUNT) * 1.4
                    poses[1:] = [shoulder + vector((dx * sign, dy + motion))
                                 for dx, dy in ((13, 16), (17, -3), (14, -12))]
                if attack and side == "R":
                    shoulder = poses[0]
                    blade = vector((math.cos(angle), math.sin(angle)))
                    palm = shoulder + vector((8 * forward_x, 13 + 4 * forward_y)) + blade * reach
                    forearm = vector((math.cos(angle - 0.5), math.sin(angle - 0.5)))
                    elbow = shoulder + (palm - shoulder) * 0.50 + vector((0, 8))
                    wrist = palm - forearm * 7
                    for index, point in enumerate((elbow, wrist, palm), 1):
                        poses[index] += (point - poses[index]) * weight
                if ready and side == "R":
                    shoulder = poses[0]
                    heading = HEADING[self.direction]
                    if dash:
                        palm = shoulder - forward * 17 + vector((0, 16))
                        elbow = shoulder - forward * 10 + vector((0, 10))
                        wrist = palm + forward * 6 - vector((0, 3))
                    else:
                        blade = vector((math.cos(heading - 2.4), math.sin(heading - 2.4)))
                        palm = shoulder + blade * 14 + vector((0, 4))
                        elbow = shoulder + (palm - shoulder) * .45 + vector((0, 16))
                        wrist = palm - blade * 6 + vector((0, 2))
                    for index, point in enumerate((elbow, wrist, palm), 1):
                        poses[index] += (point - poses[index]) * weight
            posed[kind, side] = (source, poses, cutouts)
        for kind, side in (("arm", far), ("leg", far), ("leg", near)):
            if layer == "upper" and kind == "leg" or layer == "legs" and kind != "leg":
                continue
            paint_limb(canvas, kind, *posed[kind, side], shade=0.76 if side == far else 1.0)
        if layer == "legs":
            return canvas, None, False
        target_neck, target_pelvis = neck + shift["neck"], pelvis + shift["pelvis"]
        over(canvas, solid(circle_path(target_neck, target_pelvis, 12, 13), (0.25, 0.16, 0.13)))
        phase = math.tau * (frame - 1) / FRAME_COUNT
        trailing = ((-6 * forward_x * lean + math.cos(angle) * 3 * weight, -2 * weight) if attack
                    else ((0, -4) if self.direction in ("S", "N") else (-5, -5)))
        if running:
            trailing = (-13 * travel[0], -5 - 4 * travel[1])
        if ready:
            trailing = (-10 * float(forward[0]) * weight, -4 * weight)
        over(canvas, coat_warp(self.coat, neck, pelvis, target_neck, target_pelvis,
                               (trailing[0] * (1 + 0.25 * math.sin(2 * phase)), trailing[1])))
        paint_limb(canvas, "arm", *posed["arm", near], shade=1.0)
        head = vector(self.registration["head"])
        head_axis = head + vector((0, -30))
        over(canvas, transform(self.head, head, head_axis, head + shift["head"],
                               head_axis + shift["head_tip"], stretch=False))
        wrist, palm = posed["arm", "R"][1][2:]
        return canvas, wrist * 0.3 + palm * 0.7, behind and not attack


def straight_rgba(premultiplied):
    result = np.empty_like(premultiplied)
    result[..., 3:] = premultiplied[..., 3:]
    result[..., :3] = np.divide(premultiplied[..., :3], premultiplied[..., 3:],
                                out=np.zeros_like(premultiplied[..., :3]),
                                where=premultiplied[..., 3:] > 0.001)
    return np.rint(np.clip(result, 0, 1) * 255).astype(np.uint8)


def ensure_hand(picture, hand):
    """Keep the exported attach point on the visible artwork near the palm."""
    distances = np.linalg.norm(GRID - hand, axis=-1)
    best = np.unravel_index(np.argmin(np.where(picture[..., 3] >= 128, distances, np.inf)), distances.shape)
    if distances[best] > 9:
        raise ValueError(f"Glove registration at {hand} missed the sprite by {distances[best]:.1f}px")
    return [round(float(value), 2) for value in (hand if distances[best] < 1.0 else GRID[best])]


def pose_samples(scene, rig, turntable):
    samples = {}
    rig.animation_data.action = None
    for bone in rig.pose.bones:
        bone.matrix_basis.identity()
    for direction, yaw in DIRECTIONS.items():
        turntable.rotation_euler.z = math.radians(yaw)
        bpy.context.view_layer.update()
        rest = projected_rig(scene, rig)
        samples[direction] = (rest, {})
    for clip in CLIPS:
        select_action(rig, bpy.data.actions[f"Aether {clip}"])
        for direction, yaw in DIRECTIONS.items():
            turntable.rotation_euler.z = math.radians(yaw)
            poses = samples[direction][1][clip] = []
            for frame in range(1, FRAME_COUNT + 1):
                scene.frame_set(frame)
                poses.append(projected_rig(scene, rig))
    return samples


def preview(clip, views, frame):
    tile, gap, start, top = 128, 7, 16, 41
    preview = np.full((189, 2 * start + 8 * tile + 7 * gap, 3), (23, 30, 41), dtype=np.uint8)
    ink = (238, 223, 185)
    draw_text(preview, ("RUN" if clip == SHOULDER_CLIP else clip.upper()), start, 13, 2, ink)
    for index, direction in enumerate(REVIEW_ORDER):
        x = start + index * (tile + gap)
        rgba = views[direction][frame].astype(np.float32) / 255
        rgb = (rgba[..., :3] * rgba[..., 3:]).reshape(tile, 2, tile, 2, 3).mean(axis=(1, 3))
        alpha = rgba[..., 3:].reshape(tile, 2, tile, 2, 1).mean(axis=(1, 3))
        preview[top:top + tile, x:x + tile] = np.rint(255 * rgb + (38, 48, 60) * (1 - alpha))
        draw_text(preview, direction, x + (tile - 6 * len(direction)) // 2, 176, 1, ink)
    return preview


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", required=True, type=Path)
    parser.add_argument("--shoulder-only", action="store_true")
    parser.add_argument("--moving-sword-only", action="store_true")
    parser.add_argument("--attacks-only", action="store_true")
    parser.add_argument("--sword-ready-only", action="store_true")
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
    target = args.output.resolve()
    target.mkdir(parents=True, exist_ok=True)
    scene = bpy.context.scene
    rig = bpy.data.objects["Mannequin rig"]
    turntable = bpy.data.objects["Direction turntable"]
    samples = pose_samples(scene, rig, turntable)
    print("Approved camera and pivot:", scene.camera.data.type, project(scene, (0, 0, 0)), flush=True)
    rigs = {direction: ArtRig(direction) for direction in DIRECTIONS}
    if args.moving_sword_only:
        for direction, renderer in rigs.items():
            rest, poses = samples[direction]
            for action in ("Run", *SWORD_ACTIONS):
                layer = "legs" if action == "Run" else "upper"
                track = poses["Run"] if layer == "legs" else [rest] * ATTACK_FRAMES
                frames = [straight_rgba(renderer.frame(action, rest, pose, i, layer)[0])
                          for i, pose in enumerate(track, 1)]
                write_png(target / f"aether_{action.lower()}_{direction.lower()}_{layer}.png",
                          np.concatenate(frames, axis=1))
        return
    if args.sword_ready_only:
        clips = dict.fromkeys(SWORD_READY, 48)
    elif args.attacks_only:
        clips = dict.fromkeys(SWORD_ACTIONS, 48)
    else:
        clips = {SHOULDER_CLIP: CLIPS["Run"]} if args.shoulder_only else SPRITE_CLIPS
    for clip, fps in clips.items():
        views = {}
        attack = clip in SWORD_ACTIONS
        one_shot = attack or clip in SWORD_READY
        count = ATTACK_FRAMES if attack else SWORD_READY.get(clip, FRAME_COUNT)
        for direction, renderer in rigs.items():
            rest, poses = samples[direction]
            images, metadata = [], []
            source_clip = "Run" if clip == SHOULDER_CLIP else clip
            track = [rest] * count if one_shot else poses[source_clip]
            for frame, pose in enumerate(track, 1):
                rgba, palm, behind = renderer.frame(clip, rest, pose, frame)
                picture = straight_rgba(rgba)
                alpha = picture[..., 3]
                edges = (alpha[0], alpha[-1], alpha[:, 0], alpha[:, -1])
                if not alpha.any() or any(edge.any() for edge in edges):
                    raise ValueError(f"{clip} {direction} {frame}: empty or clipped sprite")
                images.append(picture)
                metadata.append({"hand": ensure_hand(picture, palm), "weapon_behind": bool(behind), "impact": False})
            distinct = len({image.tobytes() for image in images})
            if distinct < count - int(one_shot):
                raise ValueError(f"{clip} {direction}: duplicate frames")
            file = target / f"aether_{clip.lower()}_{direction.lower()}"
            write_png(file.with_suffix(".png"), np.concatenate(images, axis=1))
            file.with_suffix(".json").write_text(json.dumps({
                "anim": clip.lower(), "dir": direction.lower(), "fps": fps, "loop": not one_shot,
                "frame_size": [SIZE, SIZE], "anchor": ANCHOR, "frames": metadata,
            }, indent=2) + "\n", encoding="utf-8")
            views[direction] = images
            print(f"{clip} {direction}: {len(images)} frames at {fps} FPS", flush=True)
        if one_shot:
            continue
        for mirror, source in MIRRORED_DIRECTIONS.items():
            views[mirror] = [np.fliplr(image) for image in views[source]]
        previews = [preview(clip, views, frame) for frame in range(FRAME_COUNT)]
        write_png(target / f"aether_{clip.lower()}_preview_still.png", previews[-1 if clip != "Idle" else 2])
        write_animated_png(target / f"aether_{clip.lower()}_preview.png", previews, fps)


if __name__ == "__main__":
    main()
