// The killstreaks' sounds, made from tones, shaped noise and a few of the CC0 recordings' methods: rotor,
// jet, falling shells, radio clicks, fire, the little car, the sentry's motor. Run from the repo root:
//   node art/streaks/sounds.js game/audio/streaks
const fs = require("fs"), path = require("path");
const R = 44100, out = process.argv[2];
fs.mkdirSync(out, { recursive: true });
let seed = 4711;
const rnd = () => { seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0; return seed / 4294967296; };
const N = (s) => Math.round(s * R);
const zeros = (s) => new Float32Array(N(s));
const gen = (s, f) => { const x = zeros(s); for (let i = 0; i < x.length; i++) x[i] = f(i / R, i); return x; };
const noise = (s) => gen(s, () => rnd() * 2 - 1);
function biquad(x, type, f, q = 0.707) {
  const w = 2 * Math.PI * Math.min(f, R * 0.45) / R, c = Math.cos(w), al = Math.sin(w) / (2 * q);
  let b0, b1, b2; const a0 = 1 + al, a1 = -2 * c, a2 = 1 - al;
  if (type === "lp") { b0 = (1 - c) / 2; b1 = 1 - c; b2 = b0; }
  else if (type === "hp") { b0 = (1 + c) / 2; b1 = -(1 + c); b2 = b0; }
  else { b0 = al; b1 = 0; b2 = -al; }
  const y = new Float32Array(x.length); let x1 = 0, x2 = 0, y1 = 0, y2 = 0;
  for (let i = 0; i < x.length; i++) { const v = (b0 * x[i] + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2) / a0; x2 = x1; x1 = x[i]; y2 = y1; y1 = v; y[i] = v; }
  return y;
}
const lp = (x, f, q) => biquad(x, "lp", f, q), hp = (x, f, q) => biquad(x, "hp", f, q), bp = (x, f, q) => biquad(x, "bp", f, q);
const map = (x, f) => { const y = new Float32Array(x.length); for (let i = 0; i < x.length; i++) y[i] = f(x[i], i / R, i); return y; };
const peak = (x) => { let p = 0; for (const v of x) p = Math.max(p, Math.abs(v)); return p || 1; };
const norm = (x, db = -1) => { const g = Math.pow(10, db / 20) / peak(x); return map(x, (v) => v * g); };
function mix(len, ...parts) {
  const y = zeros(len);
  for (const [x, db = 0, at = 0] of parts) { const g = Math.pow(10, db / 20) / peak(x), o = N(at); for (let i = 0; i < x.length && i + o < y.length; i++) y[i + o] += x[i] * g; }
  return y;
}
const env = (x, att, tau, hold = 0) => map(x, (v, t) => v * (t < att ? t / att : t < att + hold ? 1 : Math.exp(-(t - att - hold) / tau)));
const sat = (x, drive) => map(norm(x, 0), (v) => Math.tanh(v * drive) / Math.tanh(drive));
function tone(len, freq) { let ph = 0; return gen(len, (t) => { ph += 2 * Math.PI * (typeof freq === "function" ? freq(t) : freq) / R; return Math.sin(ph); }); }
function fade(x, fin = 0.004, fout = 0.02) {
  const y = Float32Array.from(x), a = N(fin), b = N(fout);
  for (let i = 0; i < a && i < y.length; i++) y[i] *= i / a;
  for (let i = 0; i < b && i < y.length; i++) y[y.length - 1 - i] *= i / b;
  return y;
}
// A loop without a seam: the tail is cross-faded into the head.
function seamless(x, over = 0.25) {
  const n = N(over), y = x.slice(0, x.length - n);
  for (let i = 0; i < n; i++) { const t = i / n; y[i] = y[i] * Math.sqrt(t) + x[x.length - n + i] * Math.sqrt(1 - t); }
  return y;
}
function write(name, x, db = -1) {
  const y = norm(x, db), buf = Buffer.alloc(44 + y.length * 2);
  buf.write("RIFF", 0); buf.writeUInt32LE(36 + y.length * 2, 4); buf.write("WAVEfmt ", 8);
  buf.writeUInt32LE(16, 16); buf.writeUInt16LE(1, 20); buf.writeUInt16LE(1, 22); buf.writeUInt32LE(R, 24);
  buf.writeUInt32LE(R * 2, 28); buf.writeUInt16LE(2, 32); buf.writeUInt16LE(16, 34); buf.write("data", 36); buf.writeUInt32LE(y.length * 2, 40);
  for (let i = 0; i < y.length; i++) buf.writeInt16LE(Math.max(-32767, Math.min(32767, Math.round(y[i] * 32767))), 44 + i * 2);
  fs.writeFileSync(path.join(out, name + ".wav"), buf);
}

// ---- the radio and the tablet
const hiss = (s) => bp(noise(s), 1900, 0.8);
write("radio_on", mix(0.28, [env(hp(noise(0.02), 1800), 0.0005, 0.004), 0], [fade(hiss(0.16)), -12, 0.03], [env(tone(0.05, 1250), 0.002, 0.03, 0.02), -10, 0.19]), -4);
write("radio_off", mix(0.2, [fade(hiss(0.09)), -10], [env(hp(noise(0.02), 1500), 0.0005, 0.004), 0, 0.1]), -5);
write("tablet_tap", mix(0.08, [env(tone(0.05, 2100), 0.001, 0.012), 0], [env(hp(noise(0.02), 3000), 0.0005, 0.003), -6]), -8);
write("earned", mix(0.75, [env(tone(0.5, 784), 0.006, 0.12), 0], [env(tone(0.5, 1568), 0.006, 0.07), -10], [env(tone(0.55, 1175), 0.006, 0.18), -1, 0.11], [env(hp(noise(0.02), 2000), 0.0005, 0.003), -14]), -5);

// ---- the helicopter: blade slap about eleven times a second, over the turbine and the gearbox
const BEAT = 1 / 10.8;
function rotor(seconds, bright) {
  const parts = [];
  for (let k = 0; k * BEAT < seconds; k++) {
    const at = k * BEAT + (rnd() - 0.5) * 0.002, strong = k % 2 ? -1.6 : 0;
    parts.push([env(tone(0.09, (t) => 46 + 60 * Math.exp(-t / 0.012)), 0.003, 0.022), strong, at]);
    parts.push([env(lp(noise(0.08), bright, 0.9), 0.004, 0.016), strong - 4, at + 0.004]);
    parts.push([env(bp(noise(0.05), 900, 0.7), 0.002, 0.008), strong - 13, at]);
  }
  return mix(seconds, ...parts);
}
const swell = (x, depth) => map(x, (v, t) => v * (1 - depth + depth * (0.5 + 0.5 * Math.cos(2 * Math.PI * t / BEAT))));
const body = 3.0;
write("rotor", seamless(sat(mix(body, [rotor(body, 420), 0], [swell(lp(noise(body), 260), 0.7), -8], [swell(bp(noise(body), 1400, 0.5), 0.5), -20], [tone(body, 87), -17], [tone(body, 1180), -34], [bp(noise(body), 3600, 4), -30]), 1.7), 0.21), -1);
write("turbine", seamless(mix(2.0, [bp(noise(2.0), 2800, 6), 0], [tone(2.0, 3120), -8], [tone(2.0, 1575), -12], [hp(noise(2.0), 5000), -14]), 0.2), -6);

// ---- the spotter plane: a small two-stroke far up
write("drone_prop", seamless(lp(sat(mix(2.0, [tone(2.0, 118), 0], [tone(2.0, 236), -5], [tone(2.0, 354), -10], [bp(noise(2.0), 800, 1), -15]), 2.5), 1800), 0.2), -3);

// ---- the jet: it rips over, loudest as it passes (the middle of the file, at 2.2 s)
const PASS = 2.2;
const near = (t) => 1 / (1 + Math.pow((t - PASS) / (t < PASS ? 0.55 : 0.85), 2));
const roar = mix(5.0, [lp(noise(5.0), 500), 0], [bp(noise(5.0), 1500, 0.6), -5], [hp(noise(5.0), 3000), -13], [tone(5.0, (t) => 1900 - 900 / (1 + Math.exp(-(t - PASS) * 5))), -19]);
const tear = map(lp(noise(5.0), 30), (v) => Math.max(0, v));
write("jet_pass", fade(sat(map(roar, (v, t, i) => v * near(t) * (1 + tear[i] * 5 * near(t))), 2.4), 0.3, 0.6), -0.5);

// ---- mortar: a far thump, and the fall (the whistle drops in pitch and ends at the hit)
write("mortar_thump", mix(1.1, [env(tone(0.5, (t) => 52 + 90 * Math.exp(-t / 0.02)), 0.002, 0.11), 0], [env(lp(noise(0.5), 500), 0.002, 0.07), -4], [env(lp(noise(1.0), 180), 0.02, 0.35), -10, 0.05]), -2);
const FALL = 1.5;
const whistle = tone(FALL, (t) => 780 + 1500 * Math.pow(1 - t / FALL, 1.5) + 14 * Math.sin(t * 61));
const air = bp(noise(FALL), 1700, 1.2);
write("whistle", fade(map(mix(FALL, [whistle, 0], [tone(FALL, (t) => (780 + 1500 * Math.pow(1 - t / FALL, 1.5)) * 1.985), -15], [air, -13]), (v, t) => v * Math.pow(t / FALL, 1.3)), 0.2, 0.012), -2);

// ---- burning petrol: the roar of the wave, then the fire with its crackle
const rush = mix(2.6, [lp(noise(2.6), 700), 0], [bp(noise(2.6), 240, 0.7), 0], [hp(noise(2.6), 2500), -15]);
write("fire_burst", sat(map(rush, (v, t) => v * (t < 0.12 ? t / 0.12 : Math.exp(-(t - 0.12) / 0.8))), 2.2), -0.5);
const ticks = zeros(4.0);
for (let k = 0; k < 130; k++) { const at = N(rnd() * 3.9), len = N(0.001 + rnd() * 0.006), a = 0.15 + rnd() * rnd(); for (let i = 0; i < len && at + i < ticks.length; i++) ticks[at + i] += (rnd() * 2 - 1) * a * Math.exp(-3 * i / len); }
const flicker = map(lp(noise(4.0), 9), (v) => v);
const low = lp(noise(4.0), 380);
write("fire_loop", seamless(mix(4.0, [map(low, (v, t, i) => v * (0.75 + flicker[i] * 12)), 0], [bp(noise(4.0), 1100, 0.6), -15], [hp(ticks, 900), -6]), 0.4), -3);

// ---- the sentry: its motor turning, and the two notes when it has someone
write("servo", seamless(lp(mix(1.0, [sat(tone(1.0, 212), 3), 0], [tone(1.0, 1270), -12], [bp(noise(1.0), 2300, 2), -16]), 3200), 0.1), -6);
write("sentry_lock", mix(0.4, [env(tone(0.08, 1480), 0.002, 0.2, 0.06), 0], [env(tone(0.12, 1960), 0.002, 0.06, 0.06), 0, 0.12]), -6);

// ---- the little car: an electric whine
write("rc_motor", seamless(mix(1.5, [sat(tone(1.5, (t) => 340 + 6 * Math.sin(t * 40)), 2), 0], [tone(1.5, 1360), -9], [bp(noise(1.5), 2600, 1.5), -14], [lp(noise(1.5), 250), -10]), 0.15), -5);
write("rc_arm", mix(0.5, [env(tone(0.09, 1700), 0.002, 0.2, 0.07), 0], [env(tone(0.09, 1700), 0.002, 0.2, 0.07), 0, 0.16]), -7);

// ---- the crate, its parachute and the smoke marker
write("chute_open", mix(0.7, [env(lp(noise(0.3), 900), 0.004, 0.05), 0], [env(bp(noise(0.6), 420, 0.8), 0.05, 0.16), -6, 0.03]), -3);
write("crate_thud", mix(0.8, [env(tone(0.3, (t) => 55 + 80 * Math.exp(-t / 0.015)), 0.002, 0.07), 0], [env(bp(noise(0.3), 320, 1.4), 0.001, 0.05), -3], [env(hp(noise(0.2), 1500), 0.001, 0.02), -12], [env(bp(noise(0.5), 2400, 5), 0.002, 0.06), -20, 0.03]), -2);
write("smoke_hiss", fade(map(hp(noise(3.0), 1600), (v, t) => v * Math.exp(-t / 1.4)), 0.05, 0.5), -8);
write("alarm", mix(1.0, [env(tone(0.28, 930), 0.005, 0.3, 0.2), 0], [env(tone(0.28, 930), 0.005, 0.3, 0.2), 0, 0.5]), -10);
console.log(fs.readdirSync(out).filter((f) => f.endsWith(".wav")).map((f) => f + " " + ((fs.statSync(path.join(out, f)).size - 44) / 2 / R).toFixed(2) + "s").join(", "));
