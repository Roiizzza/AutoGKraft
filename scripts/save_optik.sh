#!/usr/bin/env bash
# Legt Fotos und Bericht der Bild-KI unter optik/<spiel>/ ab (die Spieleseite zeigt sie an).
# Aufruf: save_optik.sh <artefakt-ordner> <spiel-id>
set -euo pipefail
cd "$(dirname "$0")/.."
from="$1"
game="$2"
[[ "$game" =~ ^[a-z0-9-]+$ ]] && [ -d "games/$game" ] || exit 0
[ -f "$from/optik.md" ] && [ ! -L "$from/optik.md" ] || exit 0

rm -rf "optik/$game"
mkdir -p "optik/$game"
head -c 8000 "$from/optik.md" >"optik/$game/report.md"
for name in 1-start 2-spiel 2b-kamera2 3-pause 4-ende; do
	picture="$from/shots/$name.jpg"
	if [ -f "$picture" ] && [ ! -L "$picture" ] && [ "$(stat -c %s "$picture")" -lt 200000 ]; then
		cp "$picture" "optik/$game/$name.jpg"
	fi
done
