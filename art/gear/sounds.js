// The sounds of thrown things and gadgets, all synthesised. Run: node art/gear/sounds.js <game folder>
const D = require(process.env.DSP || "../audio/dsp.js");
const fs = require("fs");
const { R, rnd, rr, noise, gen, lp, hp, bp, env, mix, norm, map, fade, sweep, modes, grains, sat, write, reseed } = D;
const out = require("path").join(process.argv[2], "gear/sounds");
fs.mkdirSync(out, { recursive: true });
reseed(77);
const save = (name, x, db = -3) => write(`${out}/${name}.wav`, [fade(norm(hp(x, 30), db), 0.0005, 0.03)]);
const click = (f, tau = 0.012) => norm(env(hp(noise(0.06), f), 0.0002, tau));
const tone = (len, f, att = 0.003, tau = 0.05) => env(gen(len, t => Math.sin(2 * Math.PI * f * t)), att, tau);
const hiss = (len, f) => env(bp(noise(len), f, 0.6), 0.25, len * 0.55, len * 0.3);

// A flash: a hard crack and a bright ringing tail. A stun: deeper, with a thump in the chest.
save("flash_bang", sat(mix(1.2, [click(900, 0.03), 0], [env(noise(0.6), 0.0005, 0.07), -2], [env(lp(noise(1.2), 2500), 0.002, 0.25), -12], [modes(1.0, [[3400, 1, 0.2], [5100, 0.6, 0.12]]), -14]), 2.5), -1);
save("stun_bang", sat(mix(1.4, [env(sweep(0.7, 160, 46, 0.06), 0.001, 0.18), 0], [env(lp(noise(0.5), 1400), 0.0005, 0.08), -2], [click(1500), -7], [env(lp(noise(1.4), 700), 0.01, 0.35), -13]), 2.2), -1);
save("ring", mix(4.0, [env(gen(4.0, t => Math.sin(2 * Math.PI * 4350 * t) * (1 + 0.15 * Math.sin(2 * Math.PI * 5 * t))), 0.05, 1.1, 0.7), 0], [tone(4.0, 3150, 0.2, 0.9), -11]), -9);
save("smoke_hiss", mix(3.0, [hiss(3.0, 3200), 0], [env(grains(3.0, 90, 0, 1.5, 0.004, 0.8), 0.001, 1.2), -10], [click(1200), -4]), -8);
save("gas_hiss", mix(3.0, [hiss(3.0, 5600), 0], [env(bp(noise(3.0), 700, 2), 0.3, 1.0), -9], [click(1800), -4]), -9);
// Three coughs: two or three barks each through a throat.
for (let v = 1; v <= 3; v++) {
  const bark = (f, len) => { const n = env(noise(len), 0.012, len * 0.28); return mix(len, [bp(n, f, 2.2), 0], [bp(n, f * 2.7, 3), -5], [env(sweep(len, 190 - v * 20, 120 - v * 10, 0.05), 0.01, len * 0.25), -9]); };
  save(`cough_${v}`, sat(mix(0.95, [bark(520 + v * 70, 0.22), 0], [bark(470 + v * 50, 0.26), -2, 0.25 + v * 0.02], [bark(420 + v * 40, 0.3), v === 2 ? -30 : -6, 0.55]), 1.8), -5);
}
save("sticky_hit", mix(0.25, [env(lp(noise(0.2), 900), 0.001, 0.03), 0], [click(2500, 0.008), -8], [env(sweep(0.2, 220, 90, 0.02), 0.001, 0.04), -4]), -5);
save("sticky_beep", mix(0.09, [tone(0.09, 3450, 0.001, 0.02), 0], [tone(0.09, 6900, 0.001, 0.01), -12]), -6);
save("axe_wood", sat(mix(0.5, [env(lp(noise(0.3), 1500), 0.0005, 0.02), 0], [modes(0.5, [[180, 1, 0.07], [430, 0.7, 0.05], [2950, 0.15, 0.18]]), -2], [click(2200), -6]), 1.8), -3);
save("axe_stone", mix(0.7, [click(1800, 0.01), 0], [modes(0.7, [[2350, 1, 0.16], [3720, 0.6, 0.1], [5900, 0.4, 0.06], [620, 0.5, 0.03]]), -4]), -4);
save("axe_body", sat(mix(0.4, [env(lp(noise(0.3), 600), 0.0008, 0.05), 0], [env(sweep(0.3, 140, 60, 0.03), 0.001, 0.07), 0], [env(bp(noise(0.3), 2400, 1), 0.012, 0.05), -10]), 2), -2);
save("place", mix(0.55, [env(lp(noise(0.2), 1100), 0.002, 0.03), -2], [click(3000, 0.006), -8, 0.12], [click(2200, 0.008), -5, 0.3], [modes(0.2, [[1650, 1, 0.03], [3900, 0.5, 0.02]]), -12, 0.3]), -8);
save("pick_up", mix(0.3, [env(bp(noise(0.3), 1300, 0.8), 0.03, 0.06), 0], [click(2600, 0.008), -6, 0.06], [modes(0.15, [[2100, 1, 0.03]]), -10, 0.1]), -9);
save("no_fit", mix(0.2, [tone(0.08, 330, 0.002, 0.04), 0], [tone(0.09, 262, 0.002, 0.04), 0, 0.09]), -10);
save("trip", mix(0.35, [click(2800, 0.006), 0], [click(1900, 0.01), -3, 0.07], [tone(0.2, 4100, 0.001, 0.05), -9, 0.09]), -3);
save("sensor_ping", mix(0.5, [tone(0.5, 1480, 0.004, 0.09), 0], [tone(0.5, 2960, 0.004, 0.05), -14]), -10);
save("clacker", mix(0.45, [click(1600, 0.008), 0], [modes(0.2, [[980, 1, 0.02], [2450, 0.6, 0.015]]), -5], [click(2400, 0.006), -3, 0.12], [click(2100, 0.006), -7, 0.2]), -5);
save("broken", mix(0.5, [env(noise(0.3), 0.0005, 0.035), -3], [env(grains(0.5, 40, 0, 0.3, 0.004, 0.1), 0.001, 0.2), -3], [modes(0.3, [[1400, 1, 0.05], [3300, 0.7, 0.04]]), -8]), -5);
save("last_word", mix(1.4, [env(sweep(1.4, 90, 45, 0.3), 0.01, 0.4), 0], [env(lp(noise(1.4), 300), 0.02, 0.35), -6], [tone(0.2, 70, 0.02, 0.09), -2, 0.55]), -5);
console.log("sounds written");
