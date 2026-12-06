#!/usr/bin/env bash
# Qualitaetstore: Import, Bot-Tests, Start der Hauptszene.
# Aufruf: run_tests.sh [games/<id> ...]; ohne Angabe alle Spiele. GODOT=<pfad> ueberschreibt die Binary.
set -uo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
[ $# -gt 0 ] || set -- games/*/
fail=0

for game in "$@"; do
	game="${game%/}"
	echo "== $game"
	log="$(mktemp)"
	"$GODOT" --headless --path "$game" --import >/dev/null 2>&1
	"$GODOT" --headless --path "$game" --script res://tests/run_tests.gd 2>&1 | tee "$log" || fail=1
	"$GODOT" --headless --path "$game" --quit-after 180 2>&1 | tee -a "$log" || fail=1

	# Godot meldet Skriptfehler nicht ueber den Exit-Code.
	if grep -qE "SCRIPT ERROR|Parse Error|^ERROR:" "$log"; then
		echo "FAIL: Godot hat Fehler gemeldet"
		echo "=== ZUERST BEHEBEN (Fehler und Datei:Zeile in deinem Code) ==="
		grep -A1 -E "SCRIPT ERROR|^ERROR:" "$log" | grep -B1 "res://scripts/" | grep -v '^--'
		fail=1
	fi
	grep -q "RESULT: OK" "$log" || fail=1
	rm -f "$log"
done
exit $fail
