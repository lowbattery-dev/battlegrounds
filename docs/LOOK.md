# The look of Battlegrounds

What I learned from studying Black Ops footage frame by frame, and the rules that follow from it. Everything in the game is made to these rules.

## What makes the original look the way it does

1. **Simple shapes, rich surfaces.** Most buildings are plain boxes. What sells them is photo texture: cracked concrete, streaks of grime running down from every edge, chipped paint, rust where water sits. No surface is one flat colour.
2. **Smooth where it should be smooth.** Barrels, stocks, gloves and drums are round. Edges of metal have a small bevel that catches light. You never see facets.
3. **Wear tells the story.** Metal is dark in the flats and bright on the edges, where hands and slings rub. Dirt sits in the corners. Leather has creases at the knuckles, cloth has weave and seams.
4. **One strong sun.** Hard, readable shadows of railings and lamps lie across the ground. Shade is deep but never black. Distance fades into warm or cold haze.
5. **Every map has its own colour.** Snow is bright and blue, the jungle is green and wet, the launch site is dusty and golden.
6. **Clutter with a reason.** Pipes, valves, cables, signs, clipboards, dry grass at the foot of walls. Nothing is empty, and nothing is random.
7. **The gun sits low and close**, seen from behind the shoulder. Aimed, the rear of the gun goes soft, and only the front sight and the target are sharp.
8. **Restraint in effects.** The muzzle flash is small, orange and smoky, and different every time. Brass tumbles past as a soft streak. Damage is blurred red blobs at the edge, not cartoon splatter.
9. **Hands lead every movement.** The hand goes first, the gun answers with a tilt, the camera follows a little. Fingers open before they grab and never snap from one shape to another. The magazine is looked at as it goes in, then shoved home with a jolt. Every reload ends with a small settle.
10. **A gun is tilted to show what the hands are doing.** Magazine changes roll the gun towards you. Charging a handle turns the far side into view, and sometimes the right hand leaves the grip.

## Our rules

**Colour.** Real materials only. No pure black, no pure white, no saturated colour except signs, blood and warning paint.

**Shape.** Smooth shading everywhere, with bevels on hard edges. If a facet can be seen, it is a mistake.

**Texture.** 1024 pixels cover 2 m of world and 0.25 m of gun or glove. Everything gets three layers: the material, wear and dirt that follow the shape, and shading in the corners.

**Light.** The sky picture, the sun, the fog and the reflections always agree. Each map has one sentence that describes its light, written down before it is built.

**Motion.** Nothing starts or stops dead. Every movement has a small wind-up, a contact with weight, and a settle.

| Place | Its light in one sentence |
|---|---|
| Test range | Dry cold morning on the coast, sun through broken cloud, pale gold ground against blue-grey sea |
| Drydock | Orange dawn behind cranes, wet concrete, cold blue shade |
| Switchyard | High dusty noon, bleached colours, short black shadows |
| Relay | Blue dusk on snow, warm windows, breath of fog |

## How it is made

- **Models** are built in Blender with scripts kept in `art/`, so any of them can be changed and built again. Edges are bevelled, shading is smoothed, and corner shading and wear are baked into a small picture for each model.
- **Surfaces** come from photographs in the public domain (Poly Haven and ambientCG), listed in `CREDITS.md`.
- **Guns and hands** share one set of surfaces and one shader. **Maps** share another. That keeps the look consistent and the number of draw calls low.

| Budget | Limit |
|---|---|
| Gun in hand with both arms | 45,000 triangles, 10 draw calls |
| Map in the worst view | 140,000 triangles, 120 draw calls, before soldiers |
| Whole frame at 720p on this PC | Under 12 ms, to leave room for bots |
