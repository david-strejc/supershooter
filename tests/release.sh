set -eo pipefail
templates="$HOME/.local/share/godot/export_templates/4.7.2.stable"
mkdir -p "$templates"
curl -fsSL --retry 2 -H "JOB-TOKEN: $CI_JOB_TOKEN" "$CI_API_V4_URL/projects/$CI_PROJECT_ID/packages/generic/godot/4.7.2/linux_release.x86_64" -o "$templates/linux_release.x86_64"
chmod +x "$templates/linux_release.x86_64"
godot --headless --export-release Linux > export.log 2>&1 || { tail -40 export.log; exit 1; }
xvfb-run -a -s '-screen 0 1280x720x24 -screen 1 1280x720x24' build/DeadLetter.x86_64 --screen 1 --audio-driver Dummy --quit-after 6 2>&1 | tee release.log
! grep -E 'ERROR:|SCRIPT ERROR' export.log release.log || exit 1
du -h build/DeadLetter.x86_64
