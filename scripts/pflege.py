"""Kuemmert sich um den Loop: Verbesserungsrunden, Benachrichtigungen, Wochenbericht.

pflege : nach jeder Runde (Umgebung: AGENT_RESULT)
bericht: einmal pro Woche
Benachrichtigt wird mit einem Issue, das den Besitzer erwaehnt (GitHub schickt das aufs Handy).
"""
import datetime
import json
import os
import re
import subprocess
import sys
from pathlib import Path

import pick_game
import warteschlange

ROOT = Path(__file__).resolve().parent.parent
REPO = os.environ.get("GITHUB_REPOSITORY", "Roiizzza/AutoGKraft")
OWNER = REPO.split("/")[0]
ROUNDS = 3


def run(*args):
    return subprocess.run(args, cwd=ROOT, capture_output=True, text=True, encoding="utf-8", check=True).stdout


def gh(*args):
    return run("gh", *args, "--repo", REPO)


def clean(text):
    """Texte der KI duerfen niemanden erwaehnen und nichts verlinken."""
    return text.replace("@", "").replace("#", "").replace("**", "").strip()


def games():
    for folder in sorted((ROOT / "games").iterdir()):
        if (folder / "game.json").exists() and (folder / "BACKLOG.md").exists():
            title = json.loads((folder / "game.json").read_text("utf-8")).get("title", folder.name)
            lines = (folder / "BACKLOG.md").read_text("utf-8").splitlines()
            yield folder, clean(str(title)), lines


def count(lines, mark):
    return sum(line.startswith(f"- [{mark}]") for line in lines)


def notify(title, body, state="all"):
    """Legt die Meldung nur an, wenn es sie noch nicht gibt."""
    known = json.loads(gh("issue", "list", "--state", state, "--limit", "200", "--json", "title"))
    title = title[:120]
    if all(issue["title"] != title for issue in known):
        gh("issue", "create", "--title", title, "--body", f"@{OWNER} {body}")
        print(f"gemeldet: {title}")


def resume():
    """'Weiter' hebt 'Stopp' auf: beide Issues schliessen."""
    issues = json.loads(gh("issue", "list", "--state", "open", "--author", OWNER, "--limit", "50",
                           "--json", "number,title"))
    if any(i["title"].strip().lower() == "weiter" for i in issues):
        for issue in issues:
            if issue["title"].strip().lower() in ("stopp", "weiter"):
                gh("issue", "close", str(issue["number"]))


def stuck():
    if os.environ.get("AGENT_RESULT") != "failure":
        return
    runs = json.loads(gh("run", "list", "--workflow", "loop.yml", "--status", "completed", "--limit", "10",
                         "--json", "conclusion"))
    last = [r["conclusion"] for r in runs if r["conclusion"] not in ("cancelled", "skipped")][:2]
    if last == ["failure", "failure"]:
        notify("Loop steckt fest", "Drei Runden nacheinander sind abgebrochen. Haeufige Ursache: der "
               f"NVIDIA-Schluessel ist ungueltig oder das Kontingent verbraucht. Protokoll: "
               f"https://github.com/{REPO}/actions", state="open")


def priority():
    """Issue "Vorrang: <spiel>" stellt das Spiel nach vorn."""
    issues = json.loads(gh("issue", "list", "--state", "open", "--author", OWNER, "--limit", "50",
                           "--json", "number,title"))
    for issue in sorted(issues, key=lambda i: i["number"]):
        wanted = re.match(r"^\s*vorrang\s*:\s*([a-z0-9-]+)\s*$", issue["title"], re.I)
        if wanted:
            warteschlange.move(wanted.group(1), front=True, root=ROOT)
            gh("issue", "close", str(issue["number"]))


def problems(folder):
    """Fertig-Regel: Tests und Bedien-Test muessen sauber sein."""
    result = subprocess.run(["bash", "scripts/sandbox.sh", "bash", "scripts/run_tests.sh", f"games/{folder.name}"],
                            cwd=ROOT, capture_output=True, text=True, encoding="utf-8", errors="replace")
    found = [line for line in result.stdout.splitlines() if line.startswith(("UI-FEHLER", "FAIL"))]
    if result.returncode and not found:
        found = ["FAIL: Tests nicht bestanden"]
    # Messwerte der Foto-Pruefung (ueberbelichtet, verdeckt, zu viele Zeichenaufrufe ...) zaehlen auch.
    report = ROOT / "optik" / folder.name / "report.md"
    if report.exists():
        found += [line.strip() for line in report.read_text("utf-8").splitlines() if line.startswith("BILD-FEHLER")]
    return list(dict.fromkeys(found))


def care():
    resume()
    priority()
    stuck()
    for folder, title, lines in games():
        for line in lines:
            if line.startswith("- [!]"):
                task = clean(line[5:])[:60]
                notify(f"Uebersprungen: {title}: {task}",
                       f"Diese Aufgabe ist fuenfmal gescheitert und wird ausgelassen. Der Loop arbeitet weiter.")
        parked = folder / "stall.json"
        if parked.exists() and (date := json.loads(parked.read_text("utf-8")).get("parked")):
            notify(f"Zurueckgestellt: {title} ({date})", "Acht Runden ohne erledigte Aufgabe. Das Spiel stellt "
                   "sich hinten an, damit die anderen weiterkommen.")
        if count(lines, " ") or not count(lines, "x"):
            continue
        found = problems(folder)
        done = sum("Verbesserungsrunde" in line for line in lines)
        if found and sum("**Qualitaet**" in line for line in lines) < 2:
            add_task(folder, f"**Qualitaet**: Behebe diese Befunde der Pruefung: {clean('; '.join(found))[:600]}")
        elif done < ROUNDS:
            add_task(folder, f"**Verbesserungsrunde {done + 1} von {ROUNDS}**: Pruefe das fertige Spiel kritisch "
                     "(Spielspass, Optik-Bericht, Verstaendlichkeit). Haenge UNTER dieser Zeile 3 bis 8 neue, "
                     "kleine Aufgaben im Format '- [ ] ...' an, die es spuerbar besser machen, und hake diese "
                     "Zeile ab. In dieser Runde keinen Code aendern.")
        else:
            if found:
                notify(f"Bitte ansehen: {title}", "Alle Aufgaben sind durch, aber die Pruefung findet noch: "
                       + clean("; ".join(found))[:600])
            else:
                notify(f"Fertig: {title}", f"Alle Aufgaben und {ROUNDS} Verbesserungsrunden sind durch, die Pruefung "
                       f"ist sauber. Jetzt spielen: https://{OWNER.lower()}.github.io/{REPO.split('/')[1]}/{folder.name}/")
            next_game()


GENRE_CYCLE = ["shooter", "plattformer", "rennen", "aufbau"]
MAX_GAMES = 60


def next_game():
    """Endlosschleife: Ist ein Spiel fertig und sonst nichts offen, beginnt automatisch das naechste (andere Gattung)."""
    all_games = list(games())
    if any(count(lines, " ") for _, _, lines in all_games) or len(all_games) >= MAX_GAMES:
        return
    three_d = [folder for folder, _, _ in all_games if (folder / "kit" / "world.gd").exists()]
    number = len(three_d) + 1
    genre = GENRE_CYCLE[len(three_d) % len(GENRE_CYCLE)]
    names = ", ".join(title for _, title, _ in all_games)
    body = (f"Genre: {genre}\n\nFreie Hand: Denk dir selbst eine Spielidee aus (Thema, Welt, Gegner oder Hindernisse, Regeln) "
            f"und baue sie so ausgereift wie du kannst. Bereits vorhanden und NICHT zu wiederholen: {names}.\n"
            "Anspruch: wie ein kleines fertiges Handyspiel aus dem Store. Pflicht: Startmenue, Einstellungen, Pause, Sieg- und "
            "Verlustbildschirm, klare Bedienung auf Handy und Computer, ausgewogene Schwierigkeit, Steigerung, Sound, Effekte, "
            "eigene Modelle per FORMA.md, gute Lesbarkeit der Anzeigen, flache Last (siehe KIT.md Abschnitt Qualitaet).")
    name = f"spiel-{number}-{genre}"
    while (ROOT / "games" / name).exists():
        number += 1
        name = f"spiel-{number}-{genre}"
    pick_game.create(name, {"title": f"Neues 3D-Spiel: Spiel {number}", "body": body})
    notify("Naechstes Spiel gestartet", f"{name} ({genre}) wurde angelegt. Der Loop plant und baut es jetzt.")


def add_task(folder, task):
    with (folder / "BACKLOG.md").open("a", encoding="utf-8", newline="\n") as backlog:
        backlog.write(f"\n- [ ] {task}\n")


def report():
    since = datetime.datetime.now(datetime.timezone.utc) - datetime.timedelta(days=7)
    runs = json.loads(gh("run", "list", "--workflow", "loop.yml", "--limit", "300",
                         "--json", "conclusion,createdAt"))
    week = [r for r in runs if datetime.datetime.fromisoformat(r["createdAt"].replace("Z", "+00:00")) > since]
    failed = sum(r["conclusion"] == "failure" for r in week)
    text = [f"Dein Wochenbericht. {len(week)} Runden, davon {failed} mit Fehler abgebrochen."]
    for folder, title, lines in games():
        text.append(f"\n### {title}\n{count(lines, 'x')} Aufgaben erledigt, {count(lines, ' ')} offen, "
                    f"{count(lines, '!')} uebersprungen.")
        log = run("git", "log", "--since=7 days ago", "--format=%an|%s", "--", f"games/{folder.name}")
        changes = [clean(line.split("|", 1)[1]) for line in log.splitlines()
                   if line.startswith("nemotron-loop|") and "Fortschritt:" not in line]
        text += [f"- {change}" for change in changes[:8]]
    text.append(f"\nSpielen: https://{OWNER.lower()}.github.io/{REPO.split('/')[1]}/")
    notify(f"Wochenbericht {datetime.date.today():%d.%m.%Y}", "\n".join(text))


if __name__ == "__main__":
    {"pflege": care, "bericht": report}[sys.argv[1]]()
