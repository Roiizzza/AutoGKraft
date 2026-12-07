"""Buchfuehrung nach einer Bau-Runde.

- Fuenf gescheiterte Runden an derselben Aufgabe: die Aufgabe wird uebersprungen.
- Acht Runden ohne eine neu erledigte Aufgabe: das Spiel stellt sich hinten an (Rundenbudget).

Aufruf: python scripts/progress.py <spiel-id> "<oberste offene Aufgabe vor der Runde>"
Umgebung: PASSED=true, wenn die Runde die Tests bestanden hat.
"""
import datetime
import json
import os
import re
import sys
from pathlib import Path

import warteschlange

LIMIT = 5
BUDGET = 8


def load(path):
    return json.loads(path.read_text("utf-8")) if path.exists() else {}


def store(path, data):
    path.write_text(json.dumps(data, ensure_ascii=False) + "\n", "utf-8", newline="\n")


def attempts(folder, before, passed):
    backlog = folder / "BACKLOG.md"
    text = backlog.read_text("utf-8")
    first = next((line for line in text.splitlines() if line.startswith("- [ ] ")), "")
    state = folder / "attempts.json"
    if first != before:
        state.unlink(missing_ok=True)
        return
    if passed:
        return  # Fortschritt ohne Haken zaehlt nicht als Fehlversuch
    old = load(state)
    count = (old.get("count", 0) if old.get("task") == before else 0) + 1
    if count >= LIMIT:
        backlog.write_text(text.replace(before, "- [!]" + before[5:], 1), "utf-8", newline="\n")
        state.unlink(missing_ok=True)
        (folder / "draft.patch").unlink(missing_ok=True)
        print(f"uebersprungen: {before}")
        return
    store(state, {"task": before, "count": count})
    print(f"Versuch {count} von {LIMIT}: {before}")


def budget(folder):
    done = len(re.findall(r"^- \[x\]", (folder / "BACKLOG.md").read_text("utf-8"), re.M))
    state = folder / "stall.json"
    stall = load(state)
    stall["rounds"] = 0 if done > stall.get("done", -1) else stall.get("rounds", 0) + 1
    stall["done"] = done
    if stall["rounds"] >= BUDGET and len(warteschlange.order(folder.parent.parent)) > 1:
        warteschlange.move(folder.name, front=False, root=folder.parent.parent)
        stall["rounds"] = 0
        stall["parked"] = datetime.date.today().strftime("%d.%m.%Y")
        print(f"zurueckgestellt: {folder.name}")
    store(state, stall)


def main(game, before, root=warteschlange.ROOT):
    folder = root / "games" / game
    if not re.fullmatch(r"[a-z0-9-]+", game) or not folder.is_dir():
        return
    if before.startswith("- [ ] "):
        attempts(folder, before, os.environ.get("PASSED") == "true")
    budget(folder)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2], Path(__file__).resolve().parent.parent)
