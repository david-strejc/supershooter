set -eo pipefail
timeout 300 xvfb-run -a -s '-screen 0 1280x720x24 -screen 1 1280x720x24' godot --verbose --screen 1 --audio-driver Dummy --fixed-fps 60 --disable-vsync -s res://tests/run.gd 2>&1 | tee test.log
! grep -E 'ERROR:|SCRIPT ERROR' test.log || exit 1
test -s build/combat.jpg
timeout 125 xvfb-run -a -s '-screen 0 1280x720x24 -screen 1 1280x720x24' godot --verbose --screen 1 --write-movie /tmp/run.avi --fixed-fps 30 --resolution 960x540 -s res://tests/footage.gd 2>&1 | tee footage.log
! grep -E 'ERROR:|SCRIPT ERROR' footage.log || exit 1
ffmpeg -v error -i /tmp/run.avi -threads 3 -c:v libx264 -preset veryfast -crf 18 -pix_fmt yuv420p -c:a aac -movflags faststart build/run.mp4
ffmpeg -hide_banner -i build/run.mp4 -af volumedetect -vn -f null - 2>&1 | tee audio.log
grep -E 'mean_volume: -[0-4]?[0-9]\.' audio.log
# Retain headroom after AAC encoding even when several sounds coincide.
awk '/max_volume:/ {ok = ($(NF-1)+0 < -0.5)} END {exit !ok}' audio.log
