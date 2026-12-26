// The little white pictures of thrown things, gadgets and perks. Run: node art/gear/icons.js <game folder>
const fs = require("fs"), path = require("path");
const out = path.join(process.argv[2], "ui/gear/icons");
fs.mkdirSync(out, { recursive: true });
const fill = d => `<path fill="#fff" d="${d}"/>`;
const line = (d, w = 2) => `<path fill="none" stroke="#fff" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round" d="${d}"/>`;
const dot = (x, y, r) => `<circle cx="${x}" cy="${y}" r="${r}" fill="#fff"/>`;
const ring = (x, y, r, w = 1.6) => `<circle cx="${x}" cy="${y}" r="${r}" fill="none" stroke="#fff" stroke-width="${w}"/>`;
const cap = fill("M7 3h7v4H7z") + line("M14 4l4 2v7", 1.6) + ring(4.5, 4, 2.4, 1.3);
const icons = {
  // Thrown.
  sticky: dot(12, 15, 7.5) + line("M12 3v4M3 8l3.5 3M21 8l-3.5 3M3 23l3.5-3M21 23l-3.5-3", 2.2),
  axe: line("M6 24L16 5", 2.8) + fill("M13 2c5-1 9 2 9 8-3-2-6-2-9-1l-3-2z"),
  flash: cap + fill("M6 8h9v17H6z") + line("M18 16h4M17.5 21l3 2.5M17.5 11l3-2", 1.4),
  stun: cap + fill("M5 8h11v3H5zM6 12h9v9H6zM5 22h11v3H5z"),
  smoke: cap + fill("M5 8h11v17H5z") + `<path stroke="#000" stroke-opacity=".5" d="M5 13h11M5 19h11"/>`,
  gas: cap + fill("M5 8h11v17H5z") + `<path fill="#000" fill-opacity=".55" d="M10.5 11l4.5 9H6z"/>`,
  decoy: fill("M4 10h10v12H4z") + ring(9, 16, 3, 1.4).replace("#fff", "#000") + line("M17 12a6 6 0 010 8M20 9a11 11 0 010 14", 1.6),
  // Gadgets.
  tripwire: fill("M5 14q7-3 14 0v7H5z") + line("M7 21l-2 4M17 21l2 4", 1.6) + line("M9 12L2 3M15 12l7-9", 1.1),
  charge: fill("M4 9h16v13H4z") + `<path fill="#000" fill-opacity=".45" d="M7 12h10v4H7z"/>` + line("M8 9V5h8", 1.4) + dot(16, 5, 1.8),
  sensor: fill("M9 16h6v7H9zM5 23h14v2H5z") + dot(12, 13, 3.5) + line("M6 11a7 7 0 0112 0M3 8a11 11 0 0118 0", 1.5),
  beacon: line("M12 10v13M7 24l5-7 5 7", 1.8) + dot(12, 7, 3) + line("M6 3a8 8 0 000 8M18 3a8 8 0 010 8", 1.5),
  // Perks: body.
  light_kit: line("M3 8h9M2 14h7M4 20h9") + line("M12 5l9 9-9 9", 2.4),
  pack_mule: fill("M5 9h14v15H5z") + line("M8 9V6h8v3", 1.8) + `<path stroke="#000" stroke-width="2" d="M12 13v8M8 17h8"/>`,
  low_profile: line("M2 15q10-9 20 0-10 9-20 0z", 1.6) + dot(12, 15, 3) + line("M4 24L20 5", 2.4),
  padding: fill("M12 2l9 3v8c0 6-4 10-9 12-5-2-9-6-9-12V5z"),
  head_start: fill("M13 2L4 15h6l-1 11 11-15h-7z"),
  // Hands.
  deep_cut: fill("M2 12h10l5 2-5 2H2z") + line("M18 5v18", 3) + line("M20 14h3", 1.6),
  long_breath: ring(12, 13, 8) + line("M12 1v7M12 18v7M0 13h7M17 13h7", 1.6),
  steady_grip: ring(12, 13, 4) + line("M4 6v-1h4M20 6V5h-4M4 20v1h4M20 20v1h-4", 2),
  quick_hands: line("M19 9a8 8 0 10.5 7", 2.4) + fill("M21 3v9h-9z"),
  kitted_out: fill("M2 10h16v4h-6l-2 8H6l1-8H2zM19 10h4v3h-4z") + line("M9 4v4M7 6h4", 1.6) + line("M17 18v6M14 21h6", 1.6),
  // Senses.
  clear_head: ring(12, 12, 8, 2) + fill("M9 19h6v5H9z") + line("M8 12l3 3 5-6", 2),
  long_legs: line("M7 3l5 8-6 6M12 11l7 3 1 9M6 17H2", 2.4),
  soft_soles: fill("M7 3c5-1 6 5 5 11H7C4 10 4 4 7 3zM7 17h5v3c0 4-5 4-5 0z") + line("M16 8l5-2M17 13h5M16 18l5 2", 1.2),
  last_word: line("M12 2a11 11 0 100 .1", 1.6) + fill("M6 10h12v4h-6l-1 5H7l1-5H6z"),
  tinkerer: line("M5 23l9-10", 3.2) + line("M13 6a5 5 0 006 6l3-3a6 6 0 01-9-7z", 2),
};
for (const [name, body] of Object.entries(icons))
  fs.writeFileSync(path.join(out, name + ".svg"), `<svg xmlns="http://www.w3.org/2000/svg" width="24" height="26" viewBox="0 0 24 26">${body}</svg>\n`);
console.log(Object.keys(icons).length, "icons");
