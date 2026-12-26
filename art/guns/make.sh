#!/bin/sh
# Makes one gun from its script and puts it in the game.
#   sh art/guns/make.sh ak47 shape          quick grey pictures of the shape only (seconds)
#   sh art/guns/make.sh ak47 512            textures at 512 px, for checking (under a minute)
#   sh art/guns/make.sh ak47 2048           the real thing
# Set GAME to work on a copy of the game folder. Pictures of the shape land in $OUT or downloads/previews.
set -e
ID=$1; SIZE=${2:-512}
HERE=$(cd "$(dirname "$0")/../.." && pwd)
export GAME=${GAME:-$HERE/game}
BLENDER=$HERE/tools/blender/blender-5.3.1-windows-x64/blender.exe
GODOT=$HERE/tools/godot/Godot_v4.8-stable_win64_console.exe
WIN() { cygpath -m "$1" 2>/dev/null || echo "$1"; }
if [ "$SIZE" = shape ]; then
	GAME=$(WIN "$GAME") "$BLENDER" -b --factory-startup -t 3 -P "$HERE/art/guns/$ID.py" -- --preview shape ${OUT:+--out "$(WIN "$OUT")"} 2>&1 | grep -E "triangles|picture|Error|Traceback|line " | grep -v vulkan
	exit 0
fi
GAME=$(WIN "$GAME") "$BLENDER" -b --factory-startup -t 4 -P "$HERE/art/guns/$ID.py" -- --size "$SIZE" --view none 2>&1 | grep -E "triangles|baked|written|Error|Traceback|line " | grep -v vulkan
"$GODOT" --headless --path "$(WIN "$GAME")" --import 2>&1 | grep -E "ERROR|SCRIPT" | head -5 || true
"$GODOT" --headless --path "$(WIN "$GAME")" --script res://weapons/models/import_gun.gd -- "$ID" 2>&1 | grep -E "triangles|ERROR|WARNING"
