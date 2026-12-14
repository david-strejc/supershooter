set -eo pipefail
templates="$HOME/.local/share/godot/export_templates/4.7.2.stable"
mkdir -p "$templates"
for template in linux_release.x86_64 windows_release_x86_64.exe; do
	curl -fsSL --retry 2 -H "JOB-TOKEN: $CI_JOB_TOKEN" "$CI_API_V4_URL/projects/$CI_PROJECT_ID/packages/generic/godot/4.7.2/$template" -o "$templates/$template"
done
chmod +x "$templates/linux_release.x86_64"
godot --headless --export-release Linux > export.log 2>&1 || { tail -40 export.log; exit 1; }
godot --headless --export-release "Windows Desktop" > export-windows.log 2>&1 || { tail -40 export-windows.log; exit 1; }
timeout 45 xvfb-run -a -s '-screen 0 1280x720x24 -screen 1 1280x720x24' bash tests/play.sh 2>&1 | tee release.log
! grep -E 'ERROR:|SCRIPT ERROR' export.log export-windows.log release.log || exit 1
# The Windows build is a PE executable with the game pack embedded.
test "$(head -c 2 build/DeadLetter.exe)" = MZ
grep -q GDPC build/DeadLetter.exe
du -h build/DeadLetter.x86_64 build/DeadLetter.exe
