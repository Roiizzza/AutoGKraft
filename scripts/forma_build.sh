#!/usr/bin/env bash
# Baut 3D-Modelle aus den .forma-Skripten, die Nemotron in games/<id>/data/models/ schreibt.
# Ergebnis: games/<id>/assets/models/custom/<name>.glb (in Godot: Models.make("custom/<name>", hoehe)).
# Laeuft ausserhalb der Schutzbox (die Box hat kein Netz); .forma ist eine reine Beschreibungssprache.
# Aufruf: forma_build.sh [games/<id> ...]; ohne Angabe alle Spiele.
set -uo pipefail
cd "$(dirname "$0")/.."
[ $# -gt 0 ] || set -- games/*/
FORMA_VERSION="0.4.6"
fail=0

if command -v forma >/dev/null 2>&1; then FORMA=(forma)
elif command -v npx >/dev/null 2>&1; then FORMA=(npx --yes "forma-3d@$FORMA_VERSION")
else FORMA=(); fi

for game in "$@"; do
	game="${game%/}"
	shopt -s nullglob
	files=("$game"/data/models/*.forma)
	shopt -u nullglob
	[ ${#files[@]} -gt 0 ] || continue
	out="$game/assets/models/custom"
	rm -rf "$out"; mkdir -p "$out"
	for f in "${files[@]}"; do
		name="$(basename "$f" .forma)"
		if [[ ! "$name" =~ ^[a-z0-9_-]+$ ]]; then
			echo "FORMA-FEHLER $f: Dateiname nur a-z, 0-9, _ und -"; fail=1; continue
		fi
		# Dateien von der Platte einlesen darf ein Modell nicht.
		if grep -qE '(load|import)[a-z_]*[[:space:]]*\(|/etc/|\.\./' "$f"; then
			echo "FORMA-FEHLER $f: load(), Pfade und .. sind nicht erlaubt"; fail=1; continue
		fi
		work="$(mktemp -d)"
		cp "$f" "$work/in.forma"
		log="$work/log.txt"
		if [ ${#FORMA[@]} -eq 0 ]; then rc=127; else
			(cd "$work" && timeout 180 env -i PATH="$PATH" HOME="$work" npm_config_cache="${TMPDIR:-/tmp}/forma-npm-cache" ${NODE_EXTRA_CA_CERTS:+NODE_EXTRA_CA_CERTS=$NODE_EXTRA_CA_CERTS} ${HTTPS_PROXY:+HTTPS_PROXY=$HTTPS_PROXY} "${FORMA[@]}" eval --scene --out out.glb in.forma) >"$log" 2>&1
			rc=$?
		fi
		if [ $rc -ne 0 ] || [ ! -s "$work/out.glb" ]; then
			if [ $rc -eq 127 ]; then echo "FORMA-HINWEIS: forma ist nicht installiert, $f wurde nicht gebaut"
			else echo "FORMA-FEHLER $f:"; grep -vE '^npm (warn|notice)' "$log" | head -12 | cut -c1-300; fi
			fail=1
		else
			cp "$work/out.glb" "$out/$name.glb"
			tris="$(python3 -I - "$out/$name.glb" <<'PY'
import json, struct, sys
b = open(sys.argv[1], "rb").read()
j = json.loads(b[20:20 + struct.unpack("<I", b[12:16])[0]])
n = 0
for m in j.get("meshes", []):
    for p in m["primitives"]:
        n += j["accessors"][p["indices"]]["count"] // 3 if "indices" in p else j["accessors"][p["attributes"]["POSITION"]]["count"] // 3
print(n)
PY
)"
			echo "forma: $name.glb gebaut (${tris:-?} Dreiecke)"
			if [ "${tris:-0}" -gt 6000 ]; then
				echo "FORMA-FEHLER $f: $tris Dreiecke, erlaubt sind 6000 (Handy). Rundungen mit segs=12 oder 16, kleinere Details weglassen, weniger Teile."; fail=1
			fi
		fi
		rm -rf "$work"
	done
done
exit $fail
