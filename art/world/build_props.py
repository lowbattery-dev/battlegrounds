# Reduces the CC0 photo-scanned props to game size and writes them as .glb files.
# Each prop ends up standing on the origin, long side along x, with 512 px textures.
# Run from the repo root:
#   blender -b --factory-startup -t 3 -P art/world/build_props.py -- downloads/polyhaven/models game/art/world/props
import bpy, sys, os, re
from mathutils import Matrix, Vector

src, out = sys.argv[sys.argv.index("--") + 1:][:2]
os.makedirs(out, exist_ok=True)

# name: (model, objects to keep (regex), triangles, texture size)
PROPS = {
    "barrel": ("barrel_03", ".", 700, 512),
    "barrel_old": ("Barrel_02", ".", 700, 512),
    "crate": ("wooden_military_crate", "crate$|lid", 300, 512),
    "ammo_box": ("ammo_box", ".", 350, 512),
    "toolbox": ("metal_toolbox", "toolbox$|lid|handle$", 600, 512),
    "jerrycan": ("metal_jerrycan_green", ".", 600, 512),
    "boulder": ("boulder_01", ".", 380, 1024),
    "barrier": ("concrete_road_barrier", ".", 420, 512),
    "wall_lamp": ("industrial_wall_lamp", ".", 500, 512),
    "table": ("WoodenTable_03", ".", 900, 512),
}
only = sys.argv[sys.argv.index("--") + 3:]

for name, (model, keep, triangles, size) in PROPS.items():
    if only and name not in only:
        continue
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.abspath(f"{src}/{model}/{model}.gltf"))
    parts = [o for o in bpy.context.scene.objects if o.type == "MESH" and re.search(keep, o.name)]
    for o in bpy.context.scene.objects:
        o.select_set(o in parts)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
    bpy.ops.object.make_single_user(object=True, obdata=True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if len(parts) > 1:
        bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    mesh = o.data

    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.remove_doubles(threshold=0.0004)
    bpy.ops.mesh.quads_convert_to_tris()
    bpy.ops.object.mode_set(mode="OBJECT")
    mesh.calc_loop_triangles()
    have = len(mesh.loop_triangles)
    if have > triangles:
        m = o.modifiers.new("less", "DECIMATE")
        m.ratio = triangles / have
        bpy.ops.object.modifier_apply(modifier=m.name)
    bpy.ops.object.shade_smooth_by_angle(angle=1.05)

    xs = [v.co.x for v in mesh.vertices]
    ys = [v.co.y for v in mesh.vertices]
    if max(ys) - min(ys) > (max(xs) - min(xs)) * 1.15:
        mesh.transform(Matrix.Rotation(1.5707963, 4, "Z"))
    lo = Vector([min(v.co[i] for v in mesh.vertices) for i in range(3)])
    hi = Vector([max(v.co[i] for v in mesh.vertices) for i in range(3)])
    mesh.transform(Matrix.Translation((-(lo.x + hi.x) / 2, -(lo.y + hi.y) / 2, -lo.z)))

    for image in bpy.data.images:
        # The crate comes in a red-brown stain; army crates here are a faded olive.
        if name == "crate" and "diff" in image.name.lower():
            import numpy
            px = numpy.empty(len(image.pixels), dtype=numpy.float32)
            image.pixels.foreach_get(px)
            rgb = px.reshape(-1, 4)
            light = rgb[:, 0:3] @ numpy.array([0.3, 0.59, 0.11], dtype=numpy.float32)
            rgb[:, 0:3] = rgb[:, 0:3] * 0.3 + light[:, None] * numpy.array([0.66, 0.73, 0.52], dtype=numpy.float32)
            image.pixels.foreach_set(px)
            image.pack()
        if image.size[0] > size:
            image.scale(size, size)
            image.pack()
    o.name = name
    mesh.name = name
    mesh.calc_loop_triangles()
    for other in bpy.context.scene.objects:
        other.select_set(other == o)
    bpy.ops.export_scene.gltf(filepath=os.path.abspath(f"{out}/{name}.glb"), export_format="GLB",
                              use_selection=True, export_image_format="JPEG", export_jpeg_quality=88,
                              export_tangents=True, export_yup=True)
    d = hi - lo
    print("PROP", name, len(mesh.loop_triangles), "tris", "size x %.2f y %.2f z %.2f" % (d.x, d.z, d.y))
