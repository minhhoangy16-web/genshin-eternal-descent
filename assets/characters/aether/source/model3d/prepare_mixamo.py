# Aether v4 — prepare the fixed model for Mixamo auto-rigging.
# Run inside Blender (Scripting tab > Python console):
#   exec(open(r"D:\GENSHIN ETERNAL DESCENT\assets\characters\aether\source\model3d\prepare_mixamo.py").read())
# Input : aether_v4_fixed.glb   (one braid, cape, chibi proportions, recoloured)
# Output: aether_v4_fixed.blend (editable source)
#         aether_v4_mixamo.fbx  (light mesh with embedded texture, upload this to Mixamo)
#         prepare_mixamo_log.txt
import bpy, bmesh, os

FOLDER = r"D:\GENSHIN ETERNAL DESCENT\assets\characters\aether\source\model3d"
SRC = os.path.join(FOLDER, "aether_v4_fixed.glb")
TARGET_TRIS = {"Body": 45000, "Braid": 6000}   # Cape is already light and is kept as is
log = []

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
log.append("imported: " + ", ".join(f"{o.name}={len(o.data.polygons)}" for o in meshes))

depsgraph = bpy.context.evaluated_depsgraph_get()
for o in meshes:
    # weld vertices that were split along texture seams
    bm = bmesh.new(); bm.from_mesh(o.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bm.to_mesh(o.data); bm.free()
    base = o.name.split(".")[0]
    if base in TARGET_TRIS:
        tris = sum(len(p.vertices) - 2 for p in o.data.polygons)
        mod = o.modifiers.new("Decimate", "DECIMATE")
        mod.ratio = min(1.0, TARGET_TRIS[base] / max(tris, 1))
        depsgraph = bpy.context.evaluated_depsgraph_get()
        new_mesh = bpy.data.meshes.new_from_object(o.evaluated_get(depsgraph))
        o.modifiers.remove(mod)
        old = o.data; o.data = new_mesh; bpy.data.meshes.remove(old)
    for p in o.data.polygons:
        p.use_smooth = True
    log.append(f"{o.name}: {len(o.data.polygons)} faces after cleanup")

# join everything into one object called Aether (Mixamo expects one character)
body = next(o for o in meshes if o.name.startswith("Body"))
for o in bpy.context.scene.objects:
    o.select_set(o in meshes)
bpy.context.view_layer.objects.active = body
with bpy.context.temp_override(active_object=body, selected_editable_objects=meshes, selected_objects=meshes):
    bpy.ops.object.join()
body.name = "Aether"
body.data.name = "Aether"
log.append(f"joined: {len(body.data.polygons)} faces, {len(body.data.vertices)} vertices")
dims = body.dimensions
log.append(f"size (m): x={dims.x:.3f} y={dims.y:.3f} z={dims.z:.3f}")

bpy.ops.wm.save_as_mainfile(filepath=os.path.join(FOLDER, "aether_v4_fixed.blend"))
bpy.ops.export_scene.fbx(
    filepath=os.path.join(FOLDER, "aether_v4_mixamo.fbx"),
    use_selection=False, object_types={"MESH"},
    path_mode="COPY", embed_textures=True,
    mesh_smooth_type="FACE", add_leaf_bones=False,
)
log.append("saved aether_v4_fixed.blend and aether_v4_mixamo.fbx")
with open(os.path.join(FOLDER, "prepare_mixamo_log.txt"), "w", encoding="utf-8") as f:
    f.write("\n".join(log))
print("\n".join(log))
