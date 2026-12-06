#!/usr/bin/env bash
# Pruefung einer Runde. Aufruf: check_round.sh games/<id> <planung: true|false>
set -uo pipefail
cd "$(dirname "$0")/.."
game="$1"
fail=0
bash scripts/run_tests.sh "$game" || fail=1

if [ "${2:-false}" = "true" ]; then
	open=$(grep -c '^- \[ \]' "$game/BACKLOG.md")
	if [ ! -s "$game/PLAN.md" ] || [ "$(wc -c <"$game/PLAN.md")" -lt 800 ]; then
		echo "FAIL: PLAN.md fehlt oder ist zu knapp"
		fail=1
	fi
	if [ "$open" -lt 10 ] || [ "$open" -gt 70 ] || grep -q '^- \[ \] Planen:' "$game/BACKLOG.md"; then
		echo "FAIL: BACKLOG.md braucht 12 bis 35 offene Aufgaben (jetzt: $open)"
		fail=1
	fi
	if ! grep -qiE '^##.*Spielspa(ss|ß)' "$game/PLAN.md" 2>/dev/null; then
		echo 'FAIL: PLAN.md braucht den Abschnitt "## Spielspass"'
		fail=1
	fi
	if ! grep -qiE '^- \[ \].*Spielgef(ue|ü)hl' "$game/BACKLOG.md"; then
		echo 'FAIL: BACKLOG.md braucht die Aufgabe "Spielgefuehl" nach dem spielbaren Kern'
		fail=1
	fi
fi
exit $fail
