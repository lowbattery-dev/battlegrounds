// The sounds of things that break and burn (drums, gas bottles, panes of glass), all synthesised.
// Run: node art/fx/sounds.js <game folder>
const D = require(process.env.DSP || "../audio/dsp.js");
const fs = require("fs");
const { R, rnd, rr, noise, gen, lp, hp, bp, env, mix, norm, map, fade, sweep, modes, grains, sat, write, reseed, zeros } = D;
const out = require("path").join(process.argv[2], "fx/sounds");
fs.mkdirSync(out, { recursive: true });
reseed(131);
const save = (name, x, db = -3) => write(`${out}/${name}.wav`, [fade(norm(hp(x, 40), db), 0.0005, 0.03)]);
// A loop: the end is faded into the beginning, so that it goes round without a click.
function loop(name, x, db) {
  const y = norm(hp(x, 60), db), over = Math.floor(R * 0.15), n = y.length - over, z = new Float32Array(n);
  for (let i = 0; i < n; i++) { const k = i / over; z[i] = i < over ? y[i] * Math.sqrt(k) + y[n + i] * Math.sqrt(1 - k) : y[i]; }
  write(`${out}/${name}.wav`, [z]);
}
const click = (f, tau = 0.012) => norm(env(hp(noise(0.06), f), 0.0002, tau));
// A flutter that never repeats, for flames and jets.
const flutter = (x, rate, depth) => { let v = 0, to = 0; return map(x, (s, t, i) => { if (i % Math.floor(R / rate) === 0) to = rr(1 - depth, 1); v += (to - v) * 0.004; return s * v; }); };

// Burning petrol forced out of a bullet hole: a hard hiss over a low fluttering roar.
loop("leak", mix(2.2, [flutter(bp(noise(2.2), 4200, 0.7), 22, 0.4), 0], [flutter(lp(noise(2.2), 420), 14, 0.8), -3], [grains(2.2, 140, 0, 2.2, 0.003, 9), -9]), -8);
// A gas bottle blowing off: louder, higher, steady as a blow lamp.
loop("jet", sat(mix(1.6, [bp(noise(1.6), 1500, 0.8), 0], [hp(noise(1.6), 3500), -4], [flutter(lp(noise(1.6), 300), 30, 0.5), -2]), 1.8), -4);
// Steel fuel drum hit by a fall: a deep, dull clang.
for (let v = 1; v <= 2; v++) {
  save(`clang_${v}`, sat(mix(1.1, [modes(1.1, [[118 * v ** 0.3, 1, 0.22], [263, 0.8, 0.16], [437 + v * 20, 0.55, 0.12], [712, 0.4, 0.07], [1180 + v * 60, 0.2, 0.05]]), 0], [env(lp(noise(0.3), 1600), 0.0004, 0.025), -3], [click(2000), -10]), 1.6), -3);
}
// A bullet through a pane: one sharp tick and a creak of cracks.
save("glass_hole", mix(0.35, [click(3500, 0.006), 0], [modes(0.3, [[4300, 1, 0.03], [6700, 0.7, 0.02], [2900, 0.5, 0.04]]), -5], [grains(0.3, 26, 0.01, 0.16, 0.0015, 0.08), -6]), -4);
// The whole pane giving way: a crash, then splinters ringing on the floor.
const tinkle = (len, count, from, to) => { const y = zeros(len); for (let k = 0; k < count; k++) { const at = Math.floor(rr(from, to) * R), f = rr(2600, 8800), tau = rr(0.008, 0.05), a = rr(0.15, 1); for (let i = 0; i < R * 0.12 && at + i < y.length; i++) y[at + i] += a * Math.sin(2 * Math.PI * f * i / R) * Math.exp(-i / R / tau); } return y; };
for (let v = 1; v <= 2; v++) {
  save(`glass_break_${v}`, mix(1.4, [env(hp(noise(0.5), 2200), 0.0004, 0.07), -2], [click(1200, 0.02), 0], [tinkle(1.4, 90, 0.0, 0.25), -4], [tinkle(1.4, 70, 0.3, 0.75), -8], [grains(1.4, 60, 0.3, 0.8, 0.002, 0.3), -12]), -3);
}
// Splinters under a boot.
for (let v = 1; v <= 3; v++) {
  save(`glass_crunch_${v}`, mix(0.32, [grains(0.3, 80, 0, 0.16, 0.0012, 0.12), 0], [tinkle(0.3, 14, 0, 0.14), -8], [env(lp(noise(0.2), 700), 0.004, 0.04), -8]), -8);
}
// A bullet on a gas bottle: it rings.
save("tank_ring", mix(0.9, [modes(0.9, [[640, 1, 0.3], [1555, 0.6, 0.18], [2710, 0.35, 0.1], [4300, 0.2, 0.06]]), 0], [click(2500), -6]), -5);
console.log("sounds written");
