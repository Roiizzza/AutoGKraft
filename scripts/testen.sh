#!/usr/bin/env bash
# Der Testknopf fuer Nemotron: prueft den aktuellen Stand in der Schutzbox und zeigt das Wichtigste.
# Umgebung: AUTOGK_GAME=games/<id>, AUTOGK_PLANNING=true|false
set -uo pipefail
cd "$(dirname "$0")/.."
[[ "${AUTOGK_GAME:-}" =~ ^games/[a-z0-9-]+$ ]] || { echo "Kein Spiel gewaehlt."; exit 0; }
log="$(mktemp)"
if bash scripts/sandbox.sh bash scripts/check_round.sh "$AUTOGK_GAME" "${AUTOGK_PLANNING:-false}" >"$log" 2>&1; then
	result="BESTANDEN"
else
	result="NICHT BESTANDEN"
fi
tail -n 90 "$log" | cut -c1-300
rm -f "$log"
echo "ERGEBNIS: $result"
