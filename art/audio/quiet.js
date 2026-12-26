// Shots through a silencer: no crack and no echo, only a muffled thump, a puff of gas and the gun's own clatter,
// which is suddenly the loudest part. Four kinds, each in four takes.
//   node art/audio/quiet.js <folder>
const { D, rr, take, onset, C, out } = require("./kit.js");
const { noise, lp, hp, bp, pk, norm, env, mix, cut, pitch, sat, sweep, map, reseed } = D;
const DIR = process.argv[2];
require("fs").mkdirSync(DIR, { recursive: true });
// src: the recording under it and where its shots start. body: [from Hz, to Hz, seconds]. gas: [from Hz, to Hz, seconds, dB].
// clack: [sample, speed, dB, seconds after the shot]. crack: dB of what is left of the bullet's own crack.
const KINDS = {
	rifle: { src: ["Savage 10 .300 Blackout/T_27P.wav", [0.952, 4.968]], sp: 1.05, len: 0.27, body: [185, 88, 0.036], gas: [650, 4200, 0.03, -3], clack: [["k3", 1.0, -6, 0.032], ["k5", 1.15, -12, 0.062]], crack: -19 },
	smg: { src: ["Walther PPQ/X_39P.wav", [1.407, 6.444, 10.660]], sp: 0.95, len: 0.2, body: [215, 112, 0.024], gas: [900, 5200, 0.02, -2], clack: [["k3", 1.25, -5, 0.024], ["k2", 1.4, -12, 0.045]], crack: -26 },
	pistol: { src: ["Ruger Mark III/R_35P.wav", [0.481, 4.483]], sp: 0.8, len: 0.2, body: [235, 120, 0.022], gas: [1000, 5600, 0.022, -1], clack: [["k1", 1.35, -5, 0.03], ["k2", 1.6, -11, 0.055]], crack: -30 },
	sniper: { src: ["Savage 10 .300 Blackout/T_27P.wav", [0.952, 4.968]], sp: 0.86, len: 0.42, body: [150, 62, 0.06], gas: [420, 3800, 0.05, -3], clack: [["k5", 0.95, -15, 0.05]], crack: -13 },
};
Object.entries(KINDS).forEach(([name, k], n) => {
	const source = take(k.src[0])[0];
	for (let v = 0; v < 4; v++) {
		reseed(9100 + n * 16 + v);
		const j = () => rr(0.92, 1.08), sp = k.sp * [1, 0.98, 1.025, 0.99][v];
		const at = onset(source, k.src[1][v % k.src[1].length]);
		const real = pitch(norm(cut(source, at - 0.0004, k.len * sp + 0.05)), sp);
		const muffled = env(lp(lp(hp(real, 90), 1500), 1900), 0.0012, k.body[2] * 1.3, 0.008);
		const thump = env(sweep(k.len, k.body[0] * j(), k.body[1], 0.02), 0.0015, k.body[2], 0.006);
		const gas = env(lp(hp(noise(k.len), k.gas[0]), k.gas[1]), 0.0011, k.gas[2] * j(), 0.004);
		const breath = env(bp(noise(k.len), 1500, 0.7), 0.012, k.gas[2] * 2.4);
		const crack = env(hp(real, 2600), 0.0003, 0.007, 0.001);
		let y = mix(k.len, [norm(muffled), -2], [thump, -4], [norm(gas), k.gas[3]], [norm(breath), -15], [norm(crack), k.crack]);
		y = sat(y, 1.35);
		const parts = [[y, 0]];
		for (const [c, speed, db, when] of k.clack) parts.push([env(hp(pitch(C(c), speed * rr(0.96, 1.05)), 700), 0.0008, 0.03, 0.012), db, when * rr(0.92, 1.1)]);
		y = pk(lp(hp(mix(k.len, ...parts), 70), 9000), 320, 1.1, 2);
		y = map(y, (a, t) => a * (t < k.len * 0.45 ? 1 : Math.exp(-(t - k.len * 0.45) / (k.len * 0.13))));
		out(DIR, `shot_quiet_${name}_${v + 1}`, y, -1.0, 0.04, 0.0002);
	}
});
