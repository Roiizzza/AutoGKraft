"""Reihenfolge der Spiele: queue.txt, oberste Zeile zuerst. Neue Spiele stellen sich hinten an."""
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def order(root=ROOT):
    games = sorted(p.name for p in (root / "games").iterdir() if (p / "BACKLOG.md").exists())
    queue = root / "queue.txt"
    listed = queue.read_text("utf-8").split() if queue.exists() else []
    return [g for g in dict.fromkeys(listed) if g in games] + [g for g in games if g not in listed]


def move(game, front, root=ROOT):
    others = [g for g in order(root) if g != game]
    if len(others) == len(order(root)):
        return  # unbekanntes Spiel
    result = [game] + others if front else others + [game]
    (root / "queue.txt").write_text("\n".join(result) + "\n", "utf-8", newline="\n")
