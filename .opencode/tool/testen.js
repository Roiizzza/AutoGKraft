// Werkzeug "testen" fuer OpenCode. Ohne Parameter: es kann nichts anderes ausfuehren als den Test.
import { execFile } from "node:child_process"

export default {
  description:
    "Testet den aktuellen Stand deines Spiels (Syntax, Test-Bot, Bedien-Test) und zeigt Fehler mit Datei " +
    "und Zeile. Nutze es nach jeder groesseren Aenderung und bevor du fertig bist. Dauert etwa eine Minute.",
  args: {},
  async execute() {
    return new Promise((resolve) => {
      execFile("bash", ["scripts/testen.sh"], { timeout: 960000, maxBuffer: 4 * 1024 * 1024 },
        (error, stdout, stderr) => resolve(stdout || stderr || String(error)))
    })
  },
}
