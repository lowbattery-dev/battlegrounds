// Makes every ambient sound of the maps from noise and sine waves: long beds that loop with no
// seam, small loops for things that hum or splash, and single sounds. No recordings are used.
// Run: node make.js [name ...]   Needs ffmpeg. Writes game/audio/ambience/sounds and levels.gd.
const D = require("../dsp.js");
const { R, N, rr, rnd, reseed, zeros, gen, noise, lp, hp, bp, pk, map, peak } = D;
const fs = require("fs"), path = require("path"), os = require("os");
const { execFileSync } = require("child_process");
const OUT = path.join(__dirname, "../../../game/audio/ambience");
const TAU = Math.PI * 2;

// ---- tools that keep a loop exact ----
// A filter run round the loop twice: the second lap starts where it will end.
const loop = (x, f) => { const two = new Float32Array(x.length * 2); two.set(x); two.set(x, x.length); return f(two).slice(x.length); };
const flp = (x, f, q) => loop(x, y => lp(y, f, q)), fhp = (x, f, q) => loop(x, y => hp(y, f, q)), fbp = (x, f, q) => loop(x, y => bp(y, f, q));
// Smooth random movement that comes back to where it began.
function drift(len, rate, lo, hi) {
	const n = Math.max(3, Math.round(len * rate)), p = [];
	for (let i = 0; i < n; i++) p.push(rr(lo, hi));
	return gen(len, (t, i) => {
		const u = i / N(len) * n, j = Math.floor(u), f = u - j;
		const a = p[(j + n - 1) % n], b = p[j % n], c = p[(j + 1) % n], d = p[(j + 2) % n];
		return b + 0.5 * f * (c - a + f * (2 * a - 5 * b + 4 * c - d + f * (3 * (b - c) + d - a)));
	});
}
// A filter whose pitch moves (state variable, band or low output).
function sweepFilter(x, cut, q, low) {
	const y = new Float32Array(x.length); let l = 0, b = 0;
	for (let pass = 0; pass < 2; pass++)
		for (let i = 0; i < x.length; i++) {
			const g = Math.tan(Math.PI * Math.min(cut[i], R * 0.4) / R), k = 1 / q;
			const a = 1 / (1 + g * (g + k)), v3 = x[i] - l, v1 = a * b + g * a * v3, v2 = l + g * v1;
			b = 2 * v1 - b; l = 2 * v2 - l; y[i] = low ? v2 : v1 * k;
		}
	return y;
}
const times = (a, b) => map(a, (v, t, i) => v * b[i]);
const sum = (len, ...parts) => { const y = zeros(len); for (const [x, g = 1] of parts) for (let i = 0; i < y.length; i++) y[i] += x[i % x.length] * g; return y; };
// Add an event at a time, wrapping round the end of the loop.
function put(y, x, at, g = 1) { let o = N(at) % y.length; for (let i = 0; i < x.length; i++) { y[o] += x[i] * g; if (++o == y.length) o = 0; } }
// count events spread over the loop: one in each slice, so there are no clumps or holes.
function scatter(y, len, count, make) { for (let k = 0; k < count; k++) make((k + rnd()) * len / count, k); }
const unit = x => { let s = 0; for (const v of x) s += v * v; const g = 1 / (Math.sqrt(s / x.length) || 1); return map(x, v => v * g); };

// ---- small events ----
const burst = (len, att, tau) => gen(len, t => (rnd() * 2 - 1) * Math.min(1, t / att) * Math.exp(-Math.max(0, t - att) / tau) * Math.min(1, (len - t) / (len * 0.2)));
const ping = (f, tau, len = tau * 6, att = 0.001) => gen(len, t => Math.sin(TAU * f * t) * Math.min(1, t / att) * Math.exp(-t / tau) * Math.min(1, (len - t) / (len * 0.15)));
// A drop or bubble: a short note that climbs.
function plink(f, rise, tau) { let ph = 0; return gen(tau * 6, t => { ph += TAU * f * (1 + rise * t / tau) / R; return Math.sin(ph) * Math.min(1, t / 0.002) * Math.exp(-t / tau); }); }
// One lap of water on stone: a soft slap and a few bubbles.
function lap(size) {
	const len = 1.3, y = zeros(len);
	const body = lp(lp(bp(burst(1.0, rr(0.08, 0.25), rr(0.12, 0.3)), rr(250, 800) / size, 1.1), 2600), 4000);
	for (let i = 0; i < body.length; i++) y[i] += body[i] * 1.2;
	for (let k = 0, n = rr(3, 12) | 0; k < n; k++) put(y, plink(rr(250, 900) / size, rr(0.3, 1.2), rr(0.008, 0.025)), rr(0.05, 0.7), rr(0.02, 0.12));
	return y;
}
// Echo for far things: a few damped repeats.
function far(x, len, wet = 0.5) {
	const y = zeros(len); for (let i = 0; i < x.length && i < y.length; i++) y[i] = x[i];
	let tail = lp(y, 1800);
	for (const [d, g] of [[0.071, 0.6], [0.113, 0.5], [0.197, 0.4], [0.311, 0.3], [0.479, 0.22]]) {
		const o = N(d); for (let i = o; i < y.length; i++) y[i] += tail[i - o] * g * wet;
	}
	return map(y, (v, t) => v * Math.min(1, (len - t) / 0.3));
}

// ---- wind, water, rain ----
function wind(len, lo, hi, q, gustLo = 0.35) {
	const cut = drift(len, 0.22, lo, hi), amp = drift(len, 0.3, gustLo, 1);
	const air = sweepFilter(flp(noise(len), 2500), cut, q, false);
	const body = flp(noise(len), lo * 0.7);
	return sum(len, [times(unit(air), amp)], [times(unit(body), amp), 0.7]);
}
function laps(len, count, size = 1) {
	const y = zeros(len);
	scatter(y, len, count, at => put(y, lap(size * rr(0.8, 1.3)), at, rr(0.3, 1)));
	return y;
}
// Waves that rise, break and draw back.
function surf(len, count, bright) {
	const env = zeros(len);
	scatter(env, len, count, at => {
		const rise = rr(1.6, 2.8), fall = rr(1.6, 2.6), g = rr(0.5, 1);
		put(env, gen(rise + fall * 3, t => g * (t < rise ? (0.5 - 0.5 * Math.cos(Math.PI * t / rise)) ** 1.6 : Math.exp(-(t - rise) / fall) * Math.min(1, (rise + fall * 3 - t) / fall))), at);
	});
	const cut = map(env, v => 250 + bright * Math.min(v, 1.3));
	const wash = sweepFilter(noise(len), cut, 0.6, true);
	return sum(len, [map(unit(wash), (v, t, i) => v * (0.45 + env[i]))], [unit(flp(noise(len), 160)), 0.8]);
}
function rain(len, rate, hiss, roar) {
	const drops = zeros(len);
	const kinds = []; for (let k = 0; k < 40; k++) kinds.push(bp(burst(0.012, 0.0003, rr(0.0008, 0.003)), rr(1200, 6500), rr(1, 3)));
	scatter(drops, len, Math.round(len * rate), at => put(drops, kinds[rnd() * 40 | 0], at, rr(0.08, 1) ** 2));
	const sheet = flp(fhp(noise(len), 900), 6500), low = flp(noise(len), 500);
	const sway = drift(len, 0.4, 0.85, 1.1);
	return times(sum(len, [unit(drops), 1], [unit(sheet), hiss], [unit(low), roar]), sway);
}
function tin(len, rate) {
	const y = zeros(len), kinds = [];
	for (let k = 0; k < 60; k++) { const f = rr(350, 2600); kinds.push(sum(0.09, [ping(f, rr(0.006, 0.022), 0.09), 0.6], [ping(f * rr(2.1, 2.9), 0.006, 0.09), 0.25], [bp(burst(0.09, 0.0002, 0.002), 3500, 1), 1.5])); }
	scatter(y, len, Math.round(len * rate), at => put(y, kinds[rnd() * 60 | 0], at, rr(0.1, 1) ** 2));
	return sum(len, [unit(flp(y, 5000)), 1], [unit(flp(noise(len), 300)), 0.5], [unit(fbp(noise(len), 180, 2)), 0.25]);
}
// Crickets: each sings its own chirp at its own pace.
function crickets(len, voices, lowest, highest, pace) {
	const y = zeros(len);
	for (let v = 0; v < voices; v++) {
		const f = rr(lowest, highest), step = pace * rr(0.7, 1.4), g = rr(0.15, 1), pulses = 2 + (rnd() * 3 | 0), gap = rr(0.028, 0.045);
		const one = zeros(pulses * gap + 0.03);
		for (let p = 0; p < pulses; p++) put(one, gen(0.022, t => Math.sin(TAU * f * t) * Math.sin(Math.PI * t / 0.022) ** 2), p * gap);
		const sing = drift(len, 0.15, -0.5, 1.6);
		for (let at = rr(0, step); at < len - step * 0.4; at += step * rr(0.9, 1.12)) put(y, one, at, g * Math.max(0, Math.min(1, sing[N(at)])));
	}
	return y;
}

// ---- beds ----
const BEDS = {
	wind_soft: () => wind(32, 180, 650, 1.2),
	harbour_lap: () => sum(30, [unit(laps(30, 46)), 1], [unit(wind(30, 150, 400, 0.9)), 0.35]),
	sea_open: () => sum(38, [unit(surf(38, 6, 1900)), 1], [unit(wind(38, 250, 600, 1)), 0.25]),
	harbour_dawn: () => sum(34, [unit(flp(noise(34), 110)), 0.6], [unit(flp(laps(34, 40, 1.4), 900)), 0.55], [unit(wind(34, 200, 500, 1, 0.5)), 0.45]),
	rain_light: () => rain(28, 90, 0.18, 0.05),
	rain_medium: () => rain(28, 450, 0.55, 0.2),
	rain_heavy: () => rain(28, 1600, 1.1, 0.65),
	roof_tin: () => tin(26, 330),
	wind_snow: () => sum(34, [unit(wind(34, 300, 900, 2.5, 0.25)), 1], [times(unit(sweepFilter(noise(34), drift(34, 0.3, 650, 1250), 14, false)), map(drift(34, 0.25, -0.4, 1), v => Math.max(0, v))), 0.7], [times(unit(fhp(noise(34), 3500)), drift(34, 0.5, 0.2, 1)), 0.04]),
	sea_storm: () => sum(36, [unit(surf(36, 7, 3200)), 1], [unit(wind(36, 220, 1000, 2, 0.3)), 0.8], [unit(rain(36, 300, 0.7, 0.2)), 0.25]),
	room_shed: () => sum(24, [unit(flp(noise(24), 230)), 1], [unit(fbp(noise(24), 620, 1.5)), 0.14], [times(unit(fbp(noise(24), 1700, 1)), drift(24, 0.3, 0.3, 1)), 0.05]),
	room_office: () => sum(22, [unit(flp(noise(22), 320)), 0.8], [unit(flp(fhp(noise(22), 700), 2400)), 0.12], [gen(22, t => Math.sin(TAU * 100 * t) + 0.4 * Math.sin(TAU * 200 * t)), 0.06]),
	room_hull: () => sum(30, [times(unit(fbp(noise(30), 58, 9)), drift(30, 0.25, 0.4, 1)), 0.7], [times(unit(fbp(noise(30), 131, 14)), drift(30, 0.2, 0.2, 1)), 0.4], [times(unit(fbp(noise(30), 223, 18)), drift(30, 0.2, 0.0, 1)), 0.18], [unit(flp(noise(30), 180)), 0.6], [unit(flp(laps(30, 16, 1.7), 700)), 0.3]),
	rail_heat: () => sum(32, [unit(crickets(32, 14, 3900, 5200, 0.75)), 1], [unit(wind(32, 200, 500, 0.8, 0.5)), 0.7], [times(unit(fbp(noise(32), 6800, 5)), drift(32, 0.12, 0.0, 1)), 0.12]),
	garden_drip: () => {
		const drips = zeros(30);
		scatter(drips, 30, 75, at => put(drips, plink(rr(700, 2200), rr(0.2, 0.9), rr(0.006, 0.022)), at, rr(0.1, 1) ** 2));
		return sum(30, [unit(drips), 0.55], [unit(crickets(30, 5, 2900, 3600, 1.1)), 0.45], [unit(wind(30, 150, 420, 0.8, 0.5)), 0.8]);
	},
};

// ---- places that go on ----
const hum = (len, list) => gen(len, t => list.reduce((s, [f, a]) => s + a * Math.sin(TAU * f * t + f), 0));
const LOOPS = {
	lamp_hum: () => sum(6, [hum(6, [[100, 1], [200, 0.4], [300, 0.25], [500, 0.08]]), 1], [times(unit(fbp(noise(6), 2400, 6)), gen(6, t => Math.max(0, Math.sin(TAU * 100 * t)) ** 4)), 0.12]),
	transformer: () => sum(8, [hum(8, [[50, 0.5], [100, 1], [150, 0.3], [200, 0.45], [400, 0.12], [600, 0.05]]), 1], [unit(flp(noise(8), 250)), 0.15]),
	quay_water: () => sum(14, [unit(laps(14, 26, 0.8)), 1], [unit(flp(noise(14), 400)), 0.15]),
	steam: () => times(sum(9, [unit(flp(fhp(noise(9), 1800), 7000)), 1], [unit(fbp(noise(9), 700, 1)), 0.2]), drift(9, 1.7, 0.55, 1)),
	generator: () => {
		const y = zeros(8);
		for (let k = 0; k < 8 * 24; k++) put(y, sum(0.06, [ping(k % 2 ? 72 : 80, 0.014, 0.06), 1], [lp(burst(0.06, 0.001, 0.008), 900), 0.5]), k / 24 + rr(0, 0.0015), rr(0.8, 1));
		return sum(8, [unit(y), 1], [hum(8, [[48, 0.3], [96, 0.2], [192, 0.1]]), 1], [unit(fbp(noise(8), 1400, 1)), 0.08]);
	},
	// The boathouse stove: the low roar of the draught, small crackles and now and then a knot that pops.
	stove: () => {
		const y = zeros(16), small = [], pops = [];
		for (let k = 0; k < 30; k++) small.push(bp(burst(0.02, 0.0002, rr(0.0006, 0.004)), rr(1400, 5200), rr(1, 3)));
		for (let k = 0; k < 6; k++) pops.push(sum(0.12, [bp(burst(0.12, 0.0003, 0.006), rr(700, 1500), 2), 2], [ping(rr(240, 420), 0.012, 0.12), 0.5]));
		scatter(y, 16, 130, at => put(y, small[rnd() * 30 | 0], at + rr(-0.05, 0.05) + 0.05, rr(0.1, 1) ** 3));
		scatter(y, 16, 9, at => put(y, pops[rnd() * 6 | 0], at, rr(0.35, 0.8)));
		return sum(16, [unit(y), 1], [times(unit(flp(fhp(noise(16), 70), 380)), drift(16, 3.5, 0.55, 1.15)), 0.9]);
	},
	// Guy wires in a hard wind: thin whistling notes that come and go.
	wire_sing: () => sum(18, ...[[430, 1], [655, 0.7], [910, 0.45], [1320, 0.2]].map(([f, g]) => [times(unit(fbp(noise(18), f, 55)), map(drift(18, 0.45, -0.5, 1), v => Math.max(0, v))), g])),
	clock: () => { const y = zeros(2); put(y, bp(burst(0.04, 0.0002, 0.004), 3200, 4), 0.25); put(y, bp(burst(0.04, 0.0002, 0.004), 2300, 4), 1.25, 0.8); return y; },
};

// ---- single sounds, several of each ----
// A voice-like tone: a buzzy source whose pitch follows a line, through two resonances.
function cry(len, pitch, form, roughness = 0) {
	let ph = 0;
	const src = gen(len, t => { ph += pitch(t / len) * (1 + roughness * (rnd() - 0.5)) / R; const p = ph % 1; return (p < 0.35 ? Math.sin(Math.PI * p / 0.35) : -0.3) * Math.sin(Math.PI * Math.min(1, t / len)) ** 0.6; });
	return sum(len, [bp(src, form[0], 3), 1], [bp(src, form[1], 5), 0.6]);
}
function gull() {
	const y = zeros(2.6), base = rr(620, 820); let at = 0.02;
	for (let k = 0, n = 2 + (rnd() * 3 | 0); k < n; k++) {
		const len = k ? rr(0.16, 0.27) : rr(0.35, 0.55);
		put(y, cry(len, u => base * (1.1 + 0.55 * Math.sin(Math.PI * Math.min(1, u * 1.4)) - 0.3 * u), [1700, 3100], 0.05), at, 1 - k * 0.12);
		at += len + rr(0.06, 0.14);
	}
	return far(y, 2.6, 0.35);
}
function horn(f) {
	const len = 3.2, y = gen(len, t => { let s = 0; for (let h = 1; h <= 12; h++) s += Math.sin(TAU * f * h * t + h) / h + 0.6 * Math.sin(TAU * f * 1.19 * h * t) / h; return s * Math.min(1, t / 0.25) * Math.min(1, (len - t) / 0.5); });
	return far(lp(y, 650), 5, 0.8);
}
// Metal or wood under strain: stick and slip, ringing the frame.
function creak(f, len, res) {
	let ph = 0; const rate = drift(len, 3, f * 0.6, f * 1.4);
	const src = gen(len, (t, i) => { ph += rate[i] / R; if (ph >= 1) { ph -= 1; return rr(0.5, 1); } return 0; });
	const shape = map(src, (v, t) => v * Math.sin(Math.PI * t / len) ** 1.5);
	return far(sum(len, [bp(shape, res, 18), 1], [bp(shape, res * 1.73, 14), 0.7], [bp(shape, res * 2.9, 10), 0.35]), len + 0.5, 0.4);
}
function halyard() {
	const y = zeros(1.6); let at = 0.02;
	for (let k = 0, n = 2 + (rnd() * 4 | 0); k < n; k++) {
		put(y, sum(0.25, [ping(rr(1500, 1700), 0.035, 0.25), 0.5], [ping(rr(3900, 4300), 0.018, 0.25), 0.3], [bp(burst(0.25, 0.0002, 0.003), 2800, 2), 1]), at, rr(0.35, 1));
		at += rr(0.09, 0.32);
	}
	return y;
}
function sheet() {
	const len = 1.7, y = zeros(len);
	for (let k = 0, n = 5 + (rnd() * 9 | 0); k < n; k++) {
		const hit = sum(0.4, [ping(rr(180, 260), 0.07, 0.4), 0.5], [ping(rr(520, 760), 0.05, 0.4), 0.45], [ping(rr(1300, 1900), 0.025, 0.4), 0.25], [bp(burst(0.4, 0.001, 0.02), 1600, 0.8), 1.2]);
		put(y, hit, rr(0, 1) ** 1.6 * 1.2, rr(0.15, 1));
	}
	return y;
}
const drip = () => far(plink(rr(800, 1900), rr(0.4, 1.4), rr(0.012, 0.03)), 0.7, 0.45);
function weld() {
	const len = rr(1.0, 2.4), y = zeros(len);
	for (let k = 0; k < len * 260; k++) put(y, burst(0.008, 0.0001, rr(0.0004, 0.002)), rr(0, len - 0.02), rr(0.05, 1) ** 2);
	const gate = drift(len, 9, -0.2, 1.4);
	return map(sum(len, [unit(hp(y, 1500)), 1], [unit(bp(noise(len), 4200, 0.7)), 0.35], [hum(len, [[100, 1], [300, 0.5]]), 0.4]), (v, t, i) => v * Math.max(0, Math.min(1, gate[i])) * Math.min(1, t / 0.02) * Math.min(1, (len - t) / 0.05));
}
function dog() {
	const y = zeros(1.5), base = rr(330, 460);
	for (let k = 0, n = 1 + (rnd() * 3 | 0); k < n; k++) put(y, cry(rr(0.11, 0.18), u => base * (1.25 - 0.5 * u), [700, 1300], 0.3), 0.02 + k * rr(0.28, 0.36), rr(0.7, 1));
	return far(lp(y, 1600), 2.2, 0.9);
}
function bell() {
	const f = 330, y = zeros(5);
	for (const [m, a, tau] of [[0.5, 0.5, 2.6], [1, 1, 1.9], [1.19, 0.6, 1.4], [1.5, 0.35, 1.0], [2, 0.55, 0.9], [2.74, 0.25, 0.5], [3.76, 0.15, 0.3]])
		put(y, ping(f * m * rr(0.998, 1.002), tau, 4.9, 0.004), 0, a);
	return far(lp(y, 2500), 5, 0.5);
}
// A crow somewhere off: two to four hoarse caws.
function crow() {
	const y = zeros(2.2), base = rr(430, 560);
	for (let k = 0, at = 0.02, n = 2 + (rnd() * 3 | 0); k < n; k++) {
		const len = rr(0.2, 0.3);
		put(y, cry(len, u => base * (1.12 - 0.28 * u), [1150, 1850], 1.6), at, rr(0.7, 1));
		at += len + rr(0.08, 0.16);
	}
	return far(lp(y, 3200), 2.6, 0.5);
}
// Rails warming in the sun: a few dry ticks and a faint ring.
function railTick() {
	const y = zeros(1.1);
	for (let k = 0, n = 2 + (rnd() * 4 | 0); k < n; k++)
		put(y, sum(0.25, [bp(burst(0.25, 0.0002, 0.002), rr(2400, 4200), 3), 2], [ping(rr(1800, 2600), 0.04, 0.25), 0.25]), rr(0, 0.8), rr(0.25, 1));
	return y;
}
const SINGLES = {
	crow: [crow, crow, crow], rail_tick: [railTick, railTick, railTick],
	gull: [gull, gull, gull, gull], horn: [() => horn(96), () => horn(122)],
	creak_crane: [() => creak(34, 1.8, 420), () => creak(22, 2.4, 330), () => creak(48, 1.1, 510)],
	creak_hull: [() => creak(16, 2.6, 110), () => creak(26, 1.7, 160), () => creak(11, 2.2, 90)],
	halyard: [halyard, halyard, halyard], tin_sheet: [sheet, sheet, sheet], drip: [drip, drip, drip, drip],
	weld: [weld, weld, weld], dog: [dog, dog, dog], bell: [bell, bell],
};

// ---- writing ----
// The loudest tenth of a second, in dB.
function loudness(x) { let best = 0; const w = N(0.1); for (let i = 0; i < x.length; i += w >> 1) { let s = 0; for (let j = i; j < i + w; j++) s += (x[j] || 0) ** 2; best = Math.max(best, s / w); } return 10 * Math.log10(best || 1e-12); }
const rms = x => { let s = 0; for (const v of x) s += v * v; return 10 * Math.log10(s / x.length); };
const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "amb-"));
const only = process.argv.slice(2), levels = {};
const table = path.join(OUT, "levels.gd");
if (only.length && fs.existsSync(table)) for (const m of fs.readFileSync(table, "utf8").matchAll(/&"(\w+)": \[([-\d.]+), (\d+)\]/g)) levels[m[1]] = [+m[2], +m[3]];
fs.mkdirSync(path.join(OUT, "sounds"), { recursive: true });
function save(file, x, target) {
	// Brought to the target level, but never so far that a peak passes -1 dB.
	const g = Math.min(Math.pow(10, target / 20), 0.89 / peak(x));
	const y = map(x, v => v * g);
	const wav = path.join(tmp, file + ".wav");
	D.write(wav, [y]);
	execFileSync("ffmpeg", ["-v", "error", "-y", "-i", wav, "-ar", "32000", "-c:a", "libvorbis", "-q:a", "2", "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", path.join(OUT, "sounds", file + ".ogg")]);
	fs.unlinkSync(wav);
	return y;
}
const seed = name => { let h = 2166136261; for (const c of name) h = Math.imul(h ^ c.charCodeAt(0), 16777619); reseed(h >>> 0); };
for (const [group, table_] of [["bed", BEDS], ["loop", LOOPS]])
	for (const name in table_) {
		if (only.length && !only.includes(name)) continue;
		seed(name);
		let x = fhp(table_[name](), 35);
		// Beds by their average, small loops the same way.
		const y = save(name, x, -rms(x) - 20);
		levels[name] = [+loudness(y).toFixed(1), 0];
	}
for (const name in SINGLES) {
	if (only.length && !only.includes(name)) continue;
	let total = 0;
	SINGLES[name].forEach((make, i) => {
		seed(name + i);
		let x = hp(make(), 35);
		x = D.fade(x, 0.003, 0.05);
		const y = save(name + "_" + (i + 1), x, -loudness(x) - 16);
		total += loudness(y);
	});
	levels[name] = [+(total / SINGLES[name].length).toFixed(1), SINGLES[name].length];
}
fs.rmdirSync(tmp);
fs.writeFileSync(table, "extends Object\n## Written by art/audio/ambience/make.js: how loud each sound is (dB, its loudest tenth of a\n## second) and how many variations it has (0: it is a loop).\n\nconst SOUNDS := {\n" +
	Object.keys(levels).sort().map(k => `\t&"${k}": [${levels[k][0]}, ${levels[k][1]}],\n`).join("") + "}\n");
console.log(Object.keys(levels).length, "sounds");
