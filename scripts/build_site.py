"""Erzeugt die Uebersichtsseite build/web/index.html aus den Spieleordnern."""
import html
import json
import os
import re
import subprocess
from pathlib import Path
from urllib.parse import quote

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "build" / "web"
REPO = os.environ.get("GITHUB_REPOSITORY", "Roiizzza/AutoGKraft")
ISSUES = f"https://github.com/{REPO}/issues/new?title="

STYLE = """
body{margin:0;font-family:system-ui,sans-serif;background:#12211a;color:#eef3ef}
main{max-width:900px;margin:auto;padding:20px}
.grid{display:grid;gap:18px;grid-template-columns:repeat(auto-fill,minmax(260px,1fr))}
article{background:#1f3b2c;border-radius:14px;padding:16px}
img{width:100%;aspect-ratio:9/12;object-fit:cover;border-radius:10px}
a.button{display:inline-block;padding:12px 18px;margin:4px 6px 4px 0;border-radius:10px;
background:#4fa3ff;color:#08131f;text-decoration:none;font-weight:700}
a.second{background:#3c5748;color:#eef3ef}
progress{width:100%}
small,li{color:#b7c8bd}
ul{padding-left:18px}
"""


def card(game):
    folder = ROOT / "games" / game
    meta = json.loads((folder / "game.json").read_text("utf-8"))
    backlog = (folder / "BACKLOG.md").read_text("utf-8")
    done = len(re.findall(r"^- \[x\]", backlog, re.M | re.I))
    todo = len(re.findall(r"^- \[ \]", backlog, re.M))
    skipped = len(re.findall(r"^- \[!\]", backlog, re.M))
    total = done + todo + skipped
    log = subprocess.run(["git", "log", "-4", "--format=%s", "--", f"games/{game}"],
                         cwd=ROOT, capture_output=True, text=True, encoding="utf-8",
                         check=True).stdout.splitlines()
    title = html.escape(str(meta.get("title", game)))
    preview = f'<img src="{game}/preview.png" alt="">' if (OUT / game / "preview.png").exists() else ""
    state = "Fertig – wartet auf dein Okay" if total and not todo else f"{done} von {total} Aufgaben erledigt"
    if skipped:
        state += f", {skipped} übersprungen"
    changes = "".join(f"<li>{html.escape(line)}</li>" for line in log)
    return f"""<article>{preview}<h2>{title}</h2>
<p>{html.escape(str(meta.get("description", "")))}</p>
<progress value="{done}" max="{max(total, 1)}"></progress><small>{state}</small>
<p><a class="button" href="{game}/">Spielen</a>
<a class="button second" href="{ISSUES}{quote(f'[{game}] ')}">Feedback geben</a></p>
<p><a href="https://github.com/{REPO}/blob/main/games/{game}/BACKLOG.md" style="color:#9fd0ff">Aufgabenliste</a></p>
<details><summary>Letzte Änderungen</summary><ul>{changes}</ul></details></article>"""


def main():
    games = sorted(p.name for p in (ROOT / "games").iterdir() if (p / "game.json").exists())
    page = f"""<!doctype html><html lang="de"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1"><title>AutoGKraft Spiele</title>
<style>{STYLE}</style></head><body><main><h1>AutoGKraft Spiele</h1>
<p><a class="button" href="{ISSUES}{quote('Neues Spiel: ')}">Neues Spiel vorschlagen</a>
<a class="button second" href="{ISSUES}{quote('Chat: ')}">Mit der KI chatten</a>
<a class="button second" href="https://github.com/{REPO}/actions">Was passiert gerade?</a></p>
<div class="grid">{''.join(card(g) for g in games)}</div></main></body></html>"""
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / "index.html").write_text(page, "utf-8")
    print(f"{len(games)} Spiel(e) auf der Uebersicht")


if __name__ == "__main__":
    main()
