# Makes the Windows program: build/exe/Battlegrounds.exe with Battlegrounds.pck beside it. Run from the project folder: sh art/exe/make.sh
# Needs the official file for finished games once: node art/exe/fetch_template.js windows_release_x86_64.exe
cd "$(dirname "$0")/../.." || exit 1
[ -f tools/export/windows_release_x86_64.exe ] || { echo "first: node art/exe/fetch_template.js windows_release_x86_64.exe"; exit 1; }
mkdir -p build/exe build/checks
run="tools/godot/Godot_v4.8-stable_win64_console.exe --headless --path game"
[ -f build/heavy.js ] && run="node build/heavy.js --mine --max 400 -- $run"
$run --export-release "Windows Desktop" ../build/exe/Battlegrounds.exe > build/checks/export.log 2>&1
grep -aE "ERROR|DONE" build/checks/export.log | sort | uniq -c | tail -4 | cut -c1-160
cp CREDITS.md build/exe/ && mkdir -p build/exe/licences && cp licences/* build/exe/licences/  # the free parts ask that their notices go with the game
ls -la build/exe | awk '/Battlegrounds/ {printf "%s %.0f MB\n", $9, $5/1048576}'
