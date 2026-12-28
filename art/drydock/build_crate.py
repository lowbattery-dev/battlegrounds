# A lighter copy of the army crate for the yard, where real-size boxes stand by the hundred. It keeps the
# scan's unwrapping and wears the same pictures (no material in the file). Run from the repo root:
#   blender -b --factory-startup -t 2 -P art/drydock/build_crate.py -- game/art/world/props/crate.glb game/art/yard/props/army_crate.glb
import bpy, sys, os
from mathutils import Matrix, Vector

source, target = sys.argv[sys.argv.index("--") + 1:][:2]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.abspath(source))
parts = [o for o in bpy.context.scene.objects if o.type == "MESH"]
for o in bpy.context.scene.objects:
    o.select_set(o in parts)
bpy.context.view_layer.objects.active = parts[0]
bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
if len(parts) > 1:
    bpy.ops.object.join()
o = bpy.context.view_layer.objects.active
mesh = o.data
mesh.calc_loop_triangles()
have = len(mesh.loop_triangles)
m = o.modifiers.new("less", "DECIMATE")
m.ratio = min(1.0, 170.0 / have)
bpy.ops.object.modifier_apply(modifier=m.name)
lo = Vector([min(v.co[i] for v in mesh.vertices) for i in range(3)])
hi = Vector([max(v.co[i] for v in mesh.vertices) for i in range(3)])
mesh.transform(Matrix.Translation((-(lo.x + hi.x) / 2, -(lo.y + hi.y) / 2, -lo.z)))
mesh.calc_loop_triangles()
print("crate", have, "->", len(mesh.loop_triangles), "triangles, size", tuple(round(v, 3) for v in hi - lo))
bpy.ops.export_scene.gltf(filepath=os.path.abspath(target), export_materials="NONE", export_format="GLB")
