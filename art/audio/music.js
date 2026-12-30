// The music: cuts of the CC0 tracks in downloads/music (sources in downloads/LEDGER.md), cut on the beat,
// loops joined without a click, each at the loudness written here, as Ogg Vorbis.
//
// node art/audio/music.js [name]     writes game/audio/music/<name>.ogg
const { execFileSync, spawnSync } = require("child_process"), fs = require("fs"), path = require("path");
const ROOT = path.join(__dirname, "../..");
const FROM = [path.join(ROOT, "downloads/music"), "C:/projects/BattleGrounds/downloads/music"].find((p) => fs.existsSync(p));
const TO = path.join(ROOT, "game/audio/music");
const R = 44100;
const N = (s) => Math.round(s * R);

// Loops give the beat (bpm) and a wish for the length; the cut lands on a whole number of bars where the track
// comes closest to repeating itself. Loudness in LUFS.
const TRACKS = {
	menu_1: { file: "judge-jury.mp3", start: 0.377, bpm: 120, seconds: 80, loudness: -20 },
	menu_2: { file: "covert-operations.mp3", start: 18.34, bpm: 95, seconds: 66, loudness: -20 },
	menu_3: { file: "infiltration.mp3", start: 27.45, bpm: 140, seconds: 82, loudness: -20 },
	last_minute: { file: "panic-mode.ogg", start: 4.25, bpm: 120, seconds: 16, loudness: -20 },
	story_dark: { file: "dark-ambient-drone.flac", start: 20, seconds: 56, loudness: -24, join: 4 },
	story_tense: { file: "trepidation.flac", start: 10, seconds: 56, loudness: -24, join: 3 },
	// The percussion loop's last five seconds rising into its first big hit, which lands as the match starts.
	countdown: { file: "cinematic-percussion-loop.wav", cut: [[7, 5], [0, 1.4]], rise: [-9, 5], fade: 0.9, loudness: -16 },
	// The end of "Storm Chasers": the last climb, the final hit and its ring.
	won: { file: "storm-chasers.wav", cut: [[75.4, 9.2]], fade: 1.5, loudness: -16 },
	// A part of the trailer piece winding down into silence.
	lost: { file: "generic-trailer-music.mp3", cut: [[72.6, 9.2]], fade: 2.5, loudness: -20 },
};

function decode(file) {
	const b = execFileSync("ffmpeg", ["-v", "quiet", "-threads", "1", "-i", path.join(FROM, file), "-ac", "2", "-ar", String(R), "-f", "f32le", "-"], { maxBuffer: 1 << 29 });
	return new Float32Array(b.buffer, b.byteOffset, b.length / 4);
}

// How alike the two seconds after a and after b are, by their loudness every 10 ms.
function alike(x, a, b) {
	const step = N(0.01), ea = [], eb = [];
	for (let k = 0; k < 200; k++) {
		let p = 0, q = 0;
		for (let i = 0; i < step; i += 4) {
			p += x[2 * (N(a) + k * step + i)] ** 2 || 0;
			q += x[2 * (N(b) + k * step + i)] ** 2 || 0;
		}
		ea.push(Math.sqrt(p));
		eb.push(Math.sqrt(q));
	}
	const mean = (v) => v.reduce((s, y) => s + y, 0) / v.length;
	const ma = mean(ea), mb = mean(eb);
	let top = 0, da = 0, db = 0;
	for (let k = 0; k < ea.length; k++) {
		top += (ea[k] - ma) * (eb[k] - mb);
		da += (ea[k] - ma) ** 2;
		db += (eb[k] - mb) ** 2;
	}
	return top / Math.sqrt(da * db + 1e-12);
}

function loopLength(x, t) {
	const bar = 240 / t.bpm;
	let best = { length: t.seconds, score: -2 };
	for (let bars = Math.round(t.seconds * 0.85 / bar); bars <= Math.round(t.seconds * 1.15 / bar); bars++) {
		for (let off = -0.02; off <= 0.02; off += 0.005) {
			const length = bars * bar + off;
			if (t.start + length + 2.5 > x.length / 2 / R) continue;
			const score = alike(x, t.start, t.start + length);
			if (score > best.score) best = { length, score, bars };
		}
	}
	return best;
}

// A loop: the first moments are blended out of what would have come after the end, so the join is seamless.
function loop(x, t) {
	const found = loopLength(x, t);
	const n = Math.min(N(found.length), x.length / 2 - N(t.start));
	const y = new Float32Array(n * 2);
	y.set(x.subarray(2 * N(t.start), 2 * N(t.start) + n * 2));
	const join = N(t.join || 0.03), after = N(t.start) + n;
	for (let i = 0; i < join; i++) {
		const k = i / join, into = Math.sin(k * Math.PI / 2), out = Math.cos(k * Math.PI / 2);
		for (let c = 0; c < 2; c++) y[2 * i + c] = y[2 * i + c] * into + x[2 * (after + i) + c] * out;
	}
	return { y, note: `${(n / R).toFixed(3)} s${found.bars ? `, ${found.bars} bars, match ${found.score.toFixed(2)}` : ""}` };
}

// A short piece: the given stretches one after another, joined over 10 ms, rising and fading as asked.
function piece(x, t) {
	const total = t.cut.reduce((s, c) => s + N(c[1]), 0);
	const y = new Float32Array(total * 2), join = N(0.01);
	let at = 0;
	for (const [from, len] of t.cut) {
		for (let i = 0; i < N(len); i++) {
			const k = Math.min(1, i / join, (N(len) - i) / join);
			for (let c = 0; c < 2; c++) y[2 * (at + i) + c] = x[2 * (N(from) + i) + c] * k;
		}
		at += N(len);
	}
	const fade = N(t.fade || 0.05);
	for (let i = 0; i < total; i++) {
		let g = Math.min(1, i / N(0.02));
		if (t.rise && i < N(t.rise[1])) g *= Math.pow(10, t.rise[0] * (1 - i / N(t.rise[1])) / 20);
		if (total - i < fade) g *= Math.sin((total - i) / fade * Math.PI / 2) ** 2;
		y[2 * i] *= g;
		y[2 * i + 1] *= g;
	}
	return { y, note: `${(total / R).toFixed(2)} s` };
}

// Loudness and true peak of raw stereo samples, as ffmpeg's ebur128 meter reads them.
function measure(y) {
	const run = spawnSync("ffmpeg", ["-hide_banner", "-nostats", "-threads", "1", "-f", "f32le", "-ar", String(R), "-ac", "2", "-i", "-", "-af", "ebur128=peak=true", "-f", "null", "-"],
		{ input: Buffer.from(y.buffer), maxBuffer: 1 << 26 });
	const tail = run.stderr.toString().split("Summary:")[1];
	return { loudness: parseFloat(tail.match(/I:\s+(-?[\d.]+)/)[1]), peak: parseFloat(tail.match(/Peak:\s+(-?[\d.]+)/)[1]) };
}

fs.mkdirSync(TO, { recursive: true });
for (const [name, t] of Object.entries(TRACKS)) {
	if (process.argv[2] && process.argv[2] !== name) continue;
	const x = decode(t.file);
	const { y, note } = t.cut ? piece(x, t) : loop(x, t);
	const before = measure(y);
	// Never closer than 1.5 dB to full scale, even if that leaves it a little under its loudness.
	const gain = Math.min(t.loudness - before.loudness, -1.5 - before.peak);
	const g = Math.pow(10, gain / 20);
	for (let i = 0; i < y.length; i++) y[i] *= g;
	const out = path.join(TO, `${name}.ogg`);
	spawnSync("ffmpeg", ["-v", "error", "-y", "-threads", "1", "-f", "f32le", "-ar", String(R), "-ac", "2", "-i", "-",
		"-c:a", "libvorbis", "-b:a", "104k", out], { input: Buffer.from(y.buffer) });
	const after = measure(y);
	console.log(`${name}: ${note}, ${after.loudness.toFixed(1)} LUFS, peak ${after.peak.toFixed(1)} dB, ${(fs.statSync(out).size / 1024).toFixed(0)} KB`);
}
