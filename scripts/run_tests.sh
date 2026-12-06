#!/usr/bin/env bash
# Alle Qualitaetstore: Import, Bot-Tests, Start der Hauptszene. GODOT=<pfad> ueberschreibt die Binary.
set -uo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
log="$(mktemp)"
fail=0

"$GODOT" --headless --path src --import >/dev/null 2>&1
"$GODOT" --headless --path src --script res://tests/run_tests.gd 2>&1 | tee "$log" || fail=1
"$GODOT" --headless --path src --quit-after 180 2>&1 | tee -a "$log" || fail=1

# Godot meldet Skriptfehler nicht ueber den Exit-Code.
if grep -qE "SCRIPT ERROR|Parse Error|^ERROR:" "$log"; then
	echo "FAIL: Godot hat Fehler gemeldet"
	fail=1
fi
grep -q "RESULT: OK" "$log" || fail=1
rm -f "$log"
exit $fail
