"""Erzeugt die installierbare Spieleseite (App) in build/web aus den Spieleordnern."""
import html
import json
import os
import re
import shutil
import struct
import subprocess
import zlib
from pathlib import Path

import warteschlange

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "build" / "web"
TEMPLATE = ROOT / "scripts" / "site" / "index.html"
REPO = os.environ.get("GITHUB_REPOSITORY", "Roiizzza/AutoGKraft")
HOME_BUTTON = ('<a href="../" style="position:fixed;right:8px;top:8px;z-index:10;padding:6px 11px;'
               'border-radius:8px;background:#0008;color:#fff;font:700 18px system-ui;'
               'text-decoration:none" aria-label="Zur Übersicht">&#8962;</a>')


def git(*args):
    return subprocess.run(["git", *args], cwd=ROOT, capture_output=True, text=True,
                          encoding="utf-8", check=True).stdout


def read_game(game):
    folder = ROOT / "games" / game
    meta = json.loads((folder / "game.json").read_text("utf-8"))
    backlog = (folder / "BACKLOG.md").read_text("utf-8")
    done = len(re.findall(r"^- \[x\]", backlog, re.M | re.I))
    todo = len(re.findall(r"^- \[ \]", backlog, re.M))
    skipped = len(re.findall(r"^- \[!\]", backlog, re.M))
    own_code = len(git("log", "--format=%h", "--", f"games/{game}/scripts/sim.gd").split()) > 1
    return {"id": game, "own_code": own_code, "title": str(meta.get("title", game)),
            "description": str(meta.get("description", "")),
            "done": done, "todo": todo, "skipped": skipped, "total": done + todo + skipped,
            "changed": int(git("log", "-1", "--format=%ct", "--", f"games/{game}").strip() or 0),
            "log": git("log", "-4", "--format=%s", "--", f"games/{game}").splitlines()}


def card(g):
    gid = g["id"]
    # Solange nur die Vorlage vorliegt, nicht als Spiel zeigen.
    ready = g["done"] > 0 or g["own_code"]
    preview = f'<img src="{gid}/preview.png" alt="">' if ready and (OUT / gid / "preview.png").exists() else ""
    play = f'<a class="button" href="{gid}/">Spielen</a>' if ready         else "<strong>&#128679; Noch nicht spielbar.</strong><br>"
    state = "Fertig – wartet auf dein Okay" if g["total"] and not g["todo"] \
        else f"{g['done']} von {g['total']} Aufgaben erledigt"
    if g["skipped"]:
        state += f", {g['skipped']} übersprungen"
    changes = "".join(f"<li>{html.escape(line)}</li>" for line in g["log"])
    return f"""<article data-game="{gid}">{preview}<div class="live idle">…</div><h3>{html.escape(g["title"])}</h3>
<p>{html.escape(g["description"])}</p>
<progress value="{g["done"]}" max="{max(g["total"], 1)}"></progress><small class="count">{state}</small>
<p>{play}
<button class="second" data-feedback="{gid}">Feedback</button>
<a class="button second first" href="https://github.com/{REPO}/issues/new?title=Vorrang%3A%20{gid}&amp;body=Dieses%20Spiel%20als%20Naechstes%20bauen" hidden>&#11014; Als Nächstes bauen</a></p>
<small class="queue"></small>
<p><a class="link" href="https://github.com/{REPO}/blob/main/games/{gid}/BACKLOG.md">Aufgabenliste</a></p>
<details><summary>Letzte Änderungen</summary><ul>{changes}</ul></details></article>"""


def section(title, games):
    if not games:
        return ""
    return f'<h2>{title}</h2><div class="grid">{"".join(card(g) for g in games)}</div>'


def icon(size):
    """Einfaches App-Symbol (Turm auf gruenem Grund) als PNG, ohne Zusatzpakete."""
    def color(x, y):
        u, v = x / size, y / size
        body = 0.37 < u < 0.63 and 0.38 <= v < 0.78
        head = 0.28 < u < 0.72 and 0.30 <= v < 0.42
        teeth = 0.22 <= v < 0.30 and (0.28 < u < 0.38 or 0.45 < u < 0.55 or 0.62 < u < 0.72)
        return (79, 163, 255) if body or head or teeth else (31, 59, 44)

    rows = b"".join(b"\0" + bytes(c for x in range(size) for c in color(x, y)) for y in range(size))

    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))

    header = struct.pack(">IIBBBBB", size, size, 8, 2, 0, 0, 0)
    return b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header) + chunk(b"IDAT", zlib.compress(rows)) + chunk(b"IEND", b"")


def main():
    games = [read_game(p.name) for p in (ROOT / "games").iterdir() if (p / "game.json").exists()]
    queue = warteschlange.order(ROOT)
    games.sort(key=lambda g: queue.index(g["id"]) if g["id"] in queue else 99)
    OUT.mkdir(parents=True, exist_ok=True)
    values = {
        "REPO": REPO,
        "OPTIONS": "".join(f'<option value="{g["id"]}">{html.escape(g["title"])}</option>' for g in games),
        "GAMES": section("In Arbeit", [g for g in games if g["todo"]])
        + section("Fertig", [g for g in games if not g["todo"]]),
    }
    page = re.sub(r"\{\{(\w+)\}\}", lambda m: values[m.group(1)], TEMPLATE.read_text("utf-8"))
    (OUT / "index.html").write_text(page, "utf-8")
    for script in ("live.js", "optik.js"):
        shutil.copyfile(TEMPLATE.with_name(script), OUT / script)

    for size in (192, 512):
        (OUT / f"icon-{size}.png").write_bytes(icon(size))
    (OUT / "manifest.webmanifest").write_text(json.dumps({
        "name": "AutoGKraft Spiele", "short_name": "AutoGKraft", "lang": "de",
        "start_url": "./", "scope": "./", "display": "standalone",
        "background_color": "#12211a", "theme_color": "#12211a",
        "icons": [{"src": f"icon-{s}.png", "sizes": f"{s}x{s}", "type": "image/png"} for s in (192, 512)],
    }), "utf-8")

    # In jedem Spiel ein Knopf zurueck zur Uebersicht (in der App gibt es keine Adresszeile).
    for g in games:
        export = OUT / g["id"] / "index.html"
        if export.exists():
            export.write_text(export.read_text("utf-8").replace("</body>", HOME_BUTTON + "</body>"), "utf-8")
    print(f"{len(games)} Spiel(e) auf der Uebersicht")


if __name__ == "__main__":
    main()
