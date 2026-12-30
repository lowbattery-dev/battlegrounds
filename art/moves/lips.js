#!/usr/bin/env node
// Works out how far the mouth opens through every spoken line, 20 times a second, from the loudness of its
// sound: game/characters/moves/lips.json, line name to a string of digits 0 to 9.
//   node art/moves/lips.js      (from the project's folder; needs ffmpeg)
const fs = require("fs"), path = require("path"), cp = require("child_process");
const game = path.join(__dirname, "..", "..", "game");
const voices = path.join(game, "audio", "voices"), out = {};
const RATE = 8000, STEP = RATE / 20;
for (const file of fs.readdirSync(voices).filter((f) => f.endsWith(".ogg")).sort()) {
	const made = cp.spawnSync("ffmpeg", ["-v", "error", "-i", path.join(voices, file), "-f", "s16le", "-ac", "1", "-ar", String(RATE), "-"], { maxBuffer: 1 << 28 });
	if (made.status !== 0) { console.log("cannot read", file); continue; }
	const loud = [];
	for (let at = 0; at + STEP * 2 <= made.stdout.length; at += STEP * 2) {
		let sum = 0;
		for (let i = 0; i < STEP; i++) sum += (made.stdout.readInt16LE(at + i * 2) / 32768) ** 2;
		loud.push(Math.sqrt(sum / STEP));
	}
	const full = [...loud].sort((a, b) => a - b)[Math.floor(loud.length * 0.95)] || 1;
	// Silence shuts the mouth; the rest is opened by how loud it is against the line's own loudest.
	out[file.slice(0, -4)] = loud.map((v) => Math.round(9 * Math.min(1, Math.max(0, v / full - 0.08) / 0.82) ** 0.8)).join("");
}
fs.writeFileSync(path.join(game, "characters", "moves", "lips.json"), JSON.stringify(out));
console.log("lines", Object.keys(out).length, "bytes", fs.statSync(path.join(game, "characters", "moves", "lips.json")).size);
