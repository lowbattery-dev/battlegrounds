# The drums and gas bottles that blow up: the CC0 scans of Poly Haven made light, repainted and worn,
# with a flame sign, and a burnt picture of each for afterwards.
# Run from the repo root:
#   blender -b --factory-startup -t 2 -P art/fx/hazards.py -- downloads/polyhaven/models game/fx/models
import bpy, sys, os
import numpy as np
from mathutils import Matrix, Vector

src, out = sys.argv[sys.argv.index("--") + 1:][:2]
os.makedirs(out, exist_ok=True)
SIZE = 512
# name: (model, file, triangles, paint)
THINGS = {
    "drum_red": ("Barrel_01", "Barrel_01", 900, "red"),
    "drum_blue": ("barrel_03", "barrel_03", 900, "blue"),
    "bottle_tall": ("propane_tank", "propane_tank_1k", 1200, "grey"),
    "bottle_small": ("small_lpg_tank", "small_lpg_tank_1k", 1000, "lpg"),
}
LUM = np.array([0.3, 0.59, 0.11], dtype=np.float32)


def noise(points, cell, seed):
    """Value noise in space, so that wear has no seams where the pictures are cut."""
    p = points / cell
    i = np.floor(p).astype(np.int64)
    f = (p - i).astype(np.float32)
    f = f * f * (3.0 - 2.0 * f)

    def value(o):
        k = i + np.array(o)
        h = (k[:, 0] * 374761393 + k[:, 1] * 668265263 + k[:, 2] * 2147483647 + seed * 1274126177) & 0x7fffffff
        h = ((h ^ (h >> 13)) * 1103515245) & 0x7fffffff
        return ((h >> 8) & 1023).astype(np.float32) / 1023.0

    total = 0.0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                w = (f[:, 0] if dx else 1 - f[:, 0]) * (f[:, 1] if dy else 1 - f[:, 1]) * (f[:, 2] if dz else 1 - f[:, 2])
                total = total + value((dx, dy, dz)) * w
    return total


def fbm(points, cell, seed):
    return (noise(points, cell, seed) * 0.55 + noise(points, cell * 0.42, seed + 1) * 0.3
            + noise(points, cell * 0.17, seed + 2) * 0.15)


def ramp(x, a, b):
    return np.clip((x - a) / (b - a), 0.0, 1.0)


def places(mesh):
    """For every dot of the picture, where on the thing it lies."""
    uvs = mesh.uv_layers.active.data
    at = np.zeros((SIZE, SIZE, 3), dtype=np.float32)
    have = np.zeros((SIZE, SIZE), dtype=bool)
    mesh.calc_loop_triangles()
    for tri in mesh.loop_triangles:
        t = np.array([uvs[i].uv[:] for i in tri.loops], dtype=np.float64) * SIZE - 0.5
        v = np.array([mesh.vertices[i].co[:] for i in tri.vertices], dtype=np.float64)
        low = np.floor(t.min(0) - 2).astype(int)
        high = np.ceil(t.max(0) + 2).astype(int)
        xs, ys = np.meshgrid(np.arange(low[0], high[0] + 1), np.arange(low[1], high[1] + 1))
        a, b, c = t
        det = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if abs(det) < 1e-9:
            continue
        l0 = ((b[1] - c[1]) * (xs - c[0]) + (c[0] - b[0]) * (ys - c[1])) / det
        l1 = ((c[1] - a[1]) * (xs - c[0]) + (a[0] - c[0]) * (ys - c[1])) / det
        l2 = 1 - l0 - l1
        inside = (l0 > -0.01) & (l1 > -0.01) & (l2 > -0.01)
        # A little over the edge too, where nothing else is: so that no seam shows.
        near = (l0 > -0.3) & (l1 > -0.3) & (l2 > -0.3)
        wx, wy = xs % SIZE, ys % SIZE
        take = inside | (near & ~have[wy, wx])
        p = l0[..., None] * v[0] + l1[..., None] * v[1] + l2[..., None] * v[2]
        at[wy[take], wx[take]] = p[take]
        have[wy[inside], wx[inside]] = True
    return at


def sign(rgb, p, radius, height):
    """A yellow flame warning, wrapped round the side."""
    angle = np.arctan2(p[:, 0], -p[:, 1])
    out_ = np.hypot(p[:, 0], p[:, 1]) > radius * 0.9
    u = angle * radius
    v = p[:, 2] - height
    side = 0.19
    tall = side * 0.866

    def triangle(shrink):
        low = -tall / 3 + shrink
        return (v > low) & (np.abs(u) * 1.732 + v < tall * 2 / 3 - shrink * 2)

    # The flame: a round belly drawn up into two points.
    belly = (u ** 2 + (v + 0.008) ** 2) < 0.026 ** 2
    tip = (v > -0.008) & (np.abs(u - (v + 0.008) * 0.25) < (0.062 - (v + 0.008)) * 0.45) & (v < 0.054)
    lick = (v > -0.008) & (np.abs(u + 0.019 + (v - 0.01) * 0.1) < (0.03 - v) * 0.3) & (v < 0.03)
    heart = (u ** 2 + (v + 0.017) ** 2 * 0.6) < 0.010 ** 2
    base = (np.abs(v + 0.040) < 0.004) & (np.abs(u) < 0.038)
    worn = fbm(p, 0.012, 77)
    on = out_ & (worn < 0.68)
    for where, colour in ((triangle(0.0), (0.03, 0.028, 0.025)), (triangle(0.011), (0.80, 0.55, 0.03)),
                          ((belly | tip | lick | base) & ~heart, (0.045, 0.035, 0.03))):
        pick = where & on
        shade = 0.82 + 0.3 * worn[pick, None]
        rgb[pick] = np.array(colour, dtype=np.float32) * shade


def paint(kind, rgb, p, tall):
    lum = rgb @ LUM
    z = p[:, 2] / tall
    ends = np.maximum(ramp(z, 0.16, 0.0), ramp(z, 0.86, 1.0))
    blot = fbm(p, 0.11, 3)
    fine = fbm(p, 0.025, 9)
    if kind == "red":
        yellow = (rgb[:, 0] > 0.45) & (rgb[:, 1] > 0.35) & (rgb[:, 2] < 0.3)
        red = lum[:, None] * np.array([1.55, 0.62, 0.42], dtype=np.float32) * 0.92 + rgb * 0.12
        rgb[:] = np.where(yellow[:, None], rgb * 0.92, red)
    elif kind == "blue":
        rgb[:] = rgb * 0.8 + lum[:, None] * np.array([0.14, 0.18, 0.22], dtype=np.float32)
    elif kind == "grey":
        logo = ((rgb[:, 1] > rgb[:, 0] * 1.05) | (rgb[:, 2] > rgb[:, 0] * 1.05))
        flat = np.median(rgb[~logo], axis=0)
        rgb[logo] = flat
        lum = rgb @ LUM
        rgb[:] = lum[:, None] * np.array([0.95, 1.08, 1.2], dtype=np.float32) * 1.05 + rgb * 0.05
    else:
        rgb[:] = rgb * 0.92 + lum[:, None] * 0.05
    # Rust: at the rims, where it has been knocked about, and running down from the upper rim.
    rust = np.maximum(ramp(blot * 0.6 + fine * 0.4 + ends * 0.22, 0.66, 0.76), ramp(fine + ends * 0.35, 0.82, 0.9))
    streak = ramp(noise(p * np.array([1.0, 1.0, 0.07]), 0.018, 21), 0.66, 0.9) * ramp(z, 0.35, 0.95)
    rusty = np.array([0.23, 0.105, 0.045], dtype=np.float32) * (0.55 + fine[:, None] * 0.9)
    rgb[:] = rgb * (1 - rust[:, None]) + rusty * rust[:, None]
    rgb[:] = rgb * (1 - streak[:, None] * 0.35) + rusty * streak[:, None] * 0.35
    # Dust and grime low down.
    grime = ramp(z, 0.3, 0.0) * (0.3 + blot * 0.6)
    rgb[:] = rgb * (1 - grime[:, None] * 0.55) + np.array([0.15, 0.13, 0.1], dtype=np.float32) * grime[:, None] * 0.55


def burnt(p, tall):
    """What is left after the fire: black, ash-grey blisters, scale turned to rust."""
    z = p[:, 2] / tall
    blot = fbm(p, 0.13, 31)
    fine = fbm(p, 0.022, 37)
    rgb = np.array([0.045, 0.04, 0.036], dtype=np.float32) * (0.45 + fine[:, None] * 1.3)
    rust = ramp(blot + (fine - 0.5) * 0.5, 0.5, 0.68)[:, None]
    rgb = rgb * (1 - rust) + np.array([0.19, 0.08, 0.032], dtype=np.float32) * (0.5 + fine[:, None]) * rust
    ash = ramp(fbm(p, 0.07, 41) + (fine - 0.5) * 0.7 + (z - 0.5) * 0.12, 0.64, 0.78)[:, None]
    rgb = rgb * (1 - ash) + np.array([0.26, 0.25, 0.235], dtype=np.float32) * (0.6 + fine[:, None] * 0.7) * ash
    soot = ramp(fbm(p, 0.2, 51), 0.45, 0.62)[:, None]
    return rgb * (1 - soot * 0.7)


def save(pixels, path):
    image = bpy.data.images.new("out", SIZE, SIZE, alpha=True)
    image.pixels.foreach_set(pixels.astype(np.float32).ravel())
    image.filepath_raw = path
    image.file_format = "JPEG"
    bpy.context.scene.render.image_settings.quality = 90
    image.save()
    bpy.data.images.remove(image)


for name, (model, file, triangles, kind) in THINGS.items():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.abspath(f"{src}/{model}/{file}.gltf"))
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
    bpy.ops.object.shade_smooth_by_angle(angle=0.9)
    lo = Vector([min(v.co[i] for v in mesh.vertices) for i in range(3)])
    hi = Vector([max(v.co[i] for v in mesh.vertices) for i in range(3)])
    mesh.transform(Matrix.Translation((-(lo.x + hi.x) / 2, -(lo.y + hi.y) / 2, -lo.z)))
    mesh.update()
    tall = hi.z - lo.z
    at = places(mesh).reshape(-1, 3)

    diffuse = next(i for i in bpy.data.images if "diff" in i.name.lower())
    diffuse.scale(SIZE, SIZE)
    px = np.empty(SIZE * SIZE * 4, dtype=np.float32)
    diffuse.pixels.foreach_get(px)
    rgba = px.reshape(-1, 4)
    rgb = rgba[:, :3].copy()
    paint(kind, rgb, at, tall)
    if kind == "blue":
        sign(rgb, at, (hi.x - lo.x) / 2 * 0.97, tall * 0.55)
        # Once more on the other side, so that one is seen however it is stood.
        sign(rgb, at * np.array([-1, -1, 1], dtype=np.float32), (hi.x - lo.x) / 2 * 0.97, tall * 0.55)
    rgba[:, :3] = np.clip(rgb, 0, 1)
    diffuse.pixels.foreach_set(rgba.ravel())
    diffuse.pack()
    black = np.ones((SIZE * SIZE, 4), dtype=np.float32)
    black[:, :3] = np.clip(burnt(at, tall), 0, 1)
    save(black, os.path.abspath(f"{out}/{name}_burnt.jpg"))
    for image in bpy.data.images:
        if image.size[0] > SIZE:
            image.scale(SIZE, SIZE)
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
    print("THING", name, len(mesh.loop_triangles), "tris", "size x %.2f y %.2f z %.2f" % (d.x, d.z, d.y))
