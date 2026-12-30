// How much of each cell of the effect sheets is really drawn on, as an eight-sided outline, so that the
// game need not paint the empty corners (see game/fx/outline.gd and fx/outline.gdshaderinc). Writes
// game/fx/outline.gd. Run from the project folder after a sheet has changed: node art/fx/outline.js
const fs = require("fs"), cp = require("child_process"), path = require("path");
const root = path.join(__dirname, "..", "..");
const tex = (name) => path.join(root, "game", "fx", "tex", name + ".png");
const read = (name) => cp.execFileSync("ffmpeg", ["-v", "error", "-i", tex(name), "-f", "rawvideo", "-pix_fmt", "rgba", "-"], { maxBuffer: 1 << 28 });
// Fainter than this (of 255) adds nothing anyone can see.
const SEEN = 5;
// Room for the softer small copies of a picture, used far away.
const MARGIN = 0.016;
const DIRS = Array.from({ length: 8 }, (_, k) => [Math.cos(k * Math.PI / 4), Math.sin(k * Math.PI / 4)]);
// Sheet: its size, cells across and down; "flow" is the motion picture that carries one frame into the next.
const SHEETS = [["sprites", 2048, 1024, 16, 8], ["blast", 2048, 2048, 8, 8, "blast_flow"], ["loops", 2048, 2048, 16, 8]];

const bytes = [], areas = [];
for (const [name, wide, high, across, down, flowName] of SHEETS) {
	const pixels = read(name), flow = flowName ? read(flowName) : null;
	const cw = wide / across, ch = high / down;
	let area = 0;
	for (let cell = 0; cell < across * down; cell++) {
		const reach = DIRS.map(() => -1);
		let moves = 0;
		const left = (cell % across) * cw, top = Math.floor(cell / across) * ch;
		for (let y = 0; y < ch; y++) for (let x = 0; x < cw; x++) {
			const at = ((top + y) * wide + left + x) * 4;
			if (pixels[at + 3] < SEEN) continue;
			const px = (x + 0.5) / cw - 0.5, py = (y + 0.5) / ch - 0.5;
			for (let k = 0; k < 8; k++) reach[k] = Math.max(reach[k], px * DIRS[k][0] + py * DIRS[k][1]);
			// The shader shifts a spot by up to this much of a cell (see fx/puff.gdshader).
			if (flow) {
				// The motion picture is smaller than the sheet it moves.
				const small = Math.sqrt(flow.length / 4), sx = Math.floor((left + x) * small / wide), sy = Math.floor((top + y) * small / high);
				const f = (sy * small + sx) * 4;
				moves = Math.max(moves, Math.abs(flow[f] / 255 - 0.5) * across / 64, Math.abs(flow[f + 1] / 255 - 0.5) * down / 64);
			}
		}
		const grown = reach.map((h) => (h <= -1 ? 0 : h + MARGIN + moves));
		for (const h of grown) bytes.push(Math.min(255, Math.max(0, Math.ceil((h + 0.75) / 1.5 * 255))));
		area += octagonArea(grown);
	}
	areas.push(`${name} ${(100 * area / (across * down)).toFixed(0)} %`);
}

function octagonArea(h) {
	// Each side of the whole square is also a limit.
	const k = h.map((v, i) => Math.min(v, i % 2 ? Math.SQRT1_2 : 0.5));
	const corners = k.map((_, i) => {
		const [a, b] = DIRS[i], [c, d] = DIRS[(i + 1) % 8], det = a * d - b * c;
		return [(k[i] * d - b * k[(i + 1) % 8]) / det, (a * k[(i + 1) % 8] - k[i] * c) / det];
	});
	return Math.abs(corners.reduce((s, p, i) => { const q = corners[(i + 1) % 8]; return s + p[0] * q[1] - p[1] * q[0]; }, 0)) / 2;
}

const lines = [];
for (let i = 0; i < bytes.length; i += 32) lines.push("\t" + bytes.slice(i, i + 32).join(", ") + ",");
fs.writeFileSync(path.join(root, "game", "fx", "outline.gd"), `## Made by art/fx/outline.js: do not edit. For each cell of the sprite, burst and loop sheets, how far the
## picture reaches in eight directions, so that only that much of each card is painted.
## Read by fx/outline.gdshaderinc: cell n is row n, eight numbers as two pixels of four.

## Where each sheet's cells begin.
const SPRITES := 0
const BLAST := 128
const LOOPS := 192

const REACH: PackedByteArray = [
${lines.join("\n")}
]

static var _texture: ImageTexture
static var _card: ArrayMesh


## The card an effect is painted on: eight corners, each only told which one it is (in VERTEX.x); the
## shader puts it where the picture of its cell ends.
static func card() -> ArrayMesh:
	if _card == null:
		var corners := PackedVector3Array()
		for i in 8:
			corners.append(Vector3(i, 0.0, 0.0))
		var points := PackedInt32Array()
		for i in range(1, 7):
			points.append_array([0, i, i + 1])
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = corners
		arrays[Mesh.ARRAY_INDEX] = points
		_card = ArrayMesh.new()
		_card.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		_card.custom_aabb = AABB(Vector3.ONE * -1.0, Vector3.ONE * 2.0)
	return _card


static func texture() -> ImageTexture:
	if _texture == null:
		var image := Image.create_from_data(2, REACH.size() / 8, false, Image.FORMAT_RGBA8, REACH)
		_texture = ImageTexture.create_from_image(image)
	return _texture
`);
console.log("painted share of each card:", areas.join(", "));
