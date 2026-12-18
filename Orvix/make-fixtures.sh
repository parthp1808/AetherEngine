#!/usr/bin/env bash
# Writes the synthetic fixtures Orvix/cases.tsv plays into $AETHER_FIXTURES/synthetic (20 s each).
set -eu
OUT=${AETHER_FIXTURES:-$HOME/dev/local/aether-fixtures}/synthetic
mkdir -p "$OUT"; cd "$OUT"
V="-f lavfi -i testsrc2=size=1920x1080:rate=24 -t 20"
A6="-f lavfi -i sine=frequency=440:sample_rate=48000 -t 20"
LAYOUT="-af aformat=channel_layouts=5.1"
ff() { ffmpeg -v error -y "$@"; }
ff $V $A6 -c:v libx264 -g 48 -pix_fmt yuv420p -c:a aac -b:a 128k h264-aac.mp4
ff $V $A6 -c:v libx265 -x265-params log-level=error:keyint=48 -pix_fmt yuv420p10le \
   -color_primaries bt2020 -color_trc smpte2084 -colorspace bt2020nc $LAYOUT -c:a eac3 -b:a 640k hevc10-pq-eac3-51.mkv
ff $V $A6 -c:v libx265 -x265-params log-level=error:keyint=48 -pix_fmt yuv420p $LAYOUT -c:a ac3 -b:a 448k hevc-ac3-51.mkv
ff $V $A6 -c:v libx264 -g 48 -pix_fmt yuv420p $LAYOUT -c:a flac flac-51.mkv
ff $V $A6 -c:v libx264 -g 48 -pix_fmt yuv420p $LAYOUT -c:a truehd -strict -2 truehd-51.mkv
ff $V $A6 -c:v libx264 -g 48 -pix_fmt yuv420p -c:a mp2 -b:a 192k h264-mp2.ts
ff $V $A6 -c:v libx264 -g 48 -pix_fmt yuv420p -c:a libopus -b:a 128k opus.mkv
ls -la
