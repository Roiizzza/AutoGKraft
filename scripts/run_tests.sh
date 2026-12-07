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
	"$GODOT" --headless --path "$game" --script res://tests/run_tests.gd >"$log" 2>&1 || fail=1
	"$GODOT" --headless --path "$game" --quit-after 180 >>"$log" 2>&1 || fail=1
	# Gleiche Fehlermeldungen nur einmal zeigen, sonst gehen sie in Tausenden Wiederholungen unter.
	short="$(mktemp)"
	awk '/^(SCRIPT ERROR|ERROR|WARNING)/ { head = $0; if ((getline place) <= 0) place = ""
		skip = seen[head place]++; if (!skip) { print head; print place }; next }
		/^[[:space:]]/ { if (!skip) print; next }
		{ skip = 0; print }' "$log" | grep -v "resources still in use at exit" >"$short"
	cat "$short"

	# Godot meldet Skriptfehler nicht ueber den Exit-Code.
	if grep -qE "SCRIPT ERROR|Parse Error|^ERROR:" "$short"; then
		echo "FAIL: Godot hat Fehler gemeldet"
		echo "=== ZUERST BEHEBEN (Fehler und Datei:Zeile in deinem Code) ==="
		grep -A1 -E "SCRIPT ERROR|^ERROR:" "$short" | grep -B1 "res://scripts/" | grep -v '^--'
		fail=1
	fi
	grep -q "RESULT: OK" "$short" || fail=1
	rm -f "$log" "$short"
done
exit $fail
