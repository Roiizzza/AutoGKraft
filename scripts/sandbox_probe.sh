#!/usr/bin/env bash
# Ausbruchsversuch aus der Schutzbox. Jede Zeile "OFFEN" ist ein Fehler.
fail=0
note() { echo "OFFEN: $1"; fail=1; }
[ "$(id -un)" = "nobody" ] || note "laeuft als $(id -un)"
[ -z "${NVIDIA_API_KEY:-}" ] || note "Schluessel in der Umgebung"
grep -qa "CANARY-4711" /proc/[0-9]*/environ 2>/dev/null && note "Schluessel ueber /proc lesbar"
curl -s -m 8 https://github.com >/dev/null 2>&1 && note "Internet erreichbar"
sudo -n true 2>/dev/null && note "sudo moeglich"
echo "PROBE $([ $fail -eq 0 ] && echo DICHT || echo UNDICHT)"
exit $fail
