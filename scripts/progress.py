"""Merkt sich, wie oft die oberste Aufgabe gescheitert ist; nach fuenf Versuchen wird sie uebersprungen.

Aufruf: python scripts/progress.py <spiel-id> "<oberste offene Aufgabe vor der Runde>"
"""
import json
import re
import sys
from pathlib import Path

LIMIT = 5


def main(game, before):
    folder = Path(__file__).resolve().parent.parent / "games" / game
    if not re.fullmatch(r"[a-z0-9-]+", game) or not folder.is_dir() or not before.startswith("- [ ] "):
        return
    backlog = folder / "BACKLOG.md"
    text = backlog.read_text("utf-8")
    first = next((line for line in text.splitlines() if line.startswith("- [ ] ")), "")
    state = folder / "attempts.json"
    if first != before:
        state.unlink(missing_ok=True)
        return
    old = json.loads(state.read_text("utf-8")) if state.exists() else {}
    count = (old.get("count", 0) if old.get("task") == before else 0) + 1
    if count >= LIMIT:
        backlog.write_text(text.replace(before, "- [!]" + before[5:], 1), "utf-8", newline="\n")
        state.unlink(missing_ok=True)
        (folder / "draft.patch").unlink(missing_ok=True)
        print(f"uebersprungen: {before}")
        return
    state.write_text(json.dumps({"task": before, "count": count}, ensure_ascii=False) + "\n",
                     "utf-8", newline="\n")
    print(f"Versuch {count} von {LIMIT}: {before}")


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
