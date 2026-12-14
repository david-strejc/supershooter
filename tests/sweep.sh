set -eu
# Render the high-line lift at the frame rate used by the movie writer.
timeout 70 xvfb-run -a -s '-screen 0 1280x720x24 -screen 1 1280x720x24' godot --verbose --screen 1 --audio-driver Dummy --fixed-fps 30 -s res://tests/red_mesa_run.gd -- --sweep
