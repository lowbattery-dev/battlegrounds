# The wagon of the chain: Switchyard's open goods van with the north doors shut, the two leaves as parts
# of their own so that they can slide, and the chain and padlock that hold them.
# Run from the repo root:
#   blender -b --factory-startup -t 2 -P art/story/level2/build_door.py -- game/art/story/level2
import bpy, sys, os, math, random
from mathutils import Vector, Matrix

out = os.path.abspath(sys.argv[sys.argv.index("--") + 1])
here = os.path.dirname(os.path.abspath(__file__))
# The wagon's own parts: the same ribs, rivets, rust and lettering as the wagon it takes the place of.
source = open(os.path.join(here, "..", "..", "switchyard", "build_wagons.py"), encoding="utf-8").read()
wagons = {"__name__": "wagons"}
sys.argv = sys.argv[:sys.argv.index("--") + 1] + [out]
exec(compile(source.split("BUILD = {")[0], "build_wagons", "exec"), wagons)

Mesh, export, weather, door_leaf, lin = [wagons[k] for k in ("Mesh", "export", "weather", "door_leaf", "lin")]
W, FLOOR, TOP = 1.34, 1.15, 3.5


def north_open_leaves_left_out(m, x0, x1, z0, z1, y, side, color):
    if side < 0:
        door_leaf(m, x0, x1, z0, z1, y, side, color)


def chained_wagon():
    kept = {}
    wagons["door_leaf"] = north_open_leaves_left_out
    wagons["export"] = lambda m, name: kept.setdefault("body", m)
    wagons["weather"] = lambda *a, **k: kept.setdefault("weather", (a, k))
    wagons["boxcar"](True)
    body = kept["body"]
    leaves = []
    for x0, x1 in ((-1.2, 0.0), (0.0, 1.2)):
        leaf = Mesh()
        door_leaf(leaf, x0, x1, FLOOR, TOP - 0.2, W + 0.035, 1, lin("ffffff"))
        body.sources += leaf.sources
        leaves.append(leaf)
    a, k = kept["weather"]
    weather(body, "car_chained", *a[2:], **k)
    export(body, "car_chained")
    export(leaves[0], "leaf_w")
    export(leaves[1], "leaf_e")


def link(bm_name, verts, faces, at, along, roll):
    """One oval link of a chain: a bent rod of 11 mm."""
    R, r, long = 0.022, 0.0065, 0.018
    x = along.normalized()
    y = x.orthogonal().normalized()
    y.rotate(Matrix.Rotation(roll, 3, x))
    z = x.cross(y)
    ring = []
    n, k = 14, 6
    for i in range(n):
        t = i / n * math.tau
        c, s = math.cos(t), math.sin(t)
        centre = x * (c * R + math.copysign(long, c)) + y * (s * R)
        out_way = (x * c + y * s).normalized()
        base = len(verts)
        for j in range(k):
            u = j / k * math.tau
            verts.append(at + centre + out_way * (math.cos(u) * r) + z * (math.sin(u) * r))
        ring.append(base)
    for i in range(n):
        a, b = ring[i], ring[(i + 1) % n]
        for j in range(k):
            faces.append((a + j, b + j, b + (j + 1) % k, a + (j + 1) % k))


def chain(name, start, end, sag, roll0=0.0):
    verts, faces = [], []
    points = []
    for i in range(41):
        t = i / 40
        p = start.lerp(end, t)
        p.z -= math.sin(t * math.pi) * sag
        points.append(p)
    run, step, last, n = 0.0, 0.052, points[0], 0
    for p in points[1:]:
        run += (p - last).length
        while run >= step:
            run -= step
            link(name, verts, faces, p.copy(), p - last, roll0 + (n % 2) * math.pi / 2 + random.uniform(-0.25, 0.25))
            n += 1
        last = p
    save(name, verts, faces, start)


def save(name, verts, faces, origin, smooth=True):
    me = bpy.data.meshes.new(name)
    me.from_pydata([(v - origin)[:] for v in verts], [], faces)
    for poly in me.polygons:
        poly.use_smooth = smooth
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.export_scene.gltf(filepath=os.path.join(out, name + ".glb"), export_format="GLB", use_selection=True, export_yup=True)
    bpy.data.objects.remove(ob)


def padlock():
    """A brass padlock hanging at (0,0,0) by its steel shackle."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.mesh.primitive_cube_add(size=1, location=(0, 0, -0.075))
    body = bpy.context.object
    body.scale = (0.085, 0.036, 0.075)
    bpy.ops.object.transform_apply(scale=True)
    bev = body.modifiers.new("b", "BEVEL")
    bev.width, bev.segments = 0.012, 3
    bpy.ops.object.modifier_apply(modifier="b")
    bpy.ops.mesh.primitive_torus_add(major_radius=0.027, minor_radius=0.0065, major_segments=24, location=(0, 0, -0.022),
                                     rotation=(math.pi / 2, 0, 0))
    shackle = bpy.context.object
    bpy.ops.mesh.primitive_cylinder_add(radius=0.008, depth=0.006, location=(0, -0.019, -0.082), rotation=(math.pi / 2, 0, 0))
    keyway = bpy.context.object
    for ob, name, colour, metal, rough in ((body, "brass", (0.45, 0.3, 0.09, 1), 0.9, 0.42),
                                           (shackle, "steel", (0.35, 0.34, 0.32, 1), 1.0, 0.3),
                                           (keyway, "hole", (0.01, 0.01, 0.01, 1), 0.0, 0.8)):
        mat = bpy.data.materials.new(name)
        mat.use_nodes = True
        p = mat.node_tree.nodes["Principled BSDF"]
        p.inputs["Base Color"].default_value = colour
        p.inputs["Metallic"].default_value = metal
        p.inputs["Roughness"].default_value = rough
        ob.data.materials.append(mat)
    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active = body
    bpy.ops.object.join()
    bpy.ops.export_scene.gltf(filepath=os.path.join(out, "padlock.glb"), export_format="GLB", export_yup=True)


chained_wagon()
random.seed(4)
y = W + 0.11
# From the bar on each leaf to the lock that hangs between them.
chain("chain_w", Vector((-0.6, y, 2.14)), Vector((0.0, y + 0.012, 2.02)), 0.07)
chain("chain_e", Vector((0.6, y, 2.14)), Vector((0.0, y + 0.012, 2.02)), 0.07, 0.9)
padlock()
