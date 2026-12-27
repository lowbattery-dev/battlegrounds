// What hitting a person sounds like: the smack of the bullet, the tick of the marker, the thump of a kill, a body
// coming down with its gear, a gun hitting the ground, and the voices of the hurt. All synthesised; the voices are
// spoken by the offline voice model first (see voices()) and shaped here.
//
// node art/audio/feel.js <out folder> <folder with the spoken g1..g8.wav and d1..d6.wav>
// node art/audio/feel.js jobs <jobs.json>     writes the lines for art/voices/speak.py
const K_ = require("./kit.js"); const { D, R, rnd, cloth, thunk, clink, tick, press, out } = K_;
const { noise, lp, hp, bp, norm, env, mix, sweep, modes, grains, reseed, sat, map, pitch } = D;

// id, what is said, voice, pace
const LINES = [
	["g1", "ʌx!", "am_michael", 1.35], ["g2", "ʊh!", "am_eric", 1.3], ["g3", "hˈʌh!", "bm_george", 1.35], ["g4", "ˈæh!", "am_fenrir", 1.35],
	["g5", "ʔʊχ!", "bm_lewis", 1.3], ["g6", "ˈɔf!", "am_onyx", 1.3], ["g7", "ˈɑː!", "am_liam", 1.3], ["g8", "ŋˈʌh!", "am_adam", 1.3],
	["d1", "ˈɑːːh…", "am_michael", 0.9], ["d2", "ʊˈɑːh…", "bm_george", 0.95], ["d3", "ˈʌːːχ…", "am_eric", 0.9], ["d4", "ˈæːːh!", "am_fenrir", 1.0],
	["d5", "hˈɔːːh…", "bm_lewis", 0.95], ["d6", "ˈɜːːχ…", "am_onyx", 0.95],
];

if (process.argv[2] === "jobs") {
	require("fs").writeFileSync(process.argv[3], JSON.stringify(LINES.map(([id, sounds, name, speed]) =>
		({ id, sounds, voice: { [name]: 1 }, speed, manner: 0 }))));
	process.exit(0);
}

const DIR = process.argv[2], SPOKEN = process.argv[3];
require("fs").mkdirSync(DIR, { recursive: true });
const n = (name, x, db, fout = 0.03) => out(DIR, name, x, db, fout);
let seed = 9100; const s = () => reseed(seed++);

// A wet, dry-edged smack: cloth struck hard with something soft under it.
const smack = (f) => sat(mix(0.14,
	[norm(env(bp(noise(0.14), f, 0.9), 0.0004, 0.016)), 0],
	[norm(env(lp(noise(0.14), 700), 0.0008, 0.022)), -2],
	[env(sweep(0.14, 230, 95, 0.012), 0.001, 0.028), -3],
	[norm(env(hp(noise(0.05), 3800), 0.0002, 0.003)), -12]), 1.9);

// Heard where the man is.
[1, 2, 3, 4].forEach(v => { s(); n(`impact_flesh_${v}`, mix(0.2, [smack(1150 + v * 140), 0], [cloth(0.14, 1500 + v * 90, 0.004, 0.028), -13, 0.012]), -2); });

// Heard in the shooter's own ears, with the marker: short, never loud.
[1, 2, 3].forEach(v => { s(); n(`hit_${v}`, mix(0.11, [tick(2900 + v * 170, 0.004), -5], [clink(2250 + v * 110, 0.007), -12], [smack(900 + v * 90), -3, 0.002]), -5); });
[1, 2, 3].forEach(v => { s(); n(`hit_head_${v}`, mix(0.24, [tick(4300 + v * 200, 0.004), -3], [modes(0.24, [[2950 + v * 90, 1, 0.045], [4470, 0.55, 0.03], [6100, 0.25, 0.018]]), -7], [smack(1500), -8, 0.002]), -4); });
[1, 2, 3].forEach(v => { s(); n(`kill_${v}`, press(mix(0.42,
	[tick(2400, 0.005), -7], [smack(820 + v * 60), -6],
	// The low, satisfying thump under it.
	[env(sweep(0.42, 190 - v * 6, 58, 0.045), 0.002, 0.11), 0, 0.012],
	[norm(env(lp(noise(0.3), 260), 0.003, 0.06)), -5, 0.012],
	[modes(0.2, [[1320 + v * 40, 1, 0.035], [1980, 0.4, 0.025]]), -16, 0.03]), 1.6), -3, 0.08); });

// A man and his gear coming down.
[1, 2, 3].forEach(v => { s();
	const gear = [0.05, 0.11, 0.17].map((at, i) => [clink(1500 + rnd() * 1900, 0.018), -17 - i * 3, at + rnd() * 0.03]);
	n(`body_fall_${v}`, mix(0.6, [thunk(72 + v * 6, 0.075), 0], [norm(env(lp(noise(0.3), 520), 0.004, 0.06)), -3],
		[cloth(0.35, 900 + v * 80, 0.02, 0.07), -9, 0.015], [thunk(95, 0.045), -8, 0.11 + v * 0.01], ...gear,
		[grains(0.4, 34, 0.02, 0.24, 0.006, 0.07), -19]), -3, 0.12); });

// A gun on the ground: the knock, a second bounce and the rattle.
[1, 2, 3].forEach(v => { s();
	const knock = (f) => mix(0.24, [tick(2000, 0.003), -5], [thunk(170 + v * 20, 0.02), -5],
		[modes(0.22, [[f, 1, 0.04], [f * 1.83, 0.7, 0.03], [f * 3.1, 0.35, 0.018]]), 0]);
	n(`gun_drop_${v}`, mix(0.55, [knock(640 + v * 90), 0], [knock(880 + v * 70), -8, 0.11 + v * 0.015], [knock(760), -15, 0.19 + v * 0.02],
		[grains(0.3, 26, 0.03, 0.26, 0.004, 0.08), -20]), -4, 0.1); });

// The voices: the spoken sound, cut short, roughened and brought down a little.
const { execFileSync } = require("child_process");
function spoken(id) {
	const raw = execFileSync("ffmpeg", ["-v", "error", "-i", `${SPOKEN}/${id}.wav`, "-ac", "1", "-ar", String(R), "-f", "f32le", "-"], { maxBuffer: 1 << 26 });
	const x = Float32Array.from(new Float32Array(raw.buffer, raw.byteOffset, raw.length / 4));
	const top = x.reduce((a, b) => Math.max(a, Math.abs(b)), 0);
	let from = 0; while (from < x.length && Math.abs(x[from]) < top * 0.12) from++;
	return norm(x.slice(Math.max(0, from - 200)));
}
function voice(id, len, hold, fall, speed) {
	s();
	const said = pitch(spoken(id), speed);
	const rough = map(said, (a, t) => a * (1 + 0.35 * Math.sin(t * 2 * Math.PI * (38 + 6 * Math.sin(t * 9)))));
	const dry = lp(hp(sat(rough, 2.6), 110), 4200);
	// A breath of air through it, so it is a throat and not a reading voice.
	const air = map(bp(noise(dry.length / R), 1400, 0.8), (a, t, i) => a * Math.min(1, Math.abs(dry[i] || 0) * 3));
	return env(mix(len, [dry, 0], [norm(air), -20]), 0.006, fall, hold);
}
[1, 2, 3, 4, 5, 6, 7, 8].forEach(v => n(`grunt_${v}`, voice(`g${v}`, 0.34, 0.11, 0.05, 0.94 + 0.02 * (v % 4)), -4, 0.05));
[1, 2, 3, 4, 5, 6].forEach(v => n(`death_${v}`, voice(`d${v}`, 0.75, 0.2, 0.16, 0.9 + 0.02 * (v % 3)), -3, 0.15));
