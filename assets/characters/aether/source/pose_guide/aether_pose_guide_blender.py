"""Create or render the editable neutral pose guide in Blender."""

import argparse
import math
from pathlib import Path
import struct
import sys
import zlib

import bpy
from bpy_extras.object_utils import world_to_camera_view
from mathutils import Vector
import numpy as np


SIZE = 256
ANCHOR = (128, 236)
ELEVATION = 35
DIRECTIONS = {"S": 0, "SE": 45, "E": 90, "NE": 135, "N": 180}
MIRRORED_DIRECTIONS = {"SW": "SE", "W": "E", "NW": "NE"}
REVIEW_ORDER = ("E", "SE", "S", "SW", "W", "NW", "N", "NE")
HEIGHT = 1.76
HEAD_HEIGHT = 0.32
ROOT_NAME = "Direction turntable"


def material(name, color):
    result = bpy.data.materials.new(name)
    result.diffuse_color = (*color, 1)
    if result.node_tree is None:
        result.use_nodes = True
    surface = result.node_tree.nodes.get("Principled BSDF")
    surface.inputs["Base Color"].default_value = (*color, 1)
    surface.inputs["Roughness"].default_value = 0.74
    return result


def bone_parent(obj, rig, bone_name, surface):
    world_matrix = obj.matrix_world.copy()
    obj.parent = rig
    obj.parent_type = "BONE"
    obj.parent_bone = bone_name
    obj.matrix_world = world_matrix
    obj.data.materials.append(surface)
    for polygon in obj.data.polygons:
        polygon.use_smooth = True


def ellipsoid(name, center, radii, rig, bone, surface):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=16, location=center)
    obj = bpy.context.object
    obj.name = name
    obj.scale = radii
    bpy.context.view_layer.update()
    bone_parent(obj, rig, bone, surface)
    return obj


def loft(name, bottom, top, rings, rig, bone, surface, *, horizontal_sections=False):
    """Build a rounded solid around a limb or torso axis."""
    bottom, top = Vector(bottom), Vector(top)
    axis = Vector((0, 0, 1)) if horizontal_sections else (top - bottom).normalized()
    horizontal = (Vector((1, 0, 0)) - axis * axis.x).normalized()
    depth = axis.cross(horizontal)
    sides = 24
    vertices = []
    for fraction, width, thickness in rings:
        center = bottom.lerp(top, fraction)
        for index in range(sides):
            angle = math.tau * index / sides
            vertices.append(center + horizontal * (width * math.cos(angle))
                            + depth * (thickness * math.sin(angle)))
    faces = [tuple(reversed(range(sides)))]
    for ring in range(len(rings) - 1):
        start = ring * sides
        for index in range(sides):
            current = start + index
            following = start + (index + 1) % sides
            faces.append((current, following, following + sides, current + sides))
    faces.append(tuple(range(len(vertices) - sides, len(vertices))))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    bone_parent(obj, rig, bone, surface)


def segment(name, start, end, widths, depths, rig, bone, surface):
    rings = [(0, widths[0] * 0.7, depths[0] * 0.7),
             (0.12, widths[0], depths[0]),
             (0.68, widths[1], depths[1]),
             (0.94, widths[2], depths[2]),
             (1, widths[2] * 0.65, depths[2] * 0.65)]
    loft(name, start, end, rings, rig, bone, surface)


def create_mannequin():
    root = bpy.data.objects.new(ROOT_NAME, None)
    bpy.context.collection.objects.link(root)
    root.empty_display_size = 0.10
    rig = bpy.data.objects.new("Mannequin rig", bpy.data.armatures.new("Mannequin skeleton"))
    bpy.context.collection.objects.link(rig)
    rig.parent = root
    rig.show_in_front = True
    bpy.context.view_layer.objects.active = rig
    rig.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")

    def add_bone(name, start, end, parent=None):
        bone = rig.data.edit_bones.new(name)
        bone.head, bone.tail = start, end
        if parent:
            bone.parent = rig.data.edit_bones[parent]
            bone.use_connect = (bone.head - bone.parent.tail).length < 0.0001

    add_bone("pelvis", (0, 0, 0.84), (0, 0, 0.99))
    add_bone("spine", (0, 0, 0.99), (0, 0, 1.38), "pelvis")
    add_bone("neck", (0, 0, 1.38), (0, 0, 1.47), "spine")
    add_bone("head", (0, 0, 1.47), (0, 0, HEIGHT), "neck")
    limbs = {}
    # The mannequin faces local -Y. Its anatomical left is +X in front view.
    for side, sign in (("L", 1), ("R", -1)):
        shoulder = (0.167 * sign, 0, 1.308)
        elbow = (0.225 * sign, 0.010, 1.105)
        wrist = (0.237 * sign, -0.026, 0.905)
        fingertips = (0.229 * sign, -0.044, 0.806)
        hip = (0.092 * sign, 0.012, 0.891)
        knee = (0.099 * sign, -0.014, 0.485)
        ankle = (0.108 * sign, 0.007, 0.103)
        toe = (0.123 * sign, -0.131, 0.042)
        for name, start, end, parent in (
            ("upper_arm", shoulder, elbow, "spine"),
            ("forearm", elbow, wrist, f"upper_arm.{side}"),
            ("hand", wrist, fingertips, f"forearm.{side}"),
            ("thigh", hip, knee, "pelvis"),
            ("shin", knee, ankle, f"thigh.{side}"),
            ("foot", ankle, toe, f"shin.{side}"),
        ):
            add_bone(f"{name}.{side}", start, end, parent)
        limbs[side] = (sign, shoulder, elbow, wrist, hip, knee, ankle)
    bpy.ops.object.mode_set(mode="OBJECT")
    bpy.context.view_layer.update()

    shell = material("Ceramic • blue grey", (0.27, 0.48, 0.55))
    face = material("Ceramic • pale", (0.50, 0.68, 0.69))
    joints = material("Joints • slate", (0.075, 0.14, 0.19))
    marker = material("Orientation • copper", (0.74, 0.35, 0.15))
    dark = material("Face • slate", (0.055, 0.115, 0.15))
    loft("Pelvis", (0, 0.012, 0.81), (0, 0.005, 1.015),
         [(0, 0.076, 0.062), (0.21, 0.12, 0.077), (0.53, 0.139, 0.090),
          (0.84, 0.112, 0.076), (1, 0.087, 0.067)], rig, "pelvis", shell)
    loft("Torso", (0, 0, 0.96), (0, 0, 1.393),
         [(0, 0.092, 0.065), (0.22, 0.103, 0.072), (0.55, 0.132, 0.090),
          (0.82, 0.164, 0.093), (0.91, 0.151, 0.082),
          (1, 0.069, 0.052)], rig, "spine", shell)
    ellipsoid("Neck", (0, 0, 1.413), (0.059, 0.054, 0.071), rig, "neck", joints)
    loft("Head", (0, -0.024, HEIGHT - HEAD_HEIGHT), (0, 0.006, HEIGHT),
         [(0, 0.035, 0.039), (0.09, 0.065, 0.071), (0.24, 0.092, 0.082),
          (0.43, 0.108, 0.098), (0.65, 0.114, 0.102), (0.82, 0.092, 0.087),
          (0.95, 0.048, 0.050), (1, 0.007, 0.007)], rig, "head", face, horizontal_sections=True)
    ellipsoid("Nose", (0, -0.106, 1.557), (0.025, 0.024, 0.028), rig, "head", face)
    for sign in (-1, 1):
        ellipsoid(f"Eye marker {sign:+d}", (0.049 * sign, -0.099, 1.590),
                  (0.023, 0.012, 0.010), rig, "head", dark)
        ellipsoid(f"Ear {sign:+d}", (0.106 * sign, 0.003, 1.567),
                  (0.019, 0.023, 0.035), rig, "head", face)
    ellipsoid("Front marker", (0, -0.086, 1.275), (0.041, 0.018, 0.044), rig, "spine", marker)
    for z in (1.29, 1.22, 1.15):
        ellipsoid(f"Back marker {z}", (0, 0.083, z), (0.025, 0.017, 0.022), rig, "spine", dark)

    for side, (sign, shoulder, elbow, wrist, hip, knee, ankle) in limbs.items():
        ellipsoid(f"Shoulder.{side}", shoulder, (0.068, 0.066, 0.068), rig, f"upper_arm.{side}", joints)
        ellipsoid(f"Elbow.{side}", elbow, (0.047, 0.046, 0.048), rig, f"forearm.{side}", joints)
        ellipsoid(f"Knee.{side}", knee, (0.056, 0.054, 0.058), rig, f"shin.{side}", joints)
        segment(f"Upper arm.{side}", shoulder, elbow, (0.054, 0.049, 0.039),
                (0.057, 0.050, 0.041), rig, f"upper_arm.{side}", shell)
        segment(f"Forearm.{side}", elbow, wrist, (0.049, 0.044, 0.029),
                (0.049, 0.042, 0.030), rig, f"forearm.{side}", shell)
        ellipsoid(f"Hand.{side}", (0.235 * sign, -0.037, 0.857),
                  (0.036, 0.027, 0.059), rig, f"hand.{side}", face)
        segment(f"Thigh.{side}", hip, knee, (0.074, 0.068, 0.052),
                (0.077, 0.068, 0.053), rig, f"thigh.{side}", shell)
        segment(f"Shin.{side}", knee, ankle, (0.056, 0.055, 0.033),
                (0.054, 0.052, 0.034), rig, f"shin.{side}", shell)
        loft(f"Foot.{side}", (0.113 * sign, -0.034, 0), (0.109 * sign, 0.004, 0.134),
             [(0, 0.049, 0.086), (0.17, 0.052, 0.095), (0.39, 0.049, 0.093),
              (0.62, 0.042, 0.063), (0.85, 0.036, 0.039),
              (1, 0.030, 0.031)], rig, f"foot.{side}", joints, horizontal_sections=True)
    return root, rig


def add_area(name, position, energy, size):
    data = bpy.data.lights.new(name, "AREA")
    data.energy = energy
    data.shape = "DISK"
    data.size = size
    light = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(light)
    light.location = position
    light.rotation_euler = (Vector((0, 0, 0.9)) - light.location).to_track_quat("-Z", "Y").to_euler()


def create_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    root, rig = create_mannequin()
    camera = bpy.data.objects.new("Orthographic camera • 35 degrees", bpy.data.cameras.new("35 degree lens"))
    bpy.context.collection.objects.link(camera)
    elevation = math.radians(ELEVATION)
    backward = Vector((0, -math.cos(elevation), math.sin(elevation)))
    up = Vector((0, math.sin(elevation), math.cos(elevation)))
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = 1.78
    camera.location = 6 * backward + (ANCHOR[1] / SIZE - 0.5) * camera.data.ortho_scale * up
    camera.rotation_euler = (-backward).to_track_quat("-Z", "Y").to_euler()
    scene.camera = camera
    add_area("Soft key", (-1.9, -3.2, 4.5), 390, 3.0)
    add_area("Soft fill", (2.8, -1.8, 2.7), 200, 4.0)
    add_area("Rim", (0, 2.5, 3.7), 250, 3.0)
    scene.world = bpy.data.worlds.new("Ambient fill")
    scene.world.color = (0.18, 0.18, 0.18)
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 24
    scene.cycles.use_denoising = True
    scene.render.resolution_x = SIZE
    scene.render.resolution_y = SIZE
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.image_settings.color_depth = "8"
    scene.render.dither_intensity = 0
    scene.view_settings.view_transform = "AgX"
    scene["Pose guide"] = "Front is local -Y. The camera and world-origin foot pivot stay fixed."
    scene["Neutral proportion (heads)"] = HEIGHT / HEAD_HEIGHT
    bpy.ops.object.select_all(action="DESELECT")
    rig.select_set(True)
    bpy.context.view_layer.objects.active = rig
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == "VIEW_3D":
                area.spaces.active.region_3d.view_perspective = "CAMERA"
                area.spaces.active.overlay.show_overlays = False
                area.spaces.active.shading.color_type = "MATERIAL"
    return scene, root


def read_render(path):
    image = bpy.data.images.load(str(path), check_existing=False)
    try:
        pixels = np.empty(image.size[0] * image.size[1] * 4, dtype=np.float32)
        image.pixels.foreach_get(pixels)
        return np.flipud(pixels.reshape(image.size[1], image.size[0], 4))
    finally:
        bpy.data.images.remove(image)


def write_png(path, pixels):
    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data))

    height, width, channels = pixels.shape
    color_type = {3: 2, 4: 6}[channels]
    rows = b"".join(b"\0" + row.tobytes() for row in pixels)
    path.write_bytes(b"\x89PNG\r\n\x1a\n"
                     + chunk(b"IHDR", struct.pack(">2I5B", width, height, 8, color_type, 0, 0, 0))
                     + chunk(b"sRGB", b"\0")
                     + chunk(b"IDAT", zlib.compress(rows))
                     + chunk(b"IEND", b""))


# Compact 5×7 lettering for contact sheet labels. Guides contain no markings.
GLYPHS = {
    "A": (14, 17, 17, 31, 17, 17, 17), "D": (30, 17, 17, 17, 17, 17, 30),
    "E": (31, 16, 16, 30, 16, 16, 31), "G": (14, 17, 16, 23, 17, 17, 14),
    "H": (17, 17, 17, 31, 17, 17, 17), "I": (31, 4, 4, 4, 4, 4, 31),
    "M": (17, 27, 21, 21, 17, 17, 17), "N": (17, 25, 21, 21, 19, 17, 17),
    "O": (14, 17, 17, 17, 17, 17, 14),
    "P": (30, 17, 17, 30, 16, 16, 16), "R": (30, 17, 17, 30, 20, 18, 17),
    "S": (15, 16, 16, 14, 1, 1, 30), "T": (31, 4, 4, 4, 4, 4, 4),
    "U": (17, 17, 17, 17, 17, 17, 14), "W": (17, 17, 17, 21, 21, 21, 10),
    "(": (2, 4, 8, 8, 8, 4, 2), ")": (8, 4, 2, 2, 2, 4, 8), " ": (0, 0, 0, 0, 0, 0, 0),
}


def draw_text(sheet, phrase, x, y, scale, color):
    for char in phrase:
        for row, mask in enumerate(GLYPHS[char]):
            for column in range(5):
                if mask & (16 >> column):
                    left, top = x + column * scale, y + row * scale
                    sheet[top:top + scale, left:left + scale] = color
        x += 6 * scale


def contact_sheet(output, frames):
    margin, gap, top = 24, 12, 62
    width = 2 * margin + len(REVIEW_ORDER) * SIZE + (len(REVIEW_ORDER) - 1) * gap
    sheet = np.full((356, width, 3), (21, 28, 38), dtype=np.uint8)
    paper = np.array((36, 48, 62), dtype=np.float32)
    ivory = (239, 229, 204)
    draw_text(sheet, "AETHER POSE GUIDE", margin, 23, 3, ivory)
    for index, direction in enumerate(REVIEW_ORDER):
        pixels = frames[direction]
        x = margin + index * (SIZE + gap)
        sheet[top - 1:top + SIZE + 1, x - 1:x + SIZE + 1] = (69, 86, 103)
        panel = np.full((SIZE, SIZE, 3), paper, dtype=np.float32)
        anchor_x, anchor_y = ANCHOR
        for start in range(12, SIZE - 12, 8):
            panel[anchor_y, start:start + 4] = (69, 86, 103)
        panel[anchor_y - 3:anchor_y + 4, anchor_x] = (111, 132, 143)
        alpha = pixels[:, :, 3:]
        composite = pixels[:, :, :3] * 255 * alpha + panel * (1 - alpha)
        sheet[top:top + SIZE, x:x + SIZE] = np.rint(composite).astype(np.uint8)
        label = f"{direction} (MIRROR)" if direction in MIRRORED_DIRECTIONS else direction
        label_width = (6 * len(label) - 1) * 2
        draw_text(sheet, label, x + (SIZE - label_width) // 2, 330, 2, ivory)
    write_png(output / "aether_pose_guide_contact_sheet.png", sheet)


def project(scene, point):
    coordinate = world_to_camera_view(scene, scene.camera, Vector(point))
    return coordinate.x * SIZE, (1 - coordinate.y) * SIZE


def render_guides(scene, root, output):
    camera = scene.camera
    backward = camera.matrix_world.to_3x3() @ Vector((0, 0, 1))
    elevation = math.degrees(math.asin(backward.normalized().z))
    if camera.data.type != "ORTHO" or not math.isclose(elevation, ELEVATION, abs_tol=0.01):
        raise RuntimeError(f"Expected an orthographic camera at {ELEVATION}°, got {elevation:.2f}°")
    frames = {}
    measurements = []
    old_rotation = root.rotation_euler.copy()
    old_path = scene.render.filepath
    try:
        for direction, degrees in DIRECTIONS.items():
            root.rotation_euler.z = math.radians(degrees)
            bpy.context.view_layer.update()
            path = output / f"guide_{direction}.png"
            scene.render.filepath = str(path)
            bpy.ops.render.render(write_still=True)
            with path.open("rb") as png:
                header = png.read(26)
            if header[:8] != b"\x89PNG\r\n\x1a\n" or struct.unpack(">2I2B", header[16:]) != (SIZE, SIZE, 8, 6):
                raise RuntimeError(f"{direction}: expected a 256×256 8-bit RGBA PNG")
            pixels = read_render(path)
            alpha = pixels[:, :, 3]
            rows, cols = np.where(alpha >= 0.5)
            if not rows.size or alpha.min() != 0 or alpha.max() != 1:
                raise RuntimeError(f"{direction}: expected an opaque figure with a transparent background")
            left, right, top, bottom = cols.min(), cols.max(), rows.min(), rows.max()
            if alpha[0].any() or alpha[-1].any() or alpha[:, 0].any() or alpha[:, -1].any():
                raise RuntimeError(f"{direction}: clipped silhouette or opaque border")
            anchor = project(scene, (0, 0, 0))
            if not all(abs(actual - target) < 0.01 for actual, target in zip(anchor, ANCHOR)):
                raise RuntimeError(f"{direction}: projected anchor {anchor} differs from {ANCHOR}")
            forward = root.matrix_world.to_3x3() @ Vector((0, -1, 0))
            face_x, face_y = project(scene, forward)
            height = bottom - top + 1
            measurements.append(height)
            print(f"GUIDE {direction:2} yaw={degrees:3} bbox=({left},{top})–({right},{bottom}) "
                  f"height={height} anchor=({anchor[0]:.2f},{anchor[1]:.2f}) "
                  f"forward_screen=({face_x - anchor[0]:+.2f},{face_y - anchor[1]:+.2f})", flush=True)
            frames[direction] = pixels
    finally:
        root.rotation_euler = old_rotation
        scene.render.filepath = old_path
        bpy.context.view_layer.update()
    print(f"GUIDE alpha silhouette height range: {min(measurements)}–{max(measurements)} px", flush=True)
    for direction, source in MIRRORED_DIRECTIONS.items():
        frames[direction] = np.fliplr(frames[source])
        pixels = np.rint(frames[direction] * 255).astype(np.uint8)
        write_png(output / f"guide_{direction}.png", pixels)
        print(f"GUIDE {direction:2} horizontal mirror of {source}", flush=True)
    contact_sheet(output, frames)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--output", type=Path, default=Path(__file__).resolve().parent)
    parser.add_argument("--from-blend", action="store_true", help="Render the already-open pose guide.")
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
    output = args.output.resolve()
    output.mkdir(parents=True, exist_ok=True)
    if args.from_blend:
        scene, root = bpy.context.scene, bpy.data.objects[ROOT_NAME]
    else:
        scene, root = create_scene()
        # Relative path keeps the scene portable to the next workstation.
        scene.render.filepath = "//guide_S.png"
        bpy.context.preferences.filepaths.save_version = 0
        bpy.ops.wm.save_as_mainfile(filepath=str(output / "aether_pose_guide.blend"))
    render_guides(scene, root, output)


if __name__ == "__main__":
    main()
