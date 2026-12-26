set -eu
# A Czech system must start the packed game in Czech.
LANG=cs_CZ.UTF-8 build/DeadLetter.x86_64 --screen 1 --audio-driver Dummy &
pid=$!
trap 'kill "$pid" 2>/dev/null || true' EXIT
window=$(timeout 20 xdotool search --sync --onlyvisible --all --pid "$pid" --name "Dead Letter - Dispe" | head -1)
xdotool windowfocus "$window"
# Capture the embedded export, including the first load from the packed assets.
ffmpeg -v error -f x11grab -framerate 10 -i "$DISPLAY" -frames:v 1 /tmp/window.jpg
xdotool key Return
timeout 16 xdotool search --sync --onlyvisible --all --pid "$pid" --name "Dead Letter - RED MESA" >/dev/null
xdotool key F3 keydown d keydown j
# Allow the first scene to load and two complete timing windows to reach the HUD.
ffmpeg -v error -f x11grab -framerate 10 -i "$DISPLAY" -vf "select=eq(n\,50)" -frames:v 1 build/linux.jpg
xdotool keyup j keyup d
xdotool key Escape
timeout 10 xdotool search --sync --onlyvisible --all --pid "$pid" --name "Dead Letter - Pauza" >/dev/null
xdotool key q
timeout 10 xdotool search --sync --onlyvisible --all --pid "$pid" --name "Dead Letter - Dispe" >/dev/null
xdotool key --delay 160 Escape || true
wait "$pid"
trap - EXIT
