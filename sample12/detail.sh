set -eo pipefail
node build.cjs detail | ffmpeg -loglevel error -y -f rawvideo -pix_fmt rgba -s 1280x720 -r 30 -i - -c:v libx264 -threads 4 -preset veryfast -crf 16 -pix_fmt yuv420p -movflags +faststart ../../Spirit-V12-Melee.mp4
