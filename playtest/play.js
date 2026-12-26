#!/usr/bin/env node
// Play Battlegrounds from the command line, one move at a time. The game stands still between moves.
//
//   node playtest/play.js start [folder] [range|menu|match]   open the game off screen; answers with the first picture
//   node playtest/play.js do "hold w 2" "look 30 0" "press r" ...
//   node playtest/play.js log                   errors and warnings the game has printed so far
//   node playtest/play.js stop
//
// Commands for "do" (each its own argument, played in order; afterwards one picture and the state come back):
//   hold w,shift 2        hold keys for so many seconds. Keys: w a s d shift space c z r f v g q x 1 to 6 b t esc f1 f3 enter tab,
//                         arrows up down left right, mouse lmb rmb wheelup wheeldown
//   press r               tap keys            down rmb / up rmb     press and keep, release later
//   look 30 -5 0.4        turn 30 degrees right and 5 down over 0.4 s
//   wait 1.5
//   move 640 360          put the pointer there (menus)    click 640 360    drag 600 300 800 300
//   shot name             an extra picture right now
//   film 2 8 hold lmb 1   a sheet of small pictures, 8 a second for 2 s, while the rest runs (several: "film 2 8 down rmb; hold lmb 1")
//   warp x y z heading    jump to a place (for checking, not for playing)
const fs = require("fs"), path = require("path"), cp = require("child_process"), os = require("os");
const root = path.resolve(__dirname, "..");
const note = path.join(os.tmpdir(), "battlegrounds_play.json");
const [what, ...rest] = process.argv.slice(2);
const wait = (ms) => new Promise((r) => setTimeout(r, ms));
const read = () => JSON.parse(fs.readFileSync(process.env.PLAY || note, "utf8"));

async function answer(info, number, seconds) {
  const file = path.join(info.folder, String(number).padStart(4, "0") + ".json");
  for (let i = 0; i < seconds * 10; i++) {
    if (fs.existsSync(file)) { console.log(fs.readFileSync(file, "utf8")); return true; }
    await wait(100);
  }
  console.log("no answer yet: is the game still running? try: log");
  return false;
}

(async () => {
  if (what === "start") {
    const folder = path.resolve(rest[0] || path.join(os.tmpdir(), "battlegrounds_play"));
    fs.rmSync(folder, { recursive: true, force: true });
    fs.mkdirSync(folder, { recursive: true });
    const log = fs.openSync(path.join(folder, "game.log"), "w");
    const godot = path.join(root, "tools", "godot", "Godot_v4.8-stable_win64.exe");
    const game = process.env.GAME ? path.resolve(process.env.GAME) : path.join(root, "game");
    const child = cp.spawn(godot, ["--fixed-fps", "60", "--resolution", "1280x720", "--position", "4000,4000", "--path", game, "--", "--test=play", "--open=" + (rest[1] || "range"), "--out=" + folder.replace(/\\/g, "/")],
      { detached: true, stdio: ["ignore", log, log] });
    child.unref();
    const info = { folder, pid: child.pid, number: 0 };
    fs.writeFileSync(process.env.PLAY || note, JSON.stringify(info));
    await answer(info, 0, 55);
  } else if (what === "do") {
    const info = read();
    info.number++;
    fs.writeFileSync(process.env.PLAY || note, JSON.stringify(info));
    const at = path.join(info.folder, String(info.number).padStart(4, "0"));
    fs.writeFileSync(at + ".part", rest.join("\n"));
    fs.renameSync(at + ".part", at + ".do");
    await answer(info, info.number, 55);
  } else if (what === "log") {
    const lines = fs.readFileSync(path.join(read().folder, "game.log"), "utf8").split(/\r?\n/).filter((l) => /error|warning|at:/i.test(l));
    const counted = new Map();
    for (const l of lines) counted.set(l, (counted.get(l) || 0) + 1);
    console.log(counted.size ? [...counted].map(([l, n]) => n + " x " + l).join("\n") : "no errors or warnings");
  } else if (what === "stop") {
    const info = read();
    try { process.kill(info.pid); } catch (e) { /* already gone */ }
    console.log("stopped");
  } else console.log(fs.readFileSync(__filename, "utf8").split("\n").slice(1, 24).join("\n"));
})();
