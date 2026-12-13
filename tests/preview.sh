set -eo pipefail
# Make a phone-friendly copy of an existing capture without re-recording the run.
curl --fail --silent --show-error --location -H "JOB-TOKEN: $CI_JOB_TOKEN" "$CI_API_V4_URL/projects/$CI_PROJECT_ID/jobs/${1:?capture job}/artifacts/Red-Mesa.mp4" -o /tmp/source.mp4
ffmpeg -v error -i /tmp/source.mp4 -vf scale=854:480 -threads 3 -c:v libx264 -preset fast -crf 26 -maxrate 1500k -bufsize 3000k -pix_fmt yuv420p -c:a aac -b:a 112k -movflags faststart Red-Mesa-mobile.mp4
ffmpeg -v error -i Red-Mesa-mobile.mp4 -vf "fps=1/5,scale=360:-2,tile=2x4" -frames:v 1 preview.jpg
