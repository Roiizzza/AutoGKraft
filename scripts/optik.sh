#!/usr/bin/env bash
# Fotografiert ein Spiel (Start, Spiel, Pause, Ende) und laesst die Bild-KI urteilen.
# Aufruf: optik.sh games/<id>   -> .loop/shots/*.jpg und .loop/optik.md
set -uo pipefail
cd "$(dirname "$0")/.."
game="${1%/}"
rm -rf .loop/shots .loop/optik.md
mkdir -p .loop/shots

SHOTS_DIR="$PWD/.loop/shots" bash scripts/sandbox.sh bash -c '
	godot="${GODOT:-godot}"
	"$godot" --headless --path "$1" --import >/dev/null 2>&1
	timeout 300 xvfb-run -a -s "-screen 0 720x1280x24" "$godot" --path "$1" --rendering-driver opengl3 \
		--audio-driver Dummy --fixed-fps 60 --script "$PWD/scripts/ui_test.gd" >/dev/null 2>&1
' fotos "$game"
ls .loop/shots
python3 scripts/vision.py "$game" .loop/shots .loop/optik.md
