"""Level 3's scanned things (Poly Haven, CC0), made light for the game: one mesh each, standing on its
own origin, pictures at 512. Writes game/art/story/level3/<name>.glb.
blender -b --factory-startup -t 2 -P art/story/level3/props.py -- <downloads> <out>"""
import glob
import sys

import bpy
from mathutils import Vector

DOWNLOADS, OUT = sys.argv[sys.argv.index("--") + 1:][:2]
# name in the game: (folder, triangles at most, picture size)
THINGS = {
    "crate": ("wooden_military_crate", 1600, 512),
    "ammo": ("ammo_box", 900, 256),
}


def tris(mesh):
    return sum(len(p.vertices) - 2 for p in mesh.polygons)


for name, (folder, most, pixels) in THINGS.items():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    found = glob.glob(f"{DOWNLOADS}/polyhaven/models/{folder}/*.gltf")
    bpy.ops.import_scene.gltf(filepath=found[0])
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
    if len(meshes) > 1:
        bpy.ops.object.join()
    thing = bpy.context.view_layer.objects.active
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    before = tris(thing.data)
    if before > most:
        cut = thing.modifiers.new("cut", "DECIMATE")
        cut.ratio = most / before
        bpy.ops.object.modifier_apply(modifier="cut")
    corners = [Vector(c) for c in thing.bound_box]
    low = Vector((min(c.x for c in corners), min(c.y for c in corners), min(c.z for c in corners)))
    high = Vector((max(c.x for c in corners), max(c.y for c in corners), max(c.z for c in corners)))
    middle = (low + high) / 2
    for v in thing.data.vertices:
        v.co -= Vector((middle.x, middle.y, low.z))
    for image in bpy.data.images:
        if image.size[0] > pixels:
            image.scale(pixels, pixels)
    for o in list(bpy.context.scene.objects):
        if o != thing:
            bpy.data.objects.remove(o)
    size = high - low
    print(f"PROP {name}: {before} -> {tris(thing.data)} tris, size {size.x:.2f} {size.y:.2f} {size.z:.2f}")
    bpy.ops.export_scene.gltf(filepath=f"{OUT}/{name}.glb", export_format="GLB", export_image_format="JPEG", export_jpeg_quality=85)
