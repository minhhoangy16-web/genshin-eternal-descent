# Renders front / right / back / left / 35-degree previews of the Aether object to PNG.
# Run in Blender's Python console:
#   exec(open(r"D:\GENSHIN ETERNAL DESCENT\assets\characters\aether\source\model3d\render_preview.py", encoding="utf-8").read())
import bpy, math, os
from mathutils import Vector

FOLDER = r"D:\GENSHIN ETERNAL DESCENT\assets\characters\aether\source\model3d"
scene = bpy.context.scene
obj = bpy.data.objects["Aether"]
h = obj.dimensions.z

cam_data = bpy.data.cameras.get("PreviewCam") or bpy.data.cameras.new("PreviewCam")
cam_data.type = "ORTHO"
cam_data.ortho_scale = h * 1.15
cam = bpy.data.objects.get("PreviewCam") or bpy.data.objects.new("PreviewCam", cam_data)
if cam.name not in scene.collection.objects:
    scene.collection.objects.link(cam)
scene.camera = cam

scene.render.engine = "BLENDER_WORKBENCH"
shading = scene.display.shading
shading.light = "STUDIO"
shading.color_type = "TEXTURE"
shading.show_backface_culling = False
scene.render.resolution_x = 512
scene.render.resolution_y = 512
scene.render.film_transparent = True
scene.render.image_settings.file_format = "PNG"
scene.render.image_settings.color_mode = "RGBA"

target = Vector((0, 0, h * 0.5))
# glTF front (+Z) becomes Blender -Y after import
views = {"front": (0, 0), "right": (90, 0), "back": (180, 0), "left": (270, 0), "top35_se": (45, 35)}
for name, (yaw, pitch) in views.items():
    y = math.radians(yaw); p = math.radians(pitch)
    d = Vector((math.sin(y) * math.cos(p), -math.cos(y) * math.cos(p), math.sin(p)))
    cam.location = target + d * 3.0
    cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = os.path.join(FOLDER, f"preview_{name}.png")
    bpy.ops.render.render(write_still=True)
print("previews written")
