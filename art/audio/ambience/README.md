# The maps' ambient sounds

All synthesised from noise and sine waves; no recordings.

- `node make.js [name ...]` writes `game/audio/ambience/sounds/*.ogg` and `levels.gd` (needs ffmpeg).
- `node check.js [picture folder]` measures the loops' seams and repeats and draws spectrograms.

What is heard where is in `game/audio/ambience/places.gd`; `--test=ambience` checks it.
