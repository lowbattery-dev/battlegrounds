// Measures the loops: the jump at the seam against the jumps inside, how much the loudness
// wanders, and whether it rises and falls in a pattern. "node check.js <folder>" also draws
// a spectrogram of each into that folder.
const { execFileSync } = require("child_process");
const fs = require("fs"), path = require("path");
const DIR = path.join(__dirname, "../../../game/audio/ambience/sounds");
const pictures = process.argv[2];
let worst = 0;
for (const file of fs.readdirSync(DIR).filter(f => f.endsWith(".ogg"))) {
	const src = path.join(DIR, file);
	const b = execFileSync("ffmpeg", ["-v", "error", "-i", src, "-f", "f32le", "-"], { maxBuffer: 1 << 28 });
	const x = new Float32Array(b.buffer, b.byteOffset, b.length / 4), n = x.length;
	const looped = !/_\d\.ogg$/.test(file);
	if (pictures) execFileSync("ffmpeg", ["-v", "error", "-y", "-i", src, "-lavfi", "showspectrumpic=s=900x220:legend=0:scale=log:fscale=lin", path.join(pictures, file.replace(".ogg", ".png"))]);
	if (!looped) continue;
	// Jumps from one sample to the next, and the one from the last to the first.
	const jumps = []; for (let i = 1; i < n; i += 7) jumps.push(Math.abs(x[i] - x[i - 1]));
	jumps.sort((a, c) => a - c);
	const seam = Math.abs(x[0] - x[n - 1]) / (jumps[(jumps.length * 0.999) | 0] || 1e-9);
	const env = []; for (let i = 0; i + 3200 <= n; i += 3200) { let s = 0; for (let j = i; j < i + 3200; j++) s += x[j] * x[j]; env.push(10 * Math.log10(s / 3200 + 1e-12)); }
	const mean = env.reduce((a, c) => a + c, 0) / env.length, d = env.map(v => v - mean), m = d.length;
	const power = d.reduce((a, c) => a + c * c, 0) / m;
	// The strongest repeat at any lag from two seconds to half the loop.
	let again = 0, lag = 0;
	for (let k = 20; k <= m / 2; k++) { let s = 0; for (let i = 0; i < m; i++) s += d[i] * d[(i + k) % m]; const r = s / m / (power || 1); if (r > again) { again = r; lag = k; } }
	worst = Math.max(worst, seam);
	console.log(file.padEnd(18), (n / 32000).toFixed(1).padStart(5), "s  seam", seam.toFixed(2), " wander", Math.sqrt(power).toFixed(1), "dB  repeat", again.toFixed(2), "at", (lag / 10).toFixed(1), "s");
}
console.log("worst seam", worst.toFixed(2), "(1 = as big as the largest jumps inside)");
