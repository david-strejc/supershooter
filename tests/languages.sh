set -eo pipefail
timeout 240 xvfb-run -a -s '-screen 0 1280x720x24 -screen 1 1280x720x24' godot --screen 1 --audio-driver Dummy -s res://tests/languages.gd 2>&1 | tee languages.log
! grep -E 'ERROR:|SCRIPT ERROR' languages.log || exit 1
