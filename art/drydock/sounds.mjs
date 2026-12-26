// Drydock's sounds, made from nothing but arithmetic: water at the quay, wind, gulls, the crane
// creaking, welding, a lamp's hum, far hammering and halyards on the masts.
// node art/drydock/sounds.mjs [out folder]
import { writeFileSync, mkdirSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const RATE = 22050;
const out = process.argv[2] ?? join(dirname(fileURLToPath(import.meta.url)), '../../game/maps/drydock/sound');
mkdirSync(out, { recursive: true });

let seed = 1;
const random = () => ((seed = (seed * 16807) % 2147483647) / 2147483647);
const noise = () => random() * 2 - 1;
const make = (seconds, at) => Float64Array.from({ length: Math.round(seconds * RATE) }, (_, i) => at(i / RATE, i));
const low = (cut) => { let y = 0; const k = 1 - Math.exp(-2 * Math.PI * cut / RATE); return (x) => (y += k * (x - y)); };
const band = (from, to) => { const a = low(to), b = low(from); return (x) => { const y = a(x); return y - b(y); }; };
const sine = (f, t) => Math.sin(2 * Math.PI * f * t);

/** A loop with no seam: the end is faded into the start. */
function loop(samples, seconds = 0.5) {
	const n = Math.round(seconds * RATE), long = samples.length - n;
	const made = samples.slice(0, long);
	for (let i = 0; i < n; i++) {
		const t = i / n;
		made[i] = samples[i] * Math.sqrt(t) + samples[long + i] * Math.sqrt(1 - t);
	}
	return made;
}

function save(name, samples, peak = 0.7) {
	let top = 1e-9;
	for (const x of samples) top = Math.max(top, Math.abs(x));
	const data = Buffer.alloc(samples.length * 2);
	samples.forEach((x, i) => data.writeInt16LE(Math.round(x / top * peak * 32767), i * 2));
	const head = Buffer.alloc(44);
	head.write('RIFF', 0); head.writeUInt32LE(36 + data.length, 4); head.write('WAVEfmt ', 8);
	head.writeUInt32LE(16, 16); head.writeUInt16LE(1, 20); head.writeUInt16LE(1, 22);
	head.writeUInt32LE(RATE, 24); head.writeUInt32LE(RATE * 2, 28); head.writeUInt16LE(2, 32);
	head.writeUInt16LE(16, 34); head.write('data', 36); head.writeUInt32LE(data.length, 40);
	writeFileSync(join(out, name + '.wav'), Buffer.concat([head, data]));
}

// Water slapping stone: a low swell with separate slaps, each a burst that darkens.
{
	const swell = band(60, 420), splash = band(350, 2400);
	const slaps = Array.from({ length: 16 }, () => ({ at: random() * 8, size: 0.3 + random() * 0.7, fall: 5 + random() * 9 }));
	save('water', loop(make(8.5, (t) => {
		let slap = 0;
		for (const s of slaps) {
			const age = t - s.at;
			if (age > 0 && age < 0.8) slap += s.size * Math.min(age / 0.05, 1) * Math.exp(-age * s.fall);
		}
		return swell(noise()) * (0.5 + 0.3 * sine(0.23, t) + 0.2 * sine(0.61, t)) + splash(noise()) * slap * 1.4;
	})));
}
// Wind over an open yard, with slow gusts.
{
	const body = band(90, 500), whistle = band(700, 1100);
	save('wind', loop(make(13, (t) => {
		const gust = 0.55 + 0.3 * sine(1 / 6, t) + 0.15 * sine(1 / 2.9, t + 1);
		return body(noise()) * gust + whistle(noise()) * gust * gust * 0.18;
	}), 1.0));
}
// Gulls: a few falling, rasping cries.
for (let n = 1; n <= 3; n++) {
	const cries = 2 + n;
	let phase = 0;
	save('gull_' + n, make(cries * 0.42 + 0.3, (t) => {
		const k = Math.floor(t / 0.42), u = (t - k * 0.42) / 0.34;
		if (k >= cries || u > 1) return 0;
		const f = (1150 - n * 60) * (1 + 0.35 * Math.sin(u * Math.PI * 0.9)) - 260 * u * u - k * 30;
		phase += f / RATE;
		const p = 2 * Math.PI * phase;
		const env = Math.sin(Math.PI * Math.min(u * 1.6, 1) * 0.5) * (1 - u) ** 0.6;
		return (Math.sin(p) + 0.6 * Math.sin(2 * p) + 0.35 * Math.sin(3 * p)) * env * (0.8 + 0.2 * sine(48, t));
	}), 0.5);
}
// The crane taking the wind: stick and slip of steel on steel.
for (let n = 1; n <= 2; n++) {
	const ring = band(180 * n, 700 * n), seconds = 1.8 + n * 0.4;
	let phase = 0;
	save('creak_' + n, make(seconds, (t) => {
		const u = t / seconds;
		phase += (28 + 46 * Math.sin(Math.PI * u) + 8 * sine(2.3, t)) / RATE;
		const tick = (phase % 1) < 0.08 ? 1 : 0;
		return (ring(tick + noise() * 0.04) * 3 + sine(212 * n, t) * 0.04) * Math.sin(Math.PI * u) ** 1.5;
	}), 0.6);
}
// Welding: a hiss that stutters and spits.
{
	const hiss = band(1800, 6500), buzz = low(900);
	let on = 1, hold = 0;
	save('weld', loop(make(6.5, (t) => {
		if (--hold <= 0) { on = random() < 0.62 ? 0.5 + random() : 0; hold = 200 + random() * 3500; }
		const spit = random() < 0.002 * on ? noise() * 4 : 0;
		const working = (t % 3.2) < 2.3 ? 1 : 0.04;
		return (hiss(noise()) * on + spit + buzz(Math.sign(sine(100, t))) * 0.25 * on) * working;
	}), 0.3), 0.55);
}
// A lamp's ballast.
save('hum', make(2, (t) => sine(100, t) + 0.4 * sine(200, t) + 0.18 * sine(300, t) + 0.05 * sine(600, t)), 0.3);
// Hammering across the water.
for (let n = 1; n <= 3; n++) {
	const dull = low(1300), blows = [0, 0.55, 1.12].slice(0, n === 3 ? 2 : 3);
	const pitch = 310 + n * 90;
	save('hammer_' + n, make(2.2, (t) => {
		let sum = 0;
		for (const at of blows) {
			const age = t - at;
			if (age > 0) sum += (sine(pitch, age) + 0.6 * sine(pitch * 2.76, age) + 0.3 * sine(pitch * 5.4, age) + noise() * Math.exp(-age * 90))
				* Math.exp(-age * 9);
		}
		return dull(sum);
	}), 0.6);
}
// A halyard ringing on a steel mast.
save('halyard', make(2.4, (t) => {
	let sum = 0;
	for (const [at, size] of [[0, 1], [0.21, 0.5], [0.9, 0.7], [1.55, 0.35]]) {
		const age = t - at;
		if (age > 0) sum += size * (sine(1760, age) + 0.5 * sine(2930, age) + 0.25 * sine(4410, age)) * Math.exp(-age * 14);
	}
	return sum;
}), 0.45);
