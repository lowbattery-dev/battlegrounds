#!/bin/sh
# Bakes every gun at its full texture size, fits both hands to it and puts it in the game, one after another.
# Guns whose script has not changed since their last full bake are skipped, so it can be stopped and started again.
#   sh art/guns/bake_all.sh            all of them (minutes each)
#   sh art/guns/bake_all.sh ak47 m16   only these
HERE=$(cd "$(dirname "$0")/../.." && pwd)
cd "$HERE" || exit 1
BLENDER=tools/blender/blender-5.3.1-windows-x64/blender.exe
GODOT=tools/godot/Godot_v4.8-stable_win64_console.exe
# Every gun the game lists, and the knife and grenade. Scripts of guns that come later are left alone.
[ $# -gt 0 ] || set -- $(grep -oE '&"[a-z0-9_]+"' game/weapons/arsenal.gd | tr -d '&"' | while read -r I; do [ -f "art/guns/$I.py" ] && echo "$I"; done) knife m67
for ID in "$@"; do
	DONE=build/guns/$ID/full
	if [ -f "$DONE" ] && [ "$DONE" -nt "art/guns/$ID.py" ] && [ "$DONE" -nt art/guns/kit.py ]; then continue; fi
	echo "== $ID $(date +%H:%M:%S)"
	"$BLENDER" -b --factory-startup -t 4 -P "art/guns/$ID.py" -- --view none --calm 2>&1 | grep -E "triangles|Error|Traceback|line " | grep -v vulkan
	"$BLENDER" -b --factory-startup -t 2 -P art/hands/fit.py -- "$(cygpath -m "$HERE/build/guns")" "$ID" 2>&1 | grep -E "sinks|Error|line "
	"$GODOT" --headless --path game --import 2>&1 | grep -E "ERROR|SCRIPT" | head -3
	"$GODOT" --headless --path game --script res://weapons/models/import_gun.gd -- "$ID" 2>&1 | grep -E "ERROR|WARNING"
	[ -f "build/guns/$ID/gun.json" ] && touch "$DONE"
done
echo "all done $(date +%H:%M:%S)"
