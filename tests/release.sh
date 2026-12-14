set -eo pipefail
templates="$HOME/.local/share/godot/export_templates/4.7.2.stable"
mkdir -p "$templates"
for template in linux_release.x86_64 windows_release_x86_64.exe macos.zip; do
	curl -fsSL --retry 2 -H "JOB-TOKEN: $CI_JOB_TOKEN" "$CI_API_V4_URL/projects/$CI_PROJECT_ID/packages/generic/godot/4.7.2/$template" -o "$templates/$template"
done
chmod +x "$templates/linux_release.x86_64"
godot --headless --export-release Linux > export.log 2>&1 || { tail -40 export.log; exit 1; }
godot --headless --export-release "Windows Desktop" > export-windows.log 2>&1 || { tail -40 export-windows.log; exit 1; }
godot --headless --export-release macOS > export-macos.log 2>&1 || { tail -40 export-macos.log; exit 1; }
timeout 45 xvfb-run -a -s '-screen 0 1280x720x24 -screen 1 1280x720x24' bash tests/play.sh 2>&1 | tee release.log
grep -q '^3D physics: Jolt Physics' release.log
awk '/^Gameplay frames=/ {
    split($2, frames, "=")
    split($3, elapsed, "=")
    expected = frames[2] * 1000000 / elapsed[2]
    if ($4 != "cap=120" || elapsed[2] < 1000000 || $6 < expected-0.051 || $6 > expected+0.051 || $8 != "P95" || $9 <= 0) exit 1
    samples++
} END { if (samples < 2) exit 1 }' release.log
! grep -E 'ERROR:|SCRIPT ERROR' export.log export-windows.log export-macos.log release.log || exit 1
# The Windows build is a PE executable with the game pack embedded.
test "$(head -c 2 build/DeadLetter.exe)" = MZ
grep -q GDPC build/DeadLetter.exe
# The macOS build is an ad-hoc signed universal app bundle with its pack and microphone notice.
unzip -l build/DeadLetter-macOS.zip | tee macos.list
grep -qE '\.app/Contents/Resources/.+\.pck$' macos.list
grep -q '\.app/Contents/_CodeSignature/CodeResources$' macos.list
test "$(unzip -p build/DeadLetter-macOS.zip '*.app/Contents/MacOS/*' | head -c 4 | od -An -tx1 | tr -d ' ')" = cafebabe
unzip -p build/DeadLetter-macOS.zip '*.app/Contents/Info.plist' > macos.plist
grep -q com.cartridgecode.deadletter macos.plist
grep -q NSMicrophoneUsageDescription macos.plist
du -h build/DeadLetter.x86_64 build/DeadLetter.exe build/DeadLetter-macOS.zip
