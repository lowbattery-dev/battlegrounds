// Turns written lines into the sound symbols the voice model reads, in the accent of whoever speaks.
// node art/voices/phonemes.mjs <phonemizer.js> <in.json> <out.json>
// in:  [{"id": "...", "say": "words", "accent": "british|rp|northern|scottish|western|irish|american"}]   out: the same with "sounds".
// Names and words the converter gets wrong are in names.json, written out in sounds.
// Each accent is done by a program of its own: the converter carries one accent over into the next line.
import { execFileSync } from "node:child_process";
import { readFileSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const [, , library, from, to, only] = process.argv;
const NAMES = JSON.parse(readFileSync(join(dirname(fileURLToPath(import.meta.url)), "names.json"), "utf8"));

const LANGUAGE = { british: "en-gb", rp: "en-gb-x-rp", northern: "en-gb-x-gbclan", scottish: "en-gb-scotland", american: "en-us",
	western: "en-us", irish: "en-us" };
const PAUSES = /(\s*[;:,.!?—…"“”]+\s*)+/g;
// The model writes each gliding vowel and each "tch" and "dge" as one letter.
const TOGETHER = [["æʊ", "W"], ["eɪ", "A"], ["aɪ", "I"], ["aʊ", "W"], ["ɔɪ", "Y"], ["dʒ", "ʤ"], ["tʃ", "ʧ"], ["ʍ", "hw"], ["ɫ", "l"], ["ɬ", "l"], ["x", "k"], ["ç", "k"], ["ʔ", "t"], ["ʲ", ""], ["\u0303", ""]];
const BY_ACCENT = {
	british: [["əʊ", "Q"], ["eə", "ɛː"], ["iə", "ɪə"], ["æ", "a"], ["r", "ɹ"]],
	northern: [["əʊ", "Q"], ["eə", "ɛː"], ["iə", "ɪə"], ["æ", "a"], ["r", "ɹ"]],
	// Tapped r, pure long vowels, and an r you can hear at the end of a word.
	scottish: [["ʉː", "u"], ["ʉ", "u"], [/ɜ(?!ː)/g, "əɹ"], [/r(?=[ˈˌ]?[aeiouɑɒɔəɛɜɪʊʌAIWYQ])/g, "ɾ"], ["r", "ɹ"], ["æ", "a"]],
	// The library has no West Country or Irish. Both sound every r, as Americans do, but with vowels of their own.
	western: [["oʊ", "Q"], ["ɚ", "əɹ"], ["æ", "a"], [/ɑː(?!ɹ)/g, "ɑ"], ["r", "ɹ"]],
	irish: [["oʊ", "oː"], [/A(?![a-z])/g, "eː"], ["ɚ", "əɹ"], ["æ", "a"], [/ɑː(?!ɹ)/g, "ɑ"], ["ɾ", "t"], ["r", "ɹ"]],
	american: [["oʊ", "O"], ["ɚ", "əɹ"], ["ɜːɹ", "ɜɹ"], ["ɜː", "ɜɹ"], ["ː", ""], ["r", "ɹ"]],
};
BY_ACCENT.rp = BY_ACCENT.british;

function swap(text, pairs) {
	for (const [what, by] of pairs) text = typeof what === "string" ? text.replaceAll(what, by) : text.replace(what, by);
	return text;
}

function tidy(sounds, accent) {
	sounds = swap(sounds, TOGETHER);
	sounds = swap(sounds, BY_ACCENT[accent]);
	// "a" and "an" keep their own weak vowel; inside words it is the usual one.
	sounds = sounds.replace(/ɐ(?!n? |n?$)|(?<=[^ ])ɐ/g, "ə");
	// A syllable with no vowel but l or n.
	sounds = sounds.replace(/(\S)\u0329/g, "ᵊ$1").replace(/(?<=[bdfɡkpstvzʃʒʧʤθðmn])əl(?=$|[ ;:,.!?—…"“”])/g, "ᵊl");
	return sounds;
}

/// Words with sounds of their own are cut out and put in as they are; what is between goes through the converter.
/// Besides the words in names.json, a line can write sounds itself between slashes, for that place only: I /ɹˈɛd/ it.
async function plain(text, accent) {
	const written = text.split(/\/([^/]+)\//);
	if (written.length > 1) {
		const all = [];
		for (let i = 0; i < written.length; i++) {
			if (i % 2) all.push(written[i]);
			else if (written[i].trim()) all.push(await plain(written[i], accent));
		}
		return all.join(" ");
	}
	const known = Object.keys(NAMES).sort((a, b) => b.length - a.length).map(n => n.replace(/[.*+?^${}()|[\]\\]/g, "\\$&"));
	const parts = text.split(new RegExp(`(?<![A-Za-z])(${known.join("|")})('s)?(?![A-Za-z])`));
	let out = [];
	for (let i = 0; i < parts.length; i += 3) {
		if (parts[i].trim()) out.push(tidy((await phonemize(parts[i], LANGUAGE[accent])).join(" "), accent));
		if (parts[i + 1]) {
			const entry = NAMES[parts[i + 1]];
			const sounds = typeof entry === "string" ? entry : entry[accent] ?? entry.any;
			out.push(sounds + (parts[i + 2] ? (/[ptkfθ]$/.test(sounds) ? "s" : /[szʃʒʧʤ]$/.test(sounds) ? "ɪz" : "z") : ""));
		}
	}
	return out.join(" ");
}

async function sounds_of(text, accent) {
	text = text.replace(/[‘’]/g, "'").replace(/\.\.\./g, "…").replace(/ - /g, " — ");
	let out = "", at = 0;
	for (const pause of text.matchAll(PAUSES)) {
		if (pause.index > at) out += await plain(text.slice(at, pause.index), accent);
		out += pause[0].replace(/\s+/g, " ").replace(/"/g, "");
		at = pause.index + pause[0].length;
	}
	if (at < text.length) out += await plain(text.slice(at), accent);
	return out.trim();
}

const lines = JSON.parse(readFileSync(from, "utf8"));
if (only) {
	var { phonemize } = await import(pathToFileURL(library).href);
	const out = {};
	for (const line of lines) if (line.accent === only) out[line.id] = await sounds_of(line.say, only);
	writeFileSync(to, JSON.stringify(out));
} else {
	const found = {};
	for (const accent of new Set(lines.map(l => l.accent))) {
		const part = `${to}.${accent}`;
		execFileSync("node", [fileURLToPath(import.meta.url), library, from, part, accent], { stdio: "inherit" });
		Object.assign(found, JSON.parse(readFileSync(part, "utf8")));
	}
	for (const line of lines) line.sounds = found[line.id];
	writeFileSync(to, JSON.stringify(lines, null, 1));
}
process.exit(0);
