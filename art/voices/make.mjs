// Makes spoken lines from start to finish: words to sounds, sounds to speech, speech to the character's own voice
// and through the radio or loudspeaker if that is where it comes from.
//
// node art/voices/make.mjs <jobs.json> <out folder> [first]
// A job: {"id": "l1_030", "who": "marrow", "take": "A", "say": "...", "mood": "calm", "through": "air"}
// Voices are described in cast.json. Everything runs on this PC, from downloads/ (see CREDITS.md).
import { execFileSync } from "node:child_process";
import { existsSync, mkdirSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const here = dirname(fileURLToPath(import.meta.url));
const root = resolve(here, "../..");
const [, , jobs_file, out, pace = ""] = process.argv;
const python = join(root, "tools/blender/blender-5.3.1-windows-x64/5.3/python/bin/python.exe");
const cast = JSON.parse(readFileSync(join(here, "cast.json"), "utf8"));
const MOODS = { calm: 1.0, dry: 0.98, tense: 1.1, low: 0.94, warm: 0.96, cold: 0.95, hurried: 1.18 };
const RATE = 24000;
/// How loud finished speech is, measured where somebody is speaking.
const LEVEL = -19.0;

const work = join(out, "work");
mkdirSync(join(work, "raw"), { recursive: true });
const jobs = JSON.parse(readFileSync(jobs_file, "utf8"));
const person = job => cast[job.who].takes[job.take ?? cast[job.who].chosen];

writeFileSync(join(work, "words.json"), JSON.stringify(jobs.map(job => ({
	id: job.id, say: job.say, accent: person(job).accent, voice: person(job).voice, manner: job.manner ?? 0,
	speed: (person(job).speed ?? 1) * (MOODS[job.mood] ?? 1),
}))));
execFileSync("node", [join(here, "phonemes.mjs"), join(root, "downloads/phonemizer/unpacked/package/dist/phonemizer.js"), join(work, "words.json"), join(work, "sounds.json")], { stdio: "inherit" });
execFileSync(python, ["-I", join(here, "speak.py"), join(root, "downloads/onnxruntime/unpacked"), join(root, "downloads/kokoro"), join(work, "sounds.json"), join(work, "raw"), pace].filter(Boolean), { stdio: "inherit" });

/// Loudness of the parts where there is speech, in dB.
function level_of(file) {
	const bytes = readFileSync(file);
	const samples = new Int16Array(bytes.buffer, bytes.byteOffset + 44, (bytes.length - 44) >> 1);
	const blocks = [];
	for (let at = 0; at + 480 <= samples.length; at += 480) {
		let sum = 0;
		for (let i = at; i < at + 480; i++) sum += (samples[i] / 32768) ** 2;
		blocks.push(sum / 480);
	}
	const top = Math.max(...blocks);
	const active = blocks.filter(b => b > top * 0.01);
	return 10 * Math.log10(active.reduce((a, b) => a + b, 0) / active.length);
}

const ffmpeg = args => execFileSync("ffmpeg", ["-v", "error", "-y", ...args]);

/// The person: build, pitch, age and grain, then the clean-up every line gets.
function shape(who) {
	const chain = [];
	const size = who.size ?? 1, bend = 2 ** ((who.pitch ?? 0) / 12);
	if (size !== 1 || bend !== 1) {
		// Played slower everything sounds bigger. Then the pace and the wanted pitch are put back without touching that.
		if (size !== 1) chain.push(`asetrate=${Math.round(RATE / size)}`, `aresample=${RATE}`);
		chain.push(`rubberband=tempo=${size}:pitch=${size * bend}:formant=preserved:transients=smooth`);
	}
	if (who.tremble) chain.push(`vibrato=f=5.3:d=${0.09 * who.tremble}`, `tremolo=f=4.7:d=${0.22 * who.tremble}`);
	if (who.rough) chain.push(`tremolo=f=43:d=${0.3 * who.rough}`, `volume=${4 + 8 * who.rough}dB`, `asoftclip=type=tanh`, `volume=${-3 - 6 * who.rough}dB`);
	chain.push("highpass=f=80", "equalizer=f=280:t=q:w=1.1:g=-1.5", `equalizer=f=3000:t=q:w=1:g=${who.bright ?? 1.5}`, "deesser=i=0.25",
		"acompressor=threshold=-24dB:ratio=2.6:attack=6:release=110");
	return chain;
}

const THROUGH = {
	air: () => [],
	// A hand-held set: narrow, squashed, a little torn.
	radio: () => ["highpass=f=420", "highpass=f=380", "lowpass=f=3300", "lowpass=f=3500", "volume=10dB", "asoftclip=type=atan:threshold=0.7", "equalizer=f=1700:t=q:w=0.9:g=4", "acompressor=threshold=-20dB:ratio=6:attack=3:release=60"],
	// A horn on a pole, with the yard answering.
	speaker: () => ["highpass=f=450", "lowpass=f=4000", "volume=7dB", "asoftclip=type=tanh", "equalizer=f=1300:t=q:w=1:g=4", "aecho=0.9:0.55:85|170|310:0.34|0.24|0.15"],
};

for (const job of jobs) {
	const raw = join(work, "raw", job.id + ".wav"), shaped = join(work, job.id + "_shaped.wav"), done = join(out, job.id + ".wav");
	// What is already finished stays. Delete a file to have it made again.
	if (!existsSync(raw) || existsSync(done)) continue;
	const through = job.through ?? "air";
	ffmpeg(["-i", raw, "-af", [...shape(person(job)), ...THROUGH[through](), `aresample=${RATE}`].join(","), "-ac", "1", "-c:a", "pcm_s16le", "-bitexact", shaped]);
	const gain = LEVEL - level_of(shaped) + (job.mood === "low" ? -2 : 0);
	const loud = `volume=${gain.toFixed(2)}dB,alimiter=limit=0.89:level=false`;
	if (through === "radio") {
		// The set opens with a click, hisses under the voice and closes with a short rush of noise.
		ffmpeg(["-i", shaped, "-f", "lavfi", "-i", `anoisesrc=r=${RATE}:color=pink:amplitude=0.5:seed=${job.id.length * 7 + 3}`, "-filter_complex",
			`[0]${loud},adelay=130,apad=pad_dur=0.2[v];[1]highpass=f=500,lowpass=f=3600,asplit=3[h][c][t];[h]volume=0.016[hiss];[c]atrim=0:0.045,afade=t=out:st=0.01:d=0.035,volume=0.30[click];` +
			`[t]atrim=0:0.13,afade=t=in:d=0.01,afade=t=out:st=0.05:d=0.08,volume=0.34,asetpts=PTS-STARTPTS[tail];[v][hiss]amix=inputs=2:duration=first:normalize=0[a];[click][a]amix=inputs=2:duration=longest:normalize=0[b];[b][tail]concat=n=2:v=0:a=1[o]`,
			"-map", "[o]", "-ac", "1", "-c:a", "pcm_s16le", "-bitexact", done]);
	} else {
		ffmpeg(["-i", shaped, "-af", loud, "-ac", "1", "-c:a", "pcm_s16le", "-bitexact", done]);
	}
	rmSync(shaped);
}
console.log(jobs.length + " lines made");
