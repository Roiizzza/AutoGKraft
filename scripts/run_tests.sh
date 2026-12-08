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
	timeout 180 "$GODOT" --headless --path "$game" --import >/dev/null 2>&1
	# Jeder Schritt hat ein eigenes Zeitlimit; ein Endlosschleifen-Fehler soll in 4 Minuten gemeldet werden, nicht erst nach 15.
	timeout -k 5 240 "$GODOT" --headless --path "$game" --script res://tests/run_tests.gd >"$log" 2>&1
	rc=$?; [ $rc -eq 0 ] || fail=1
	if [ $rc -eq 124 ] || [ $rc -eq 137 ]; then
		echo "FAIL: TEST-HAENGT: der Bot-Test lief 4 Minuten ohne Ende. Meist eine Endlosschleife (while ohne Abbruch, z.B. Spawn-Position suchen, Wegsuche, Wellen-Schleife) in scripts/sim.gd oder bot.gd, oder das Spiel endet nie."
		echo "Tipp: jede while-Schleife braucht einen Zaehler als Notausgang; pro step() nur begrenzte Arbeit."
	fi
	timeout -k 5 90 "$GODOT" --headless --path "$game" --quit-after 180 >>"$log" 2>&1 || fail=1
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

	# Bedien-Test. Mit UI_BASELINE zaehlen nur Fehler, die vorher noch nicht da waren.
	ui="$(mktemp)"
	timeout 180 "$GODOT" --headless --fixed-fps 60 --path "$game" --script "$PWD/scripts/ui_test.gd" >"$ui" 2>&1
	problems="$({
		grep '^UI-FEHLER' "$ui"
		grep -q '^SCRIPT ERROR' "$ui" && echo "UI-FEHLER: Skriptfehler beim Bedienen"
		grep -q '^UI-TEST FERTIG' "$ui" || echo "UI-FEHLER: der Bedien-Test bricht ab"
	} | sort -u)"
	if [ -n "$problems" ]; then
		echo "$problems"
		grep -A1 '^SCRIPT ERROR' "$ui" | head -6
		if [ -n "${UI_BASELINE:-}" ] && echo "$problems" | grep -qvxF -f "$UI_BASELINE"; then
			echo "FAIL: neue Bedienfehler (siehe UI-FEHLER)"
			fail=1
		fi
	fi
	rm -f "$ui"
done
exit $fail
