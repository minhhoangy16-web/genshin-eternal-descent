"""Animate and export the approved Aether mannequin from Blender."""

import argparse
import math
from pathlib import Path
import struct
import sys
import zlib

import bpy
from bpy_extras.anim_utils import action_get_channelbag_for_slot
from mathutils import Matrix, Quaternion, Vector
import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
sys.dont_write_bytecode = True
from aether_pose_guide_blender import (
    ANCHOR, DIRECTIONS, GLYPHS, MIRRORED_DIRECTIONS, REVIEW_ORDER, ROOT_NAME, SIZE,
    draw_text, project, read_render, write_png,
)


CLIPS = {"Idle": 8, "Run": 12}
FRAME_COUNT = 8
RIG_NAME = "Mannequin rig"
# One leg's cycle. The opposite leg plays the same keys four frames later.
# Values are ankle depth, the lowest sole height above ground, and foot pitch.
RUN_FEET = (
    (-0.085, 0.000, -14),
    ( 0.005, 0.000,   0),
    ( 0.158, 0.000,  31),
    ( 0.315, 0.145,  45),
    ( 0.264, 0.235,  52),
    ( 0.028, 0.285,  34),
    (-0.210, 0.177,  11),
    (-0.315, 0.150, -16),
)
RUN_ARM_SWING = (40, 29, 8, -24, -42, -32, -9, 25)
GLYPHS["L"] = (16, 16, 16, 16, 16, 16, 31)


def mesh_points(obj):
    points = np.empty(len(obj.data.vertices) * 3, dtype=np.float32)
    obj.data.vertices.foreach_get("co", points)
    return points.reshape(-1, 3)


def transformed(points, matrix):
    return points @ np.asarray(matrix.to_3x3()).T + np.asarray(matrix.translation)


def at(rotation, position):
    matrix = rotation.to_matrix().to_4x4()
    matrix.translation = position
    return matrix


def lean(degrees, axis="X"):
    axes = {"X": (1, 0, 0), "Y": (0, 1, 0), "Z": (0, 0, 1)}
    return Quaternion(axes[axis], math.radians(degrees))


def knee_position(hip, ankle, upper_length, lower_length, pole):
    direction = ankle - hip
    distance = direction.length
    if not abs(upper_length - lower_length) < distance < upper_length + lower_length:
        raise ValueError(f"Unreachable ankle at {distance:.3f} units")
    direction.normalize()
    bend = (pole - direction * pole.dot(direction)).normalized()
    along = (upper_length ** 2 - lower_length ** 2 + distance ** 2) / (2 * distance)
    return hip + direction * along + bend * math.sqrt(upper_length ** 2 - along ** 2)


class MannequinPose:
    def __init__(self, rig):
        self.rig = rig
        self.rest = {bone.name: bone.matrix_local.copy() for bone in rig.data.bones}
        self.matrices = {}
        self.sole_points = {}
        for side in ("L", "R"):
            foot = bpy.data.objects[f"Foot.{side}"]
            local = rig.matrix_world.inverted() @ foot.matrix_world
            self.sole_points[side] = transformed(mesh_points(foot), local) - np.asarray(
                self.rest[f"foot.{side}"].translation
            )

    def inherited(self, name):
        parent = self.rig.data.bones[name].parent
        if parent is None:
            return self.rest[name].copy()
        return self.matrices[parent.name] @ self.rest[parent.name].inverted() @ self.rest[name]

    def rotate(self, name, rotation, offset=(0, 0, 0)):
        base = self.inherited(name)
        self.matrices[name] = at(rotation @ base.to_quaternion(), base.translation + Vector(offset))

    def aim(self, name, end):
        base = self.inherited(name)
        rotation = base.to_quaternion()
        turn = (rotation @ Vector((0, 1, 0))).rotation_difference((end - base.translation).normalized())
        self.matrices[name] = at(turn @ rotation, base.translation)

    def place_leg(self, side, depth=None, height=0, pitch=0):
        upper, lower, foot = (f"{part}.{side}" for part in ("thigh", "shin", "foot"))
        bones = self.rig.data.bones
        hip = self.inherited(upper).translation
        ankle = self.rest[foot].translation.copy()
        rotation = lean(pitch)
        if depth is None:
            pole = self.rest[lower].translation - self.rest[upper].translation
        else:
            ankle.y = depth
            pole = Vector((0, -1, 0))
        rotated_sole = self.sole_points[side] @ np.asarray(rotation.to_matrix()).T
        ankle.z = height - rotated_sole[:, 2].min()
        knee = knee_position(hip, ankle, bones[upper].length, bones[lower].length, pole)
        self.aim(upper, knee)
        self.aim(lower, ankle)
        self.matrices[foot] = at(rotation @ self.rest[foot].to_quaternion(), ankle)

    def swing_arm(self, side, angle, bend):
        upper, fore, hand = (f"{part}.{side}" for part in ("upper_arm", "forearm", "hand"))
        outward = 1 if side == "L" else -1
        for name, pitch, spread in ((upper, angle, 0.14), (fore, angle - bend, -0.04)):
            origin = self.inherited(name).translation
            theta = math.radians(pitch)
            direction = Vector((outward * spread, math.sin(theta), -math.cos(theta)))
            self.aim(name, origin + direction)
        self.rotate(hand, lean(4))

    def set_pose(self, clip, index):
        self.matrices.clear()
        phase = math.tau * index / FRAME_COUNT
        if clip == "Idle":
            breath = (1 - math.cos(phase)) / 2
            sway = math.sin(phase)
            self.rotate("pelvis", lean(-0.8 * sway, "Y"), (0.009 * sway, 0, -0.015 * (1 - breath)))
            self.rotate("spine", lean(2 * breath - 1))
            self.rotate("neck", lean(-0.7 * breath))
            self.rotate("head", lean(2 * sway, "Z"))
            for side, sign in (("L", 1), ("R", -1)):
                self.place_leg(side)
                self.rotate(f"upper_arm.{side}", lean(sign * (1.7 * breath - 0.5), "Y"))
                self.rotate(f"forearm.{side}", lean(-2.2 * breath))
                self.rotate(f"hand.{side}", lean(1.5 * sway))
        else:
            bounce = (-0.065, -0.110, -0.060, -0.004)[index % 4]
            self.rotate("pelvis", lean(5) @ lean(7 * math.cos(phase), "Z"), (0, -0.025, bounce))
            self.rotate("spine", lean(10) @ lean(-14 * math.cos(phase), "Z"))
            self.rotate("neck", lean(-7))
            self.rotate("head", lean(-4 - 2 * math.sin(2 * phase)))
            for side, offset in (("L", 0), ("R", 4)):
                step = (index + offset) % FRAME_COUNT
                self.place_leg(side, *RUN_FEET[step])
                self.swing_arm(side, RUN_ARM_SWING[step], 72 - 8 * math.cos(phase + offset * math.pi / 4))
        for bone in self.rig.pose.bones:
            parent = bone.parent
            args = {} if parent is None else {
                "parent_matrix": self.matrices[parent.name],
                "parent_matrix_local": self.rest[parent.name],
            }
            local = bone.bone.convert_local_to_pose(
                self.matrices[bone.name], self.rest[bone.name], invert=True, **args
            )
            bone.matrix_basis = local


def select_action(rig, action):
    track = rig.animation_data
    track.action = action
    track.action_slot = action.slots[0]


def build_actions(scene, rig):
    posing = MannequinPose(rig)
    controller = rig.animation_data_create()
    for bone in rig.pose.bones:
        bone.rotation_mode = "QUATERNION"
    for clip, fps in CLIPS.items():
        action = bpy.data.actions.new(f"Aether {clip}")
        action.use_fake_user = True
        action["Export FPS"] = fps
        controller.action = action
        previous = {}
        for index in range(FRAME_COUNT + 1):
            posing.set_pose(clip, index % FRAME_COUNT)
            for bone in rig.pose.bones:
                quaternion = bone.rotation_quaternion.copy()
                if bone.name in previous:
                    quaternion.make_compatible(previous[bone.name])
                    bone.rotation_quaternion = quaternion
                previous[bone.name] = quaternion
                for path in ("location", "rotation_quaternion"):
                    bone.keyframe_insert(data_path=path, frame=index + 1, group=bone.name)
        channelbag = action_get_channelbag_for_slot(action, controller.action_slot)
        for curve in channelbag.fcurves:
            for key in curve.keyframe_points:
                key.interpolation = "LINEAR"
    select_action(rig, bpy.data.actions["Aether Run"])
    scene.render.fps = CLIPS["Run"]
    scene.frame_start = 1
    scene.frame_end = FRAME_COUNT
    scene.frame_set(1)
    scene["Pose actions"] = "Aether Idle at 8 fps and Aether Run at 12 fps. Key 9 closes each cycle."


def verify_floor(clip, scene, root, exact_heights):
    root.rotation_euler.z = 0
    feet = [bpy.data.objects[f"Foot.{side}"] for side in ("L", "R")]
    expected = [(0.0, 0.0)] * FRAME_COUNT
    if clip == "Run":
        expected = [(RUN_FEET[index][1], RUN_FEET[(index + 4) % FRAME_COUNT][1])
                    for index in range(FRAME_COUNT)]
    distances = []
    for frame, targets in enumerate(expected, start=1):
        scene.frame_set(frame)
        floor = tuple(float(transformed(mesh_points(foot), foot.matrix_world)[:, 2].min()) for foot in feet)
        invalid = any(
            abs(actual - target) > 0.002 if exact_heights or target == 0 else actual <= 0.02
            for actual, target in zip(floor, targets)
        )
        if invalid:
            raise RuntimeError(f"{clip} frame {frame}: measured sole heights {floor} differ from {targets}")
        distances.append(floor)
    airborne = [
        frame for frame, contacts in enumerate(distances, start=1)
        if all(height > 0.02 for height in contacts)
    ]
    print(f"{clip}: sole heights L/R (Blender units) {[(round(l, 3), round(r, 3)) for l, r in distances]}")
    print(f"{clip}: airborne frames {airborne}")


def verify_loop(scene, rig, clip):
    scene.frame_set(1)
    start = [bone.matrix.copy() for bone in rig.pose.bones]
    scene.frame_set(FRAME_COUNT + 1)
    error = max(
        abs(actual - expected)
        for bone, original in zip(rig.pose.bones, start)
        for row, expected_row in zip(bone.matrix, original)
        for actual, expected in zip(row, expected_row)
    )
    if error > 0.00001:
        raise RuntimeError(f"{clip}: frame 9 does not close to frame 1 ({error:.6f})")
    print(f"{clip}: loop closure maximum matrix difference {error:.7f}")


def clip_bounds(scene, root, clip):
    anchor = project(scene, (0, 0, 0))
    if any(abs(actual - target) > 0.01 for actual, target in zip(anchor, ANCHOR)):
        raise RuntimeError(f"Invalid camera anchor {anchor}")
    meshes = [(obj, mesh_points(obj)) for obj in scene.objects if obj.type == "MESH"]
    camera_inverse = scene.camera.matrix_world.inverted()
    scale = SIZE / scene.camera.data.ortho_scale
    limits = np.array((float("inf"), float("inf"), -float("inf"), -float("inf")))
    outside = []
    for direction, yaw in DIRECTIONS.items():
        root.rotation_euler.z = math.radians(yaw)
        for frame in range(1, FRAME_COUNT + 1):
            scene.frame_set(frame)
            points = np.concatenate([transformed(coords, camera_inverse @ obj.matrix_world) for obj, coords in meshes])
            x, y = SIZE / 2 + scale * points[:, 0], SIZE / 2 - scale * points[:, 1]
            bounds = np.array((x.min(), y.min(), x.max(), y.max()))
            limits[:2] = np.minimum(limits[:2], bounds[:2])
            limits[2:] = np.maximum(limits[2:], bounds[2:])
            if np.min(bounds[:2]) < 1 or np.max(bounds[2:]) > SIZE - 1:
                outside.append(f"{direction} frame {frame}: {bounds.round(2)}")
    if outside:
        raise RuntimeError(f"{clip}: projected geometry at edge in {', '.join(outside)}")
    print(f"{clip}: geometry bounds across all directions {limits.round(2)}", flush=True)


def render_clip(scene, root, clip, output):
    frames = {}
    for direction, yaw in DIRECTIONS.items():
        root.rotation_euler.z = math.radians(yaw)
        folder = output / "frames" / clip.lower() / direction
        folder.mkdir(parents=True, exist_ok=True)
        frames[direction] = []
        for frame in range(1, FRAME_COUNT + 1):
            scene.frame_set(frame)
            path = folder / f"{frame:02d}.png"
            scene.render.filepath = str(path)
            bpy.ops.render.render(write_still=True)
            with path.open("rb") as file:
                header = file.read(26)
            if header[:8] != b"\x89PNG\r\n\x1a\n" or struct.unpack(">2I2B", header[16:]) != (SIZE, SIZE, 8, 6):
                raise RuntimeError(f"{path}: expected a 256 × 256 8-bit RGBA PNG")
            image = read_render(path)
            alpha = image[..., 3]
            if not alpha.any() or any(edge.any() for edge in (alpha[0], alpha[-1], alpha[:, 0], alpha[:, -1])):
                raise RuntimeError(f"{path}: silhouette missing or clipped in the rendered PNG")
            frames[direction].append(image)
        if len({frame.tobytes() for frame in frames[direction]}) != FRAME_COUNT:
            raise RuntimeError(f"{clip} {direction}: identical sampled frames")
    for mirror, source in MIRRORED_DIRECTIONS.items():
        frames[mirror] = [np.fliplr(frame) for frame in frames[source]]
    return frames


def review_sheet(clip, headings, frames):
    tile = SIZE // 2
    margin, gap, y = 16, 6, 47
    width = 2 * margin + tile * len(frames) + gap * (len(frames) - 1)
    sheet = np.full((195, width, 3), (21, 28, 38), dtype=np.uint8)
    ivory = (239, 229, 204)
    draw_text(sheet, f"AETHER {clip.upper()}", margin, 15, 3, ivory)
    background = np.full((tile, tile, 3), (36, 48, 62), dtype=np.float32)
    background[ANCHOR[1] // 2, 6:tile - 6] = (62, 79, 94)
    for index, (heading, image) in enumerate(zip(headings, frames)):
        x = margin + index * (tile + gap)
        alpha = image[..., 3:]
        premultiplied = (image[..., :3] * alpha * 255).reshape(tile, 2, tile, 2, 3).mean(axis=(1, 3))
        opacity = alpha.reshape(tile, 2, tile, 2, 1).mean(axis=(1, 3))
        sheet[y:y + tile, x:x + tile] = np.rint(premultiplied + background * (1 - opacity)).astype(np.uint8)
        label_width = (6 * len(heading) - 1)
        draw_text(sheet, heading, x + (tile - label_width) // 2, 181, 1, ivory)
    return sheet


def write_animated_png(path, frames, fps):
    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data))

    height, width, _ = frames[0].shape
    with path.open("wb") as file:
        file.write(b"\x89PNG\r\n\x1a\n")
        file.write(chunk(b"IHDR", struct.pack(">2I5B", width, height, 8, 2, 0, 0, 0)))
        file.write(chunk(b"sRGB", b"\0"))
        file.write(chunk(b"acTL", struct.pack(">2I", len(frames), 0)))
        sequence = 0
        for index, frame in enumerate(frames):
            control = struct.pack(">5I2H2B", sequence, width, height, 0, 0, 1, fps, 0, 0)
            file.write(chunk(b"fcTL", control))
            sequence += 1
            rows = b"".join(b"\0" + row.tobytes() for row in frame)
            data = zlib.compress(rows)
            if index == 0:
                file.write(chunk(b"IDAT", data))
            else:
                file.write(chunk(b"fdAT", struct.pack(">I", sequence) + data))
                sequence += 1
        file.write(chunk(b"IEND", b""))


def export_previews(clip, fps, frames, output):
    previews = [review_sheet(clip, REVIEW_ORDER, [frames[d][index] for d in REVIEW_ORDER])
                for index in range(FRAME_COUNT)]
    write_animated_png(output / f"{clip.lower()}_8_directions.png", previews, fps)
    labels = ("I", "II", "III", "IV", "V", "VI", "VII", "VIII")
    GLYPHS["V"] = (17, 17, 17, 17, 17, 10, 4)
    write_png(output / f"{clip.lower()}_side_frames.png", review_sheet(clip, labels, frames["E"]))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, default=Path(__file__).resolve().parent)
    parser.add_argument("--from-actions", action="store_true", help="Export the actions in the open animation blend.")
    parser.add_argument("--check-only", action="store_true", help="Validate the poses without rendering.")
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
    scene, rig, root = bpy.context.scene, bpy.data.objects[RIG_NAME], bpy.data.objects[ROOT_NAME]
    output = args.output.resolve()
    output.mkdir(parents=True, exist_ok=True)
    if not args.from_actions:
        build_actions(scene, rig)
    original_rotation = root.rotation_euler.copy()
    original_path = scene.render.filepath
    for clip in CLIPS:
        action = bpy.data.actions[f"Aether {clip}"]
        select_action(rig, action)
        verify_loop(scene, rig, clip)
        verify_floor(clip, scene, root, exact_heights=not args.from_actions)
        clip_bounds(scene, root, clip)
    root.rotation_euler = original_rotation
    select_action(rig, bpy.data.actions["Aether Run"])
    scene.render.fps = CLIPS["Run"]
    scene.frame_set(1)
    if args.check_only:
        return
    if not args.from_actions:
        scene.render.filepath = "//frames/run/S/01.png"
        bpy.context.preferences.filepaths.save_version = 0
        bpy.ops.wm.save_as_mainfile(filepath=str(output / "aether_idle_run_pose_guide.blend"))
    try:
        for clip, fps in CLIPS.items():
            select_action(rig, bpy.data.actions[f"Aether {clip}"])
            scene.render.fps = fps
            frames = render_clip(scene, root, clip, output)
            export_previews(clip, fps, frames, output)
    finally:
        root.rotation_euler = original_rotation
        scene.render.filepath = original_path
        select_action(rig, bpy.data.actions["Aether Run"])
        scene.render.fps = CLIPS["Run"]
        scene.frame_set(1)


if __name__ == "__main__":
    main()
