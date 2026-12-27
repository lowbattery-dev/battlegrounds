# How the sounds were made

Node.js scripts that cut the CC0 recordings of the Free Firearm Sound Library, layer them, shape them and add synthesised blast,
clicks, tails, steps and explosions. They need ffmpeg, and the library unpacked in `downloads/firearm-sounds`.

| File | Makes |
|---|---|
| `shots.js`, `table.js` | the shots of the first 43 guns: which recording, which layers |
| `shots2.js`, `rows.json` | the guns that came later |
| `quiet.js` | shots through a silencer |
| `dist.js` | echoes outdoors and indoors, and shots heard from far away |
| `other.js` | reloading, steps, impacts, explosions, tones |
| `feel.js` | hits, kills, a body and a gun coming down, and the grunts and death cries (spoken by the voice model, then shaped) |
| `dsp.js`, `kit.js`, `lib.js` | filters, envelopes, noise and file reading shared by the rest |
| `meas.js`, `gains.js` | loudness measurements that set the levels in `game/audio/sfx.gd` |
