set -eo pipefail
timeout 110 xvfb-run -a -s '-screen 0 1280x720x24 -screen 1 1280x720x24' godot --screen 1 --audio-driver Dummy --fixed-fps 60 --disable-vsync -s res://tests/run.gd 2>&1 | tee test.log
! grep -E 'ERROR:|SCRIPT ERROR' test.log || exit 1
test -s build/combat.png
