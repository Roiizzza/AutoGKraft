#!/usr/bin/env bash
# Fuehrt Spielcode abgeschottet aus: anderer Benutzer, kein Netz, eigene Prozesswelt, leere Umgebung,
# Kopie des Repos. So kommt von der KI geschriebener Code weder an den API-Schluessel noch ins Internet.
# Aufruf: sandbox.sh <befehl...>   (beachtet UI_BASELINE und SHOTS_DIR)
set -uo pipefail
cd "$(dirname "$0")/.."
# Eigene Modelle (data/models/*.forma) bauen, solange es noch Netz gibt; Fehler landen im Testergebnis.
bash scripts/forma_build.sh >&2 || true
# Ausserhalb von GitHub (lokaler Test) ohne Box.
[ -n "${GITHUB_ACTIONS:-}" ] || exec "$@"

box="$(mktemp -d /tmp/box.XXXXXX)"
mkdir -p "$box/repo/.loop/shots" "$box/home"
cp -r scripts templates games "$box/repo/"
vars=(PATH=/usr/local/bin:/usr/bin:/bin "HOME=$box/home" LANG=C.UTF-8 GODOT=/usr/local/bin/godot-box)
if [ -n "${UI_BASELINE:-}" ] && [ -f "$UI_BASELINE" ]; then
	cp "$UI_BASELINE" "$box/repo/.loop/ui_baseline"
	vars+=("UI_BASELINE=$box/repo/.loop/ui_baseline")
fi
[ -z "${SHOTS_DIR:-}" ] || vars+=("SHOTS_DIR=$box/repo/.loop/shots")

[ -x /usr/local/bin/godot-box ] || sudo install -m 755 "$(command -v godot)" /usr/local/bin/godot-box
sudo chown -R nobody:nogroup "$box"
sudo timeout -k 10 900 unshare --net --pid --fork --kill-child --mount-proc \
	setpriv --reuid=nobody --regid=nogroup --clear-groups \
	env -i "${vars[@]}" bash -c 'cd "$0" && exec "$@"' "$box/repo" "$@"
rc=$?

if [ -n "${SHOTS_DIR:-}" ]; then
	mkdir -p "$SHOTS_DIR"
	# Nur echte Dateien zurueckholen, keine Verweise.
	for name in 1-start 2-spiel 2b-kamera2 3-pause 4-ende; do
		file="$box/repo/.loop/shots/$name.jpg"
		if sudo test -f "$file" && ! sudo test -L "$file"; then
			sudo cat "$file" >"$SHOTS_DIR/$name.jpg"
		fi
	done
fi
sudo rm -rf "$box"
exit $rc
