// Records every line of the story with the chosen voices and puts them in the game: game/audio/voices/<id>.ogg, and
// game/story/lines.json with who says what, how long it takes and where it comes from.
//
// node art/voices/all.mjs <work folder> [first]
// Lines whose words or voice have not changed since the last time are kept.
import { execFileSync } from "node:child_process";
import { createHash } from "node:crypto";
import { existsSync, mkdirSync, readFileSync, readdirSync, rmSync, writeFileSync } from "node:fs";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const here = dirname(fileURLToPath(import.meta.url));
const root = resolve(here, "../..");
const work = resolve(process.argv[2]), pace = process.argv[3] ?? "";
const to = join(root, "game/audio/voices");
mkdirSync(join(work, "work/raw"), { recursive: true });
mkdirSync(to, { recursive: true });
mkdirSync(join(root, "game/story"), { recursive: true });

const cast = JSON.parse(readFileSync(join(here, "cast.json"), "utf8"));
const names = readFileSync(join(here, "names.json"), "utf8");
const lines = readdirSync(join(here, "lines")).sort().flatMap(f => JSON.parse(readFileSync(join(here, "lines", f), "utf8")));
const jobs = lines.map(l => ({ id: l.id, who: l.who, say: l.say || l.text, mood: l.mood, through: l.through ?? "air" }));

// A line is made again when anything that shapes it has changed.
const marks_file = join(work, "marks.json");
const marks = existsSync(marks_file) ? JSON.parse(readFileSync(marks_file, "utf8")) : {};
for (const job of jobs) {
	const known = Object.keys(JSON.parse(names)).filter(n => job.say.includes(n)).map(n => JSON.parse(names)[n]);
	const mark = createHash("md5").update(JSON.stringify([job, cast[job.who].takes[cast[job.who].chosen], known])).digest("hex");
	if (marks[job.id] !== mark) for (const old of [join(work, job.id + ".wav"), join(work, "work/raw", job.id + ".wav"), join(to, job.id + ".ogg")]) rmSync(old, { force: true });
	marks[job.id] = mark;
}
writeFileSync(marks_file, JSON.stringify(marks));

// In small lots, so that stopping half-way loses little.
for (let at = 0; at < jobs.length; at += 24) {
	const lot = jobs.slice(at, at + 24).filter(j => !existsSync(join(to, j.id + ".ogg")));
	if (!lot.length) continue;
	writeFileSync(join(work, "lot.json"), JSON.stringify(lot));
	execFileSync("node", [join(here, "make.mjs"), join(work, "lot.json"), work, pace].filter(Boolean), { stdio: "inherit" });
	for (const job of lot) execFileSync("ffmpeg", ["-v", "error", "-y", "-i", join(work, job.id + ".wav"), "-c:a", "libvorbis", "-q:a", "4", "-map_metadata", "-1", join(to, job.id + ".ogg")]);
	console.log(`${Math.min(at + 24, jobs.length)} of ${jobs.length}`);
}

const table = {};
for (const line of lines) {
	const seconds = (readFileSync(join(work, line.id + ".wav")).length - 44) / 48000;
	table[line.id] = { who: line.who, text: line.text, through: line.through ?? "air", seconds: +seconds.toFixed(2) };
}
writeFileSync(join(root, "game/story/lines.json"), JSON.stringify(table, null, "\t") + "\n");
console.log(`all ${lines.length} lines are in the game, ${Math.round(Object.values(table).reduce((n, l) => n + l.seconds, 0) / 60)} minutes of speech`);
