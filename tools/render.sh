#!/bin/bash
CHROME="${CHROME:-/c/Program Files/Google/Chrome/Application/chrome.exe}"
if [[ ! -x "$CHROME" && -x /usr/bin/google-chrome ]]; then
  CHROME=/usr/bin/google-chrome
fi
IN="file://$(cd "$(dirname "$SRC")" && (pwd -W 2>/dev/null || pwd))/$(basename "$SRC")"
mkdir -p "$(dirname "$OUT")"
"$CHROME" --headless=new --disable-gpu --hide-scrollbars --force-device-scale-factor=2 \
  --window-size="${W:-390},${H:-844}" --screenshot="$OUT" "$IN"
