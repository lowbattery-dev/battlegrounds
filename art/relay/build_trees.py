"""The relay ridge's firs, as cards: grown in Blender from a scanned sapling and photographed from the side.

The sapling (Poly Haven fir_sapling, CC0) becomes the boughs of a grown tree: whorls of it round a
trunk, shorter towards the top, snow lying where they face the sky. Four shapes side by side go into
game/art/relay/firs.png, with their own soft shade but no sunlight, which the game gives them.

blender -b --factory-startup -t 2 -P art/relay/build_trees.py
"""
import bpy, math, os, random, sys
import numpy as np
from mathutils import Matrix, Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SRC = os.path.abspath(os.path.join(ROOT, "..", "..", "..", "downloads", "polyhaven", "models", "fir_sapling"))
if not os.path.isdir(SRC):
    SRC = "C:/projects/BattleGrounds/downloads/polyhaven/models/fir_sapling"
OUT = os.path.join(ROOT, "game", "art", "relay", "firs.png")
# One card: metres and pixels.
WIDE, TALL = 4.2, 9.0
PW, PH = 336, 720


def snowy(material):
    """Unlit, so the game can light it: the scanned colour, darkened inside, with snow on top."""
    tree = material.node_tree
    tex = next(n for n in tree.nodes if n.type == "TEX_IMAGE" and "diff" in n.image.name)
    image = tex.image
    tree.nodes.clear()
    n = tree.nodes
    out = n.new("ShaderNodeOutputMaterial")
    colour = n.new("ShaderNodeTexImage")
    colour.image = image
    geo = n.new("ShaderNodeNewGeometry")
    # Snow lies where nothing is close above: the tops of the boughs.
    above = n.new("ShaderNodeAmbientOcclusion")
    above.inputs["Distance"].default_value = 0.32
    above.samples = 8
    above.inputs["Normal"].default_value = (0.0, 0.0, 1.0)
    noise = n.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 3.1
    noise.inputs["Detail"].default_value = 3.0
    tree.links.new(geo.outputs["Position"], noise.inputs["Vector"])
    lay = n.new("ShaderNodeMath")
    lay.operation = "MULTIPLY_ADD"
    lay.inputs[1].default_value = 1.1
    tree.links.new(noise.outputs["Fac"], lay.inputs[0])
    tree.links.new(above.outputs["AO"], lay.inputs[2])
    edge = n.new("ShaderNodeMapRange")
    edge.inputs["From Min"].default_value = 1.02
    edge.inputs["From Max"].default_value = 1.22
    tree.links.new(lay.outputs[0], edge.inputs["Value"])
    dark = n.new("ShaderNodeMix")
    dark.data_type = "RGBA"
    dark.blend_type = "MULTIPLY"
    dark.inputs["Factor"].default_value = 1.0
    tree.links.new(colour.outputs["Color"], dark.inputs["A"])
    dark.inputs["B"].default_value = (0.42, 0.5, 0.48, 1.0)
    snow = n.new("ShaderNodeMix")
    snow.data_type = "RGBA"
    tree.links.new(edge.outputs["Result"], snow.inputs["Factor"])
    tree.links.new(dark.outputs["Result"], snow.inputs["A"])
    snow.inputs["B"].default_value = (0.66, 0.72, 0.82, 1.0)
    ao = n.new("ShaderNodeAmbientOcclusion")
    ao.inputs["Distance"].default_value = 0.6
    ao.samples = 4
    soft = n.new("ShaderNodeMapRange")
    soft.inputs["To Min"].default_value = 0.35
    tree.links.new(ao.outputs["AO"], soft.inputs["Value"])
    emit = n.new("ShaderNodeEmission")
    tree.links.new(snow.outputs["Result"], emit.inputs["Color"])
    tree.links.new(soft.outputs["Result"], emit.inputs["Strength"])
    tree.links.new(emit.outputs[0], out.inputs["Surface"])


def grow(boughs, seed):
    """One fir: whorls of boughs round a trunk, shorter and steeper towards the top."""
    rng = random.Random(seed)
    made = []
    height = rng.uniform(7.4, 8.8)
    bpy.ops.mesh.primitive_cone_add(vertices=12, radius1=0.17, radius2=0.015, depth=height, location=(0, 0, height / 2))
    trunk = bpy.context.object
    bark = bpy.data.materials.new("bark")
    bark.use_nodes = True
    bark.node_tree.nodes.clear()
    out = bark.node_tree.nodes.new("ShaderNodeOutputMaterial")
    emit = bark.node_tree.nodes.new("ShaderNodeEmission")
    emit.inputs["Color"].default_value = (0.028, 0.02, 0.016, 1)
    bark.node_tree.links.new(emit.outputs[0], out.inputs["Surface"])
    trunk.data.materials.append(bark)
    made.append(trunk)
    z = rng.uniform(0.7, 1.3)
    turn = rng.uniform(0, 6.3)
    widest = rng.uniform(1.75, 2.15)
    while z < height - 0.55:
        share = (z - 0.7) / (height - 0.7)
        reach = widest * (1.0 - share) ** 0.85 + 0.22
        count = 5 if share < 0.72 else 4
        for i in range(count):
            a = turn + i * math.tau / count + rng.uniform(-0.25, 0.25)
            src = rng.choice(boughs)
            copy = bpy.data.objects.new("bough", src.data)
            bpy.context.collection.objects.link(copy)
            length = reach * rng.uniform(0.75, 1.1)
            scale = length / src.dimensions.z
            droop = math.radians(rng.uniform(88, 112) - 45 * share)
            copy.matrix_world = (Matrix.Translation((0, 0, z + rng.uniform(-0.12, 0.12)))
                                 @ Matrix.Rotation(a, 4, "Z") @ Matrix.Rotation(droop, 4, "Y")
                                 @ Matrix.Rotation(rng.uniform(-0.35, 0.35), 4, "Z")
                                 @ Matrix.Diagonal((scale * 1.2, scale * 0.8, scale, 1)))
            made.append(copy)
        z += rng.uniform(0.46, 0.62) * (1.0 - share * 0.45)
        turn += 0.7
    top = bpy.data.objects.new("tip", boughs[-1].data)
    bpy.context.collection.objects.link(top)
    s = 1.25 / boughs[-1].dimensions.z
    top.matrix_world = Matrix.Translation((0, 0, height - 0.75)) @ Matrix.Diagonal((s * 0.7, s * 0.7, s, 1))
    made.append(top)
    return made


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(SRC, "fir_sapling_1k.gltf"))
    boughs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    for material in bpy.data.materials:
        if material.name.startswith("fir_sapling"):
            snowy(material)
    for o in boughs:
        # Centred on the foot of its stem, so it turns about its own trunk.
        o.data.transform(o.matrix_world)
        o.matrix_world = Matrix.Identity(4)
        pts = np.array([v.co[:] for v in o.data.vertices])
        low = pts[pts[:, 2] < pts[:, 2].min() + 0.05]
        o.data.transform(Matrix.Translation((-low[:, 0].mean(), -low[:, 1].mean(), -pts[:, 2].min())))
    bpy.context.view_layer.update()
    for o in boughs:
        o.hide_render = True
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 12
    scene.cycles.max_bounces = 1
    scene.cycles.transparent_max_bounces = 4
    scene.render.film_transparent = True
    scene.render.resolution_x, scene.render.resolution_y = PW, PH
    scene.view_settings.view_transform = "Standard"
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    cam = bpy.data.cameras.new("cam")
    cam.type = "ORTHO"
    cam.ortho_scale = TALL
    eye = bpy.data.objects.new("eye", cam)
    scene.collection.objects.link(eye)
    eye.location = (0, -20, TALL / 2)
    eye.rotation_euler = (math.radians(90), 0, 0)
    scene.camera = eye
    atlas = np.zeros((PH, PW * 4, 4), np.float32)
    # Beside the project, never in the temporary folder of Windows.
    tmp = os.path.join(ROOT, "..", "scratch", "relay", "card.png")
    for i in range(4):
        made = grow(boughs, 11 + i * 7)
        scene.render.filepath = tmp
        bpy.ops.render.render(write_still=True)
        image = bpy.data.images.load(tmp)
        pix = np.empty(PW * PH * 4, np.float32)
        image.pixels.foreach_get(pix)
        atlas[:, i * PW:(i + 1) * PW] = pix.reshape(PH, PW, 4)
        bpy.data.images.remove(image)
        for o in made:
            bpy.data.objects.remove(o)
    # Bleed the colour outwards under the clear parts, so distant trees get no dark fringe.
    rgb, a = atlas[:, :, :3].copy(), atlas[:, :, 3]
    known = a > 0.35
    for _ in range(12):
        total = np.zeros_like(rgb)
        count = np.zeros(a.shape, np.float32)
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            k = np.roll(known, (dy, dx), (0, 1))
            total += np.roll(rgb, (dy, dx), (0, 1)) * k[:, :, None]
            count += k
        fill = (~known) & (count > 0)
        rgb[fill] = total[fill] / count[fill][:, None]
        known = known | fill
    atlas[:, :, :3] = rgb
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    result = bpy.data.images.new("atlas", PW * 4, PH, alpha=True)
    result.pixels.foreach_set(atlas.ravel())
    result.filepath_raw = OUT
    result.file_format = "PNG"
    result.save()
    print("firs written", OUT)


main()
