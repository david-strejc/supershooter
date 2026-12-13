set -eo pipefail
# Reuse the master in the recorder job or fetch a previously recorded run.
if [ ! -f Dead-Letter.mp4 ]; then
    base="$CI_API_V4_URL/projects/$CI_PROJECT_ID/jobs/${1:?capture job}/artifacts"
    code=$(curl -sSL -w '%{http_code}' -H "JOB-TOKEN: $CI_JOB_TOKEN" "$base/Red-Mesa.mp4" -o /tmp/source.mp4)
    if [ "$code" = 200 ]; then
        ffmpeg -v error -i /tmp/source.mp4 -vf scale=854:480 -threads 3 -c:v libx264 -preset fast -crf 26 -maxrate 1500k -bufsize 3000k -pix_fmt yuv420p -c:a aac -b:a 112k -movflags faststart Red-Mesa-mobile.mp4
        ffmpeg -v error -i Red-Mesa-mobile.mp4 -vf "fps=1/5,scale=360:-2,tile=2x4" -frames:v 1 preview.jpg
        exit 0
    fi
    test "$code" = 404
    curl -fsSL -H "JOB-TOKEN: $CI_JOB_TOKEN" "$base/Dead-Letter.mp4" -o Dead-Letter.mp4
fi

common=(-v error -i Dead-Letter.mp4 -vf fps=24,scale=640:360,setsar=1 -threads 3 -pix_fmt yuv420p -g 48 -ac 2 -ar 48000 -b:a 80k)
ffmpeg "${common[@]}" -c:v libx264 -profile:v baseline -level:v 3.0 -b:v 490k -maxrate 640k -bufsize 1000k -c:a aac -profile:a aac_low -movflags +faststart Dead-Letter-mobile.mp4
ffmpeg "${common[@]}" -c:v libvpx-vp9 -row-mt 1 -cpu-used 5 -b:v 470k -c:a libopus Dead-Letter-browser.webm
for video in Dead-Letter-mobile.mp4 Dead-Letter-browser.webm; do
    ffmpeg -v error -xerror -i "$video" -map 0:v -map 0:a -f null -
    ffprobe -v error -show_entries stream=codec_name,profile,width,height,level,pix_fmt:format=duration,size -of compact "$video"
    ffprobe -v error -show_entries format=duration,size -of csv=p=0 "$video" | awk -F, '{exit !($1 >= 119.95 && $1 <= 120.05 && $2 < 10000000)}'
done
