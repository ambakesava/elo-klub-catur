#!/bin/bash
OUT=.builder/artifacts/live
mkdir -p "$OUT"
while true; do
  adb exec-out screencap -p > "$OUT/android.tmp.png" 2>/dev/null \
    && [[ -s "$OUT/android.tmp.png" ]] && mv "$OUT/android.tmp.png" "$OUT/android.png"
  sleep 3
done
