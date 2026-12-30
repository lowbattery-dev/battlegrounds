// Explosions, made in layers so that each place and distance can have its own: the blast at hand (crack,
// pressure, fireball), the debris raining back down, the roll that follows in the open, between walls and
// indoors, and the dull thud of one far off. Synthesised; no recordings.
//
// node art/audio/blasts.js game/audio/sounds
const D = require("./dsp.js");
const { R, N, rnd, rr, reseed, zeros, gen, noise, lp, hp, bp, map, norm, env, mix, sweep, modes, grains, sat, fade, write } = D;
const DIR = process.argv[2];
let seed = 7700;
const s = () => reseed(seed++);
const save = (name, x, db, fout = 0.3) => write(`${DIR}/${name}.wav`, [fade(norm(hp(x, 28), db), 0.0002, fout)]);

// A lowpass whose corner falls from f0 to f1 (time constant tau): a fireball cooling.
function cooling(x, f0, f1, tau) {
	const y = new Float32Array(x.length);
	let a = 0, b = 0;
	for (let i = 0; i < x.length; i++) {
		const f = f1 + (f0 - f1) * Math.exp(-i / R / tau);
		const k = 1 - Math.exp(-2 * Math.PI * f / R);
		a += (x[i] - a) * k;
		b += (a - b) * k;
		y[i] = b;
	}
	return y;
}

// Slow rise and fall in loudness, like a roll of thunder.
function rolling(x, rate, depth) {
	const bumps = lp(noise(x.length / R), rate);
	let top = 1e-9;
	for (const v of bumps) top = Math.max(top, Math.abs(v));
	return map(x, (v, t, i) => v * Math.max(0, 1 + depth * (bumps[i] || 0) / top));
}

// The blast itself: the crack of the pressure front, its push, the roaring fireball and hot grit.
function blast(v) {
	const crack = mix(0.06, [env(hp(noise(0.06), 900), 0.0001, 0.006, 0.002), 0], [env(sweep(0.06, 900, 90, 0.006), 0.0002, 0.012), -2]);
	const push = env(sweep(0.9, 150 + v * 12, 34, 0.07), 0.002, 0.17, 0.035);
	const ball = norm(cooling(noise(1.4), 7000 - v * 500, 240, 0.12));
	const roar = rolling(env(ball, 0.003, 0.26, 0.05), 14 + v * 2, 0.7);
	const body = norm(env(lp(noise(1.4), 190), 0.004, 0.34, 0.04));
	const grit = norm(env(hp(noise(0.5), 2500), 0.001, 0.07, 0.02));
	return sat(mix(1.7, [norm(crack), -1], [push, 1], [roar, 0], [body, -3], [grit, -11],
		[norm(grains(0.8, 90, 0.02, 0.5, 0.004, 0.14)), -14]), 2.6);
}

// Stones, earth and bits of metal coming back down over two seconds, thickest in the first.
function debris(v) {
	const len = 2.4;
	const y = zeros(len);
	const put = (x, at, db) => {
		const g = Math.pow(10, db / 20), o = N(at);
		for (let i = 0; i < x.length && o + i < y.length; i++) y[o + i] += x[i] * g;
	};
	// Grit and earth: a shower of tiny hits.
	put(norm(hp(grains(2.2, 230, 0.0, 1.9, 0.004, 0.5), 1200)), 0.05, -12);
	// Stones: each a dull knock with its own note.
	for (let k = 0; k < 26; k++) {
		const at = 0.08 + Math.pow(rnd(), 1.5) * 1.7;
		const f = rr(280, 1500);
		put(norm(mix(0.09, [norm(env(bp(noise(0.09), f, 3), 0.0004, rr(0.004, 0.012))), 0],
			[env(sweep(0.09, f * 0.5, f * 0.35, 0.02), 0.0006, 0.012), -6])), at, -4 - at * 8 - rnd() * 8);
	}
	// A few pieces of metal that ring.
	for (let k = 0; k < 3 + v; k++) {
		const f = rr(900, 3400), at = 0.25 + rnd() * 1.3;
		put(norm(modes(0.3, [[f, 1, 0.05], [f * 1.71, 0.6, 0.035], [f * 2.9, 0.3, 0.02]])), at, -16 - rnd() * 6);
		put(norm(modes(0.2, [[f * 1.01, 1, 0.03]])), at + rr(0.07, 0.13), -24);
	}
	// The dust settling.
	put(norm(env(bp(noise(2), 2600, 0.6), 0.25, 0.4, 0.1)), 0.1, -29);
	return y;
}

// The blast thrown back: copies of its body later, duller and weaker, over a rumble that rolls away.
function echoes(len, body, list) {
	const y = zeros(len);
	for (const [at, db, cut] of list) {
		const x = lp(lp(body, cut), cut * 1.6), g = Math.pow(10, db / 20), o = N(at + rr(-0.012, 0.012));
		for (let i = 0; i < x.length && o + i < y.length; i++) if (o + i >= 0) y[o + i] += x[i] * g;
	}
	return norm(y);
}
const short = (v) => fade(norm(cooling(env(noise(0.35), 0.001, 0.07, 0.02), 5000 - v * 300, 500, 0.08)), 0, 0.1);

// In the open: far things answer late, and it rolls on for seconds.
function tailOpen(v) {
	const len = 3.6, body = short(v);
	const back = echoes(len, body, [[0.21, -4, 1500], [0.39, -7, 1100], [0.66, -8, 900], [0.98 + v * 0.07, -12, 700], [1.45, -13, 520], [2.1 + v * 0.1, -18, 400]]);
	const roll = norm(rolling(env(lp(lp(noise(len), 380), 600), 0.12, 0.85, 0.1), 5, 0.9));
	return mix(len, [back, -2], [roll, 0]);
}

// Between walls: hard slaps close together, bright, then a shorter roll.
function tailWalls(v) {
	const len = 2.4, body = short(v);
	const back = echoes(len, body, [[0.038, -1, 3800], [0.077 + v * 0.008, -3, 3200], [0.135, -5, 2600], [0.19 + v * 0.01, -6, 2200], [0.28, -9, 1700], [0.41, -12, 1300], [0.6, -16, 900]]);
	const roll = norm(rolling(env(lp(noise(len), 650), 0.05, 0.38, 0.05), 9, 0.7));
	return mix(len, [back, 0], [roll, -5]);
}

// Indoors: the room answers at once from everywhere and booms.
function tailIn(v) {
	const len = 1.9, body = short(v);
	const early = [];
	for (let k = 0; k < 22; k++) early.push([0.008 + rnd() * 0.13, -3 - rnd() * 9, rr(1400, 4200)]);
	const wash = norm(env(lp(noise(len), 1500), 0.02, 0.28, 0.02));
	const boom = norm(modes(len, [[62 + v * 6, 1, 0.42], [97 + v * 4, 0.7, 0.3], [143, 0.4, 0.22]]));
	return mix(len, [echoes(len, body, early), 0], [wash, -5], [env(boom, 0.01, 0.5), -6]);
}

// Far off: no crack, only the thud and what the land does with it.
function far(v) {
	const len = 3.0;
	const thud = norm(env(lp(lp(noise(0.9), 420), 700), 0.014, 0.17, 0.04));
	const push = env(sweep(len, 70, 31, 0.2), 0.018, 0.42, 0.05);
	const roll = norm(rolling(env(lp(noise(len), 260), 0.14, 0.75, 0.1), 4, 0.9));
	return sat(mix(len, [thud, 0], [push, -1], [roll, -3], [norm(env(lp(noise(1.6), 380), 0.05, 0.3)), -9, 0.33 + v * 0.07],
		[norm(env(lp(noise(1.6), 270), 0.08, 0.38)), -13, 0.82 + v * 0.1]), 1.7);
}

require("fs").mkdirSync(DIR, { recursive: true });
for (const v of [1, 2, 3]) {
	s(); save(`explosion_${v}`, blast(v), -0.3);
	s(); save(`blast_debris_${v}`, debris(v), -3);
	s(); save(`explosion_far_${v}`, far(v), -1.5, 0.8);
}
for (const v of [1, 2]) {
	s(); save(`blast_tail_out_${v}`, tailOpen(v), -2, 0.9);
	s(); save(`blast_tail_walls_${v}`, tailWalls(v), -2, 0.6);
	s(); save(`blast_tail_in_${v}`, tailIn(v), -2, 0.5);
}
// The ears after one close by: a thin high ring that fades.
s();
save("ear_ring_1", map(gen(2.2, (t) => Math.sin(2 * Math.PI * 4180 * t) + 0.35 * Math.sin(2 * Math.PI * 5230 * t)),
	(a, t) => a * Math.min(1, t / 0.08) * Math.exp(-t / 0.6)), -6, 0.4);
console.log("explosions written", (D.size() / 1024 / 1024).toFixed(1), "MB");
