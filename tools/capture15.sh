#!/usr/bin/env bash
set -eo pipefail
export SPIRIT_CAPTURE=$(mktemp -d)
trap 'rm -rf "$SPIRIT_CAPTURE"' EXIT
mkdir -p docs/evidence/v15
godot --headless --path expedition -s tests/capture15.gd
node tools/replay15.cjs | ffmpeg -loglevel error -y -f rawvideo -pix_fmt rgba -s 1280x720 -r 30 -i - -c:v libx264 -threads 4 -preset veryfast -crf 17 -pix_fmt yuv420p -movflags +faststart ../Spirit-V15.mp4
