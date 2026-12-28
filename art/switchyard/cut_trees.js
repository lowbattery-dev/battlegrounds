// Cuts the bare birches and bushes of the rail terminal photograph out against its clean sky, for the
// cards that stand between the depot's fences and the photograph itself (game/maps/switchyard).
// Run from the repo root (needs ffmpeg):
//   node art/switchyard/cut_trees.js downloads/polyhaven/skies/abandoned_hopper_terminal_02_flat.jpg game/art/switchyard
const cp = require("child_process"), path = require("path");
const [src, out] = process.argv.slice(2);
// name: left, top, width, height (pixels of the 8192 x 4096 photograph), size of the card made
const CUTS = {
	birch_a: [6330, 190, 1080, 2040, 544, 1024],
	birch_b: [480, 330, 1080, 1920, 576, 1024],
	thicket_a: [7110, 1180, 1080, 1010, 548, 512],
	thicket_b: [1700, 980, 1200, 1210, 508, 512],
};
const clamp = (v) => (v < 0 ? 0 : v > 1 ? 1 : v);
// Mean over (2r+1) squares, by running sums.
function box(a, w, h, r) {
	const t = new Float32Array(w * h), o = new Float32Array(w * h);
	for (let y = 0; y < h; y++) {
		let s = 0;
		for (let x = -r; x <= r; x++) s += a[y * w + Math.min(Math.max(x, 0), w - 1)];
		for (let x = 0; x < w; x++) {
			t[y * w + x] = s / (2 * r + 1);
			s += a[y * w + Math.min(x + r + 1, w - 1)] - a[y * w + Math.max(x - r, 0)];
		}
	}
	for (let x = 0; x < w; x++) {
		let s = 0;
		for (let y = -r; y <= r; y++) s += t[Math.min(Math.max(y, 0), h - 1) * w + x];
		for (let y = 0; y < h; y++) {
			o[y * w + x] = s / (2 * r + 1);
			s += t[Math.min(y + r + 1, h - 1) * w + x] - t[Math.max(y - r, 0) * w + x];
		}
	}
	return o;
}
for (const [name, [left, top, w, h, wide, tall]] of Object.entries(CUTS)) {
	const raw = cp.execFileSync("ffmpeg", ["-v", "error", "-i", src, "-vf", `crop=${w}:${h}:${left}:${top}`, "-pix_fmt", "rgb24", "-f", "rawvideo", "-"], { maxBuffer: 1 << 28 });
	const n = w * h;
	const c = [0, 1, 2].map(() => new Float32Array(n));
	for (let i = 0; i < n; i++) for (let k = 0; k < 3; k++) c[k][i] = raw[i * 3 + k] / 255;
	// The sky is bluer than it is red, and bright; bark, twigs and leaves are neither.
	const sure = new Float32Array(n);
	const lights = new Float32Array(n), blues = new Float32Array(n);
	for (let i = 0; i < n; i++) {
		lights[i] = (c[0][i] + c[1][i] + c[2][i]) / 3;
		blues[i] = c[2][i] - c[0][i];
		sure[i] = clamp((blues[i] - 0.02) / 0.1) * clamp((lights[i] - 0.42) / 0.14) > 0.95 ? 1 : 0;
	}
	// The sky's own colour at each place, from the pixels sure to be sky.
	const weight = box(sure, w, h, 40);
	const back = c.map((ch) => box(ch.map((v, i) => v * sure[i]), w, h, 40));
	const fallback = [0.62, 0.71, 0.83];
	const alpha = new Float32Array(n);
	const fore = [0, 1, 2].map(() => new Float32Array(n));
	for (let i = 0; i < n; i++) {
		const b = weight[i] > 0.002 ? [0, 1, 2].map((k) => back[k][i] / weight[i]) : fallback;
		// How far this pixel has gone from that sky towards something dark or warm: thin twigs come out in part.
		const darker = clamp(((b[0] + b[1] + b[2]) / 3 - lights[i] - 0.025) / 0.24);
		const warmer = clamp((b[2] - b[0] - blues[i] - 0.035) / 0.17);
		// White bark is as bright as the sky but not as blue.
		const bark = clamp((0.01 - blues[i]) / 0.06);
		let a = sure[i] ? 0 : clamp(Math.max(darker * 1.15, warmer, bark));
		// Low down there is no sky to key against: all of it is bush and bank.
		const y = Math.floor(i / w) / h;
		if (top + y * h > 2030) a = Math.max(a, clamp((top + y * h - 2030) / 60) * (1 - sure[i]));
		alpha[i] = a;
		const m = Math.max(a, 0.3);
		for (let k = 0; k < 3; k++) fore[k][i] = clamp((c[k][i] - b[k] * (1 - m)) / m) * 0.65 + c[k][i] * 0.35;
	}
	// No card shows a straight edge.
	for (let y = 0; y < h; y++)
		for (let x = 0; x < w; x++)
			alpha[y * w + x] *= clamp(Math.min(x / w, 1 - (x + 1) / w) / 0.08) * clamp(y / h / 0.02);
	// Empty pixels take the colour of their neighbours, or the far copies turn black.
	const near = box(alpha, w, h, 8);
	const spread = fore.map((ch) => box(ch.map((v, i) => v * alpha[i]), w, h, 8));
	const rgba = Buffer.alloc(n * 4);
	const still = [0.42, 0.36, 0.3];
	for (let i = 0; i < n; i++) {
		for (let k = 0; k < 3; k++) rgba[i * 4 + k] = 255 * clamp(alpha[i] > 0.02 ? fore[k][i] : near[i] > 0.001 ? spread[k][i] / near[i] : still[k]);
		rgba[i * 4 + 3] = 255 * alpha[i];
	}
	cp.execFileSync("ffmpeg", ["-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgba", "-s", `${w}x${h}`, "-i", "-", "-vf", `scale=${wide}:${tall}:flags=area`, path.join(out, name + ".png")], { input: rgba, maxBuffer: 1 << 28 });
	console.log(name, "covered", (alpha.reduce((a, v) => a + v, 0) / n).toFixed(2));
}
