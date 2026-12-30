// The body and what flies at it: steps on snow and on gravel, the rattle of kit at a run, the heartbeat and
// breathing of someone badly hurt or out of breath, a bullet going past (its crack, then its whizz) and a
// ricochet singing off. Synthesised; no recordings.
//
// node art/audio/body.js game/audio/sounds
const D = require("./dsp.js");
const K = require("./kit.js");
const { R, N, rnd, rr, reseed, zeros, gen, noise, lp, hp, bp, map, norm, env, mix, sweep, modes, grains, sat } = D;
const { thunk, clink, tick, cloth, out } = K;
const DIR = process.argv[2];
require("fs").mkdirSync(DIR, { recursive: true });
let seed = 3300;
const s = () => reseed(seed++);
const save = (name, x, db, fout = 0.04) => out(DIR, name, x, db, fout);

// Grit under a boot: short bursts, thickest as the weight comes on, heel and then toe.
function crunch(len, count, low, high, size) {
	const g = grains(len, count, 0.0, len * 0.55, size, len * 0.22);
	const toe = grains(len, Math.round(count * 0.6), len * 0.28, len * 0.8, size, len * 0.18);
	return norm(lp(hp(mix(len, [g, 0], [toe, -4]), low), high));
}

for (let v = 1; v <= 6; v++) {
	// Snow: a soft thud, then the squeaking crunch of it packing down.
	s();
	const squeak = map(bp(noise(0.3), 1500 + v * 90, 6), (a, t) => a * Math.max(0, Math.sin(Math.PI * Math.min(1, t / 0.22))) * (0.55 + 0.45 * Math.sin(t * 2 * Math.PI * (52 + v * 4))));
	save(`step_snow_${v}`, mix(0.32, [env(lp(noise(0.12), 300), 0.006, 0.03), -2], [crunch(0.32, 340, 500, 4200 + v * 150, 0.004), -3],
		[norm(squeak), -13], [thunk(80 + v * 3, 0.03), -9, 0.005]), -4, 0.06);
	// Gravel: stones knocking and sliding over one another.
	s();
	const stones = [];
	for (let k = 0; k < 14; k++) {
		const f = rr(900, 4200);
		stones.push([norm(modes(0.03, [[f, 1, rr(0.002, 0.006)], [f * 1.63, 0.5, 0.002]])), -8 - rnd() * 14, Math.pow(rnd(), 1.4) * 0.17]);
	}
	save(`step_gravel_${v}`, mix(0.3, [thunk(95 + v * 4, 0.028), -5], [crunch(0.3, 150, 700, 7000, 0.006), -4], ...stones), -4, 0.05);
}

// Kit on a running man: webbing, a buckle, a magazine knocking.
for (let v = 1; v <= 4; v++) {
	s();
	save(`gear_${v}`, mix(0.22, [cloth(0.18, 1000 + v * 140, 0.012, 0.035), -2], [clink(2100 + v * 230, 0.012), -16, rr(0.01, 0.05)],
		[tick(3400, 0.002), -14, rr(0.04, 0.08)], [thunk(230 + v * 18, 0.012), -9, rr(0.015, 0.04)]), -6, 0.05);
}

// The heart: two dull beats close together.
s();
save("heartbeat_1", mix(0.5,
	[env(sweep(0.18, 92, 46, 0.03), 0.008, 0.035), 0], [env(lp(noise(0.08), 130), 0.01, 0.02), -8],
	[env(sweep(0.18, 104, 54, 0.025), 0.006, 0.028), -4, 0.17]), -3, 0.1);

// A breath through an open mouth: air shaped by the throat.
function breath(len, centre, att, hold, tau, grit) {
	const air = noise(len);
	const throat = mix(len, [bp(air, centre, 2.2), 0], [bp(air, centre * 2.6, 3), -7], [lp(air, centre * 0.7), -14]);
	return map(norm(throat), (a, t) => a * Math.min(1, t / att) * (t < att + hold ? 1 : Math.exp(-(t - att - hold) / tau)) *
		(1 + grit * Math.sin(t * 2 * Math.PI * 31)));
}
for (let v = 1; v <= 2; v++) {
	// Hurt: a catching breath in and a shaking one out.
	s();
	save(`breath_hurt_${v}`, mix(1.3, [breath(0.45, 1150 + v * 90, 0.18, 0.08, 0.06, 0.25), -4], [breath(0.75, 720 + v * 60, 0.05, 0.12, 0.17, 0.45), 0, 0.5]), -5, 0.15);
	// Winded from running: deeper and quicker, and nothing catches.
	s();
	save(`breath_run_${v}`, mix(1.05, [breath(0.4, 950 + v * 80, 0.14, 0.08, 0.05, 0.05), -3], [breath(0.55, 620 + v * 50, 0.04, 0.1, 0.13, 0.1), 0, 0.45]), -5, 0.12);
}

// Past the ear: the crack of a bullet faster than sound, then the air it tears, falling away.
for (let v = 1; v <= 4; v++) {
	s();
	const crack = mix(0.04, [env(hp(noise(0.02), 2500), 0.00005, 0.0016), 0], [env(sweep(0.01, 5200, 900, 0.001), 0.00005, 0.0012), -3],
		[env(hp(noise(0.02), 1800), 0.00005, 0.0012), -9, 0.006 + v * 0.001]);
	const air = noise(0.26);
	const high = bp(air, 4200, 3), mid = bp(air, 2000 + v * 120, 3.5), low = bp(air, 850, 3);
	const whizz = map(high, (a, t, i) => {
		const k = Math.min(1, t / 0.2);
		const band = k < 0.5 ? a * (1 - 2 * k) + mid[i] * 2 * k : mid[i] * (2 - 2 * k) + low[i] * (2 * k - 1);
		return band * Math.min(1, t / 0.012) * Math.exp(-Math.max(0, t - 0.03) / 0.055);
	});
	save(`near_miss_${v}`, mix(0.28, [norm(crack), 0], [norm(whizz), -8, 0.012]), -2, 0.06);
}

// Off a hard edge: the bent bullet tumbling away, its whine wobbling down.
for (let v = 1; v <= 3; v++) {
	s();
	const from = 2900 + v * 520, len = 0.65;
	let ph = 0;
	const whine = gen(len, (t) => {
		const f = from * (0.42 + 0.58 * Math.exp(-t / 0.22)) * (1 + 0.045 * Math.sin(t * 2 * Math.PI * (23 + v * 6)));
		ph += 2 * Math.PI * f / R;
		return (Math.sin(ph) + 0.3 * Math.sin(ph * 2.02)) * Math.min(1, t / 0.006) * Math.exp(-t / (0.12 + v * 0.02));
	});
	save(`ricochet_${v}`, sat(mix(len, [tick(2600, 0.003), -2], [whine, -4, 0.004], [norm(env(bp(noise(len), from * 0.7, 4), 0.01, 0.09)), -14, 0.004]), 1.3), -6, 0.1);
}
// A bullet into a body: the short crack of it arriving, the wet smack, the dull weight under them.
for (let v = 1; v <= 4; v++) {
	s();
	const wet = map(bp(noise(0.16), 750 + v * 110, 1.2), (a, t) => a * (0.55 + 0.45 * Math.abs(Math.sin(t * 2 * Math.PI * (43 + v * 6)))));
	save(`impact_flesh_${v}`, sat(mix(0.24,
		[env(bp(noise(0.02), 2900 + v * 220, 1), 0.0001, 0.0025), 1],
		[norm(env(wet, 0.001, 0.03)), 0, 0.003],
		[env(sweep(0.18, 210, 72, 0.016), 0.001, 0.035), -2, 0.002],
		[norm(env(lp(noise(0.12), 560), 0.001, 0.028)), -4, 0.002],
		[cloth(0.14, 1500 + v * 90, 0.004, 0.028), -13, 0.016]), 2), -2);
}

// A blade on a wall: the scrape and the thin ring of steel.
for (let v = 1; v <= 2; v++) {
	s();
	const f = 2300 + v * 340;
	save(`knife_wall_${v}`, mix(0.4, [tick(3200, 0.003), 0], [norm(env(bp(noise(0.14), 4800 - v * 500, 1.6), 0.002, 0.035)), -6, 0.004],
		[norm(modes(0.38, [[f, 1, 0.09], [f * 1.58, 0.6, 0.06], [f * 2.47, 0.3, 0.035]])), -9, 0.002], [thunk(180, 0.014), -8]), -5, 0.08);
}
// The menus: dry clicks of small metal parts and cloth. No tones, so nothing beeps.
const catchClick = (len, pitch, weight) => mix(len,
	[env(bp(noise(len), pitch, 1.4), 0.0002, 0.0032), 0],
	[env(hp(noise(len), 5000), 0.0001, 0.001), -9],
	[env(lp(noise(len), 700), 0.0008, 0.007), weight]);
s();
save("ui_move_1", mix(0.07, [catchClick(0.05, 2700, -10), 0], [cloth(0.06, 1500, 0.004, 0.012), -20]), -9, 0.015);
s();
save("ui_select_1", mix(0.2, [catchClick(0.06, 1900, -5), 0], [catchClick(0.06, 3100, -9), -2, 0.052],
	[thunk(210, 0.014), -8, 0.052], [cloth(0.14, 1100, 0.01, 0.028), -17, 0.02]), -6, 0.04);
console.log("body sounds written", (D.size() / 1024).toFixed(0), "KB");
