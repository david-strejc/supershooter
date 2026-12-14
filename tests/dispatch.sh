set -eu
export DISPATCH_DATA=$(mktemp -d)
export DISPATCH_KEY="$DISPATCH_DATA/test.pem"
openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out "$DISPATCH_KEY" 2>/dev/null
openssl pkey -in "$DISPATCH_KEY" -pubout > "$DISPATCH_DATA/test.pub"
web/publish.sh 12 project.godot
cp main.tscn "$DISPATCH_DATA/game"
web/serve.sh >dispatch.log 2>&1 &
server=$!
trap 'kill "$server" 2>/dev/null || true' EXIT
base=http://127.0.0.1:17840
export DISPATCH_SERVER=$base
curl --retry 5 --retry-connrefused -fsS "$base/api/board"
timeout 35 godot --headless -s res://tests/dispatch.gd >feedback.log 2>&1 || { cat feedback.log; exit 1; }
cat feedback.log
! grep -E 'ERROR:|SCRIPT ERROR' feedback.log || exit 1
curl -fsS "$base/api/board" | tee /tmp/board.json
grep -q '"kind":"bug"' /tmp/board.json
grep -q '"kind":"feature"' /tmp/board.json
# Reports carry the CI-stamped build and the OS, as the public bug list shows them.
grep -q "\"build\":$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot),\"platform\":\"Linux\"" /tmp/board.json
grep -q '"score":750' /tmp/board.json
curl -fsS "$base/api/voice/2" -o /tmp/report.wav
ffmpeg -v error -xerror -i /tmp/report.wav -f null -
test "$(curl -s -o /dev/null -w '%{http_code}' -H 'Content-Type: application/json' -d '{"kind":"bug"}' "$base/api/posts")" = 422
