"""Create the game's original stylized gold sword mesh and its Godot sprite."""

import argparse
from pathlib import Path
import sys

import bpy


def color(name, rgb):
    material = bpy.data.materials.new(name)
    material.diffuse_color = (*rgb, 1)
    if material.node_tree is None:
        material.use_nodes = True
    nodes = material.node_tree.nodes
    nodes.clear()
    emission = nodes.new("ShaderNodeEmission")
    emission.inputs["Color"].default_value = (*rgb, 1)
    material.node_tree.links.new(emission.outputs[0], nodes.new("ShaderNodeOutputMaterial").inputs["Surface"])
    return material


def mesh(name, points, faces, colors, slots):
    data = bpy.data.meshes.new(name)
    data.from_pydata(points, [], faces)
    data.update()
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    for material in colors:
        data.materials.append(material)
    for face, slot in zip(data.polygons, slots):
        face.material_index = slot
    return obj


def prism(name, outline, z, thickness, upper, edge):
    n = len(outline)
    points = [(x, y, layer) for layer in (z - thickness, z) for x, y in outline]
    faces = [tuple(reversed(range(n))), tuple(range(n, 2 * n))]
    for i in range(n):
        j = (i + 1) % n
        faces.append((i, j, j + n, i + n))
    return mesh(name, points, faces, (upper, edge), [1, 0] + [1] * n)


def blade(materials):
    # A ridge and two bevels make the blade read at the game's half scale.
    profiles = [(42, 5.5, 2), (54, 8.6, 3.8), (111, 4.8, 3.0),
                (138, 2.8, 1.9), (150, 0, 0.4)]
    points = []
    for x, width, height in profiles:
        points.extend(((x, width, 0), (x, width * 0.54, height * 0.62), (x, 0, height),
                       (x, -width * 0.55, height * 0.58), (x, -width, 0), (x, 0, -height)))
    faces, indices = [(5, 4, 3, 2, 1, 0)], [4]
    for station in range(len(profiles) - 1):
        offset = station * 6
        for strip, index in enumerate((0, 1, 2, 3, 4, 4)):
            following = (strip + 1) % 6
            faces.append(tuple(offset + corner for corner in (strip, following, following + 6, strip + 6)))
            indices.append(index)
    faces.append(tuple(range(24, 30)))
    indices.append(4)
    mesh("Faceted gold blade", points, faces, materials, indices)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", required=True, type=Path)
    options = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
    output = options.output.resolve()
    output.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    dark = color("Deep umber", (0.12, 0.055, 0.022))
    brass = color("Old gold", (0.55, 0.24, 0.055))
    gold = color("Honey gold", (0.94, 0.57, 0.19))
    bright = color("Pale bevel", (1, 0.85, 0.48))
    cream = color("Ivory facets", (1, 0.96, 0.74))
    leather = color("Umber grip", (0.22, 0.12, 0.095))
    wrap = color("Banded leather", (0.42, 0.245, 0.17))
    teal = color("Blue enamel", (0.055, 0.27, 0.35))
    reflection = color("Enamel glint", (0.32, 0.75, 0.79))
    prism("Blade silhouette", [(39, 6.8), (54, 10), (112, 6),
          (139, 3.8), (152, 0), (139, -3.8), (112, -6), (54, -10), (39, -6.8)], -0.3, 1.0, dark, dark)
    blade((cream, gold, bright, brass, dark))
    prism("Grip and tang", [(9, 3.8), (35, 3.8), (37, 0), (35, -3.8), (9, -3.8)], 2.0, 4.0, leather, dark)
    for x in (14, 18, 22, 26, 30):
        prism("Grip binding", [(x, -3.7), (x + 1.8, -3.7), (x + 4.0, 3.7), (x + 2.0, 3.7)],
              2.3, 0.5, wrap, leather)
    prism("Pommel", [(4, 0), (9, 5.5), (14, 3.9), (14, -3.9), (9, -5.5)], 3.3, 5.4, brass, dark)
    prism("Pommel facet", [(5.4, 0), (9, 4), (12.5, 2.8), (12.5, -2.8), (9, -4)], 3.5, 0.3, bright, gold)
    guard = [(28, 0), (31, 7), (36, 11), (39, 19), (45, 18), (43, 12), (49, 5),
             (51, 0), (49, -5), (43, -12), (45, -18), (39, -19), (36, -11), (31, -7)]
    prism("Swept crossguard", guard, 4.1, 7.6, dark, dark)
    inner = [(40 + (x - 40) * 0.86, y * 0.86) for x, y in guard]
    prism("Gold crossguard faces", inner, 4.5, 1, gold, brass)
    for sign in (-1, 1):
        prism("Crossguard inlay", [(35, sign * 5), (39, sign * 10), (40, sign * 15), (42, sign * 15),
              (41, sign * 9), (46, sign * 4)], 4.65, 0.2, brass, brass)
    gem = [(36, 0), (41, 4.5), (49, 0), (41, -4.5)]
    prism("Blue enamel diamond", gem, 5.2, 1.5, teal, dark)
    prism("Enamel highlight", [(36.7, 0), (41, 3.8), (46, 0.25), (41, -0.8)],
          5.4, 0.18, reflection, teal)
    for x, length in ((59, 11), (75, 8), (88, 5)):
        # Centered engraved diamonds follow the facet's gradual taper.
        z = 4.05 - (x - 54) * 0.012
        prism("Blade engraving", [(x, 0), (x + length * .45, 1.45), (x + length, 0),
              (x + length * .45, -1.45)], z, 0.12, brass, gold)

    camera_data = bpy.data.cameras.new("Sprite orthographic camera")
    camera_data.type = "ORTHO"
    camera_data.ortho_scale = 192
    camera_data.clip_end = 600
    camera = bpy.data.objects.new(camera_data.name, camera_data)
    bpy.context.collection.objects.link(camera)
    camera.location = (96, 0, 215)
    scene.camera = camera
    scene["Grip in 192 × 64 sprite"] = [24, 32]
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 16
    scene.cycles.device = "CPU"
    scene.render.resolution_x, scene.render.resolution_y = 192, 64
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.view_settings.view_transform = "Standard"
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == "VIEW_3D":
                area.spaces.active.region_3d.view_perspective = "CAMERA"
                area.spaces.active.shading.color_type = "MATERIAL"
                area.spaces.active.overlay.show_overlays = False
    scene.render.filepath = "//sword.png"
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(output / "golden_sword.blend"))
    bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    main()
