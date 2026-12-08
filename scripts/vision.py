"""Laesst ein Nemotron-Bildmodell die Bildschirmfotos eines Spiels pruefen.

Aufruf: python3 scripts/vision.py <spielordner> <fotoordner> <bericht.md>
"""
import base64
import json
import os
import re
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path

URL = "https://integrate.api.nvidia.com/v1/chat/completions"
MODELS = ["nvidia/nemotron-3.5-super-vl-120b-a12b", "nvidia/nemotron-3-nano-omni-30b-a3b-reasoning"]
SCREENS = {"1-start": "Startbildschirm", "2-spiel": "Laufendes Spiel", "2b-kamera2": "Laufendes Spiel (zweite Kameraansicht)",
           "3-pause": "Pausenmenue",
           "4-ende": "Spielende (verloren)"}
PROMPT = """Du bist Qualitaetspruefer fuer ein Spiel (Handy oder Browser, 2D oder 3D, Hoch- oder Querformat).
Spiel: {title}. {description}
Das Bild zeigt: {screen}.
Antworte auf Deutsch, kurz, nur zu dem, was du im Bild WIRKLICH siehst, genau in dieser Form:
FEHLER:
- (abgeschnitten, ueberlappend, unlesbar, leere Kaestchen, falsche oder technische Texte, Dinge ausserhalb
  des Bildes, zu dunkel oder ueberbelichtet, fehlende Anzeige; bei 3D zusaetzlich: pinke Wuerfel (fehlendes Modell),
  Figuren oder Gebaeude, die in Waenden oder im Boden stecken, schwebende Dinge, leerer oder einfarbiger Himmel,
  Anzeigen, die das Spielgeschehen verdecken, unlesbarer Text auf hellem Grund; mit Ort im Bild. Hoechstens 4. Sonst "keine")
IDEEN:
- (hoechstens 2 einfache optische Verbesserungen)"""


def ask(model, text, image):
    body = {"model": model, "temperature": 0.2, "max_tokens": 2500, "messages": [{"role": "user", "content": [
        {"type": "text", "text": text},
        {"type": "image_url", "image_url": {"url": "data:image/jpeg;base64," + base64.b64encode(image).decode()}},
    ]}]}
    request = urllib.request.Request(URL, json.dumps(body).encode(), {
        "Authorization": "Bearer " + os.environ["NVIDIA_API_KEY"], "Content-Type": "application/json"})
    with urllib.request.urlopen(request, timeout=180) as response:
        answer = json.load(response)["choices"][0]["message"].get("content") or ""
    answer = re.sub(r"<think>.*?</think>", "", answer, flags=re.S).split("</think>")[-1].strip()
    if "FEHLER" not in answer:
        raise ValueError("Antwort ohne Abschnitt FEHLER")
    return answer[answer.index("FEHLER"):][:1500]


def review(text, image):
    for model in MODELS:
        for attempt in range(2):
            try:
                return ask(model, text, image), model
            except urllib.error.HTTPError as error:
                print(f"{model}: HTTP {error.code} {error.read()[:300]!r}")
                if error.code not in (429, 500, 502, 503):
                    break
            except (OSError, ValueError, KeyError) as error:
                print(f"{model}: {error}")
            time.sleep(15)
    return "", ""


def main(game, shots, report):
    meta = json.loads((Path(game) / "game.json").read_text("utf-8"))
    parts = []
    for name, screen in SCREENS.items():
        picture = Path(shots) / f"{name}.jpg"
        if not picture.exists():
            continue
        text = PROMPT.format(title=meta.get("title", ""), description=meta.get("description", ""), screen=screen)
        answer, model = review(text, picture.read_bytes())
        if answer:
            parts.append(f"## {screen}\n\n{answer}\n")
            print(f"== {screen} ({model})\n{answer}")
    gates = Path(shots) / "gates.txt"
    measured = gates.read_text("utf-8").strip() if gates.exists() else ""
    if measured:
        parts.append("## Messwerte aus den Fotos (automatisch, zuerst beheben)\n\n" + measured + "\n")
        print(measured)
    if not parts:
        sys.exit("Keine Bewertung erhalten")
    Path(report).write_text("# Optik-Pruefung durch die Bild-KI\n\n" + "\n".join(parts), "utf-8", newline="\n")


if __name__ == "__main__":
    main(*sys.argv[1:4])
