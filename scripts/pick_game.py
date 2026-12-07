"""Waehlt das Spiel der naechsten Runde oder legt ein neues aus der Vorlage an.

pick     : liest .loop/issues.json (nur Issues des Besitzers), schreibt .loop/feedback.json,
           gibt game=<id>, new=<true|false>, issue=<nr> als GitHub-Output aus.
create   : python scripts/pick_game.py create <id> <issue-datei.json>
"""
import json
import re
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GAMES = ROOT / "games"
NEW_PREFIX = re.compile(r"^\s*neues spiel\s*:\s*(.+)$", re.I)
TAG = re.compile(r"^\s*\[([a-z0-9-]+)\]")


def slugify(name):
    for old, new in (("ä", "ae"), ("ö", "oe"), ("ü", "ue"), ("ß", "ss")):
        name = name.lower().replace(old, new)
    return re.sub(r"[^a-z0-9]+", "-", name).strip("-")[:30].strip("-")


def open_tasks(game):
    return len(re.findall(r"^- \[ \]", (GAMES / game / "BACKLOG.md").read_text("utf-8"), re.M))


def created(game):
    out = subprocess.run(["git", "log", "--diff-filter=A", "--format=%ct", "--", f"games/{game}/project.godot"],
                         cwd=ROOT, capture_output=True, text=True, check=True).stdout.split()
    return int(out[-1]) if out else 0


def issue_game(issue):
    """Zu welchem Spiel gehoert ein Issue? Ohne Kennung: Tower Defense."""
    title = issue["title"]
    new = NEW_PREFIX.match(title)
    if new:
        return slugify(new.group(1))
    tag = TAG.match(title)
    return tag.group(1) if tag else "tower-defense"


def create(game, issue):
    if not re.fullmatch(r"[a-z0-9-]+", game) or (GAMES / game).exists():
        sys.exit(f"ungueltiger oder vorhandener Spielname: {game}")
    target = GAMES / game
    shutil.copytree(ROOT / "templates" / "godot", target,
                    ignore=shutil.ignore_patterns(".godot", "*.uid"))
    # Passendes Grafikpaket fuer dieses Spiel, falls vorhanden.
    pack = ROOT / "packs" / game
    if pack.is_dir():
        shutil.copytree(pack / "assets", target / "assets", dirs_exist_ok=True)
        kit = target / "KIT.md"
        kit.write_bytes(kit.read_bytes() + (pack / "KIT.extra.md").read_bytes())
    name = NEW_PREFIX.match(issue["title"]).group(1).strip()[:60]
    (target / "game.json").write_text(json.dumps(
        {"title": name, "description": "Neues Spiel, wird gerade entwickelt."},
        ensure_ascii=False, indent=2) + "\n", "utf-8", newline="\n")
    (target / "DESIGN.md").write_text(
        f"# Design: {name}\n\n## Idee des Besitzers\n{(issue.get('body') or name).strip()}\n\n"
        "## Regeln fuer die Entwicklung\n"
        "- Hochformat 720x1280, mit einem Finger bedienbar, Texte auf Deutsch.\n"
        "- Spiellogik in scripts/sim.gd (ohne Grafik, deterministisch), Bot in scripts/bot.gd.\n"
        "- Zahlenwerte in data/balance.json, Grafik per Code, Dateien unter 500 Zeilen.\n"
        "- Wer nichts tut, gewinnt nicht; der Bot kann gewinnen.\n", "utf-8", newline="\n")


def pick(wanted):
    issues = json.loads((ROOT / ".loop" / "issues.json").read_text("utf-8"))
    commands = {i["title"].strip().lower() for i in issues}
    issues = [i for i in issues
              if not i["title"].startswith("Chat") and i["title"].strip().lower() not in ("stopp", "weiter")]
    games = sorted(p.name for p in GAMES.iterdir() if (p / "BACKLOG.md").exists())
    game, new, number = "", False, ""
    feedback_games = [issue_game(i) for i in sorted(issues, key=lambda i: i["number"])
                      if not NEW_PREFIX.match(i["title"]) and issue_game(i) in games]
    ideas = [i for i in sorted(issues, key=lambda i: i["number"])
             if NEW_PREFIX.match(i["title"]) and issue_game(i) and issue_game(i) not in games]
    unfinished = [g for g in games if open_tasks(g)]
    if "stopp" in commands and "weiter" not in commands:
        pass  # angehalten: kein Spiel waehlen
    elif wanted in games:
        game = wanted
    elif feedback_games:
        game = feedback_games[0]
    elif ideas:
        game, new, number = issue_game(ideas[0]), True, ideas[0]["number"]
    elif unfinished:
        # Ein Spiel erst fertig bauen: das zuletzt begonnene zuerst.
        game = max(unfinished, key=created)
    if new:
        create(game, next(i for i in issues if i["number"] == number))
    feedback = [i for i in issues if issue_game(i) == game]
    (ROOT / ".loop" / "feedback.json").write_text(json.dumps(feedback, ensure_ascii=False), "utf-8")
    print(f"game={game}\nnew={'true' if new else 'false'}\nissue={number}")


if __name__ == "__main__":
    if sys.argv[1] == "create":
        create(sys.argv[2], json.loads(Path(sys.argv[3]).read_text("utf-8")))
    else:
        pick(sys.argv[2] if len(sys.argv) > 2 else "")
