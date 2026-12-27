# Reduces the CC0 Poly Haven things that dress Drydock to game size and writes them as .glb files.
# Each stands on the origin, its front to +z as it came, with small textures. Run from the repo root:
#   blender -b --factory-startup -t 2 -P art/drydock/build_props.py -- downloads/polyhaven/models game/art/yard/props
import bpy, sys, os, re
from mathutils import Matrix, Vector

src, out = sys.argv[sys.argv.index("--") + 1:][:2]
only = sys.argv[sys.argv.index("--") + 3:]
os.makedirs(out, exist_ok=True)

# name: (model, objects to keep (regex), triangles, texture size)
PROPS = {
    "window_wide": ("rollershutter_window_01", "window_01$", 1100, 512),
    "window_square": ("rollershutter_window_02", r"window_02\s*$", 1100, 512),
    "window_narrow": ("rollershutter_window_03", "window_03$", 1100, 512),
    "shutter_door": ("rollershutter_door", "shutter_door$", 1100, 512),
    "aircon": ("exterior_aircon_unit", "unit_rusted$", 1500, 512),
    "fuse_cabinet": ("utility_box_01", ".", 700, 512),
    "power_box": ("power_box_01", ".", 500, 256),
    "door_lamp": ("security_light", ".", 700, 256),
    "caged_lamp": ("industrial_caged_sconce", "sconce_a$", 800, 256),
    "tube_light": ("mounted_fluorescent_lights", "lights_a$", 700, 256),
    "hanging_lamp": ("hanging_industrial_lamp", ".", 1100, 256),
    "desk_lamp": ("desk_lamp_arm_01", ".", 1400, 256),
    "desk": ("metal_office_desk", ".", 1200, 512),
    "drawers": ("drawer_cabinet", ".", 1200, 512),
    "chair": ("SchoolChair_01", ".", 900, 512),
    "tyre": ("old_tyre", ".", 500, 256),
    "gas_bottle": ("propane_tank", ".", 600, 256),
    "trash_bag": ("trashbag", ".", 500, 256),
    "carton": ("cardboard_box_01", ".", 300, 256),
    "bin": ("metal_trash_can", "can_rust$|rust_handle", 900, 512),
    "wall_clock": ("wall_clock", ".", 500, 256),
    "hand_truck": ("hand_truck", ".", 1400, 512),
    "radio": ("vintage_radio_transceiver", ".", 1200, 512),
    "extinguisher": ("korean_fire_extinguisher_01", ".", 900, 512),
}

for name, (model, keep, triangles, size) in PROPS.items():
    if only and name not in only:
        continue
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.abspath(f"{src}/{model}/{model}_1k.gltf")
                              if os.path.exists(f"{src}/{model}/{model}_1k.gltf")
                              else os.path.abspath(f"{src}/{model}/{model}.gltf"))
    parts = [o for o in bpy.context.scene.objects if o.type == "MESH" and re.search(keep, o.name)]
    if not parts:
        parts = [o for o in bpy.context.scene.objects if o.type == "MESH"]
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

    lo = Vector([min(v.co[i] for v in mesh.vertices) for i in range(3)])
    hi = Vector([max(v.co[i] for v in mesh.vertices) for i in range(3)])
    mesh.transform(Matrix.Translation((-(lo.x + hi.x) / 2, -(lo.y + hi.y) / 2, -lo.z)))

    for image in bpy.data.images:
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
    print("PROP", name, len(mesh.loop_triangles), "tris", len(mesh.materials), "mats",
          "size x %.2f y %.2f z %.2f" % (d.x, d.z, d.y))
