// Fetches one file out of Godot's official export kit (a 1.35 GB zip on GitHub) without loading the rest of it.
//   node art/exe/fetch_template.js            lists the Windows files with their sizes
//   node art/exe/fetch_template.js <name>     fetches that one into tools/export/ and checks it against the zip's checksum
const https = require("https"), fs = require("fs"), path = require("path"), zlib = require("zlib");
const SOURCE = "https://github.com/godotengine/godot-builds/releases/download/4.8-stable/Godot_v4.8-stable_export_templates.tpz";
const final = (u) => new Promise((r, j) => https.get(u, { method: "HEAD", headers: { "User-Agent": "template-reader/1.0" } }, (s) => { s.resume(); if (s.headers.location) r(final(s.headers.location)); else if (s.statusCode === 200) r([u, Number(s.headers["content-length"])]); else j(new Error("status " + s.statusCode)); }).on("error", j).end());
const part = (u, from, to) => new Promise((r, j) => https.get(u, { headers: { "User-Agent": "template-reader/1.0", Range: `bytes=${from}-${to}` } }, (s) => { if (s.statusCode !== 206) { s.resume(); return j(new Error("no partial answer: " + s.statusCode)); } const b = []; s.on("data", (d) => b.push(d)); s.on("end", () => r(Buffer.concat(b))); s.on("error", j); }).on("error", j));
const table = Array.from({ length: 256 }, (_, n) => { let c = n; for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1; return c >>> 0; });
const crc = (b) => { let c = 0xffffffff; for (let i = 0; i < b.length; i++) c = table[(c ^ b[i]) & 255] ^ (c >>> 8); return (c ^ 0xffffffff) >>> 0; };
(async () => {
	const [url, size] = await final(SOURCE), tail = await part(url, size - 66000, size - 1), end = tail.lastIndexOf(Buffer.from([0x50, 0x4b, 5, 6]));
	const count = tail.readUInt16LE(end + 10), long = tail.readUInt32LE(end + 12), start = tail.readUInt32LE(end + 16), list = await part(url, start, start + long - 1), files = [];
	for (let i = 0, at = 0; i < count; i++) { const n = list.readUInt16LE(at + 28); files.push({ name: list.toString("utf8", at + 46, at + 46 + n), how: list.readUInt16LE(at + 10), crc: list.readUInt32LE(at + 16), packed: list.readUInt32LE(at + 20), full: list.readUInt32LE(at + 24), at: list.readUInt32LE(at + 42) }); at += 46 + n + list.readUInt16LE(at + 30) + list.readUInt16LE(at + 32); }
	const wanted = process.argv[2];
	if (!wanted) { for (const f of files.filter((f) => /windows|version/.test(f.name))) console.log(f.name, "to load", (f.packed / 1048576).toFixed(1), "MB, unpacked", (f.full / 1048576).toFixed(1), "MB"); return; }
	const f = files.find((f) => path.basename(f.name) === wanted), head = await part(url, f.at, f.at + 29), from = f.at + 30 + head.readUInt16LE(26) + head.readUInt16LE(28);
	const raw = await part(url, from, from + f.packed - 1), out = f.how === 8 ? zlib.inflateRawSync(raw) : raw;
	if (out.length !== f.full || crc(out) !== f.crc) throw new Error("checksum does not fit, nothing written");
	fs.writeFileSync(path.join(__dirname, "../../tools/export", wanted), out); console.log(wanted, (out.length / 1048576).toFixed(1), "MB written, checksum fits");
})().catch((e) => { console.error(String(e)); process.exit(1); });
