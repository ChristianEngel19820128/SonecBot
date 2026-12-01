# SonecBot – Aktuelle Übergabe

Stand: 02.12.2026 · develop · Basis vor O2: 62de7fd2207176092112e16970267450459e07c4

AGENTS lesen, tatsächlichen HEAD prüfen. Arbeitsblock A einschließlich Bewegung, Jumppod und A6 abgeschlossen. Phase B: B01 zentrale Schadensgrundlage, B02 Schadensmatrix und B03 Explosionen/Druckwellen einschließlich B03e kontinuierlicher Kontakte funktional abgenommen; Performancefreigabe nach späteren Rucklern zurückgezogen. B04 Walker folgt nach Performancearbeit. Kein veröffentlichter Alpha-Build behauptet.

Performance: Broadphase, Geometrie, Wolken, Timer, Rauch, Flame F0–F7, REF0–REF4 und Jetfire bis J7.1 bearbeitet. Flame-Produktionspfad und REF-Paket abgenommen; Timer-Referenzvergleich B2 alt 8/12 offen. J7.1 Entwicklerabnahme 9/9 auf a10759b, Jetfire 402/402; kein gemessener Gewinn behauptet. Debug-Menü und PHP-Analyzer vorhanden. Offene Fehler siehe KNOWNBUGS, weitere Optimierungen und Evidenz siehe [PERFORMANCE](docs/PERFORMANCE.md), Bedienung [DIAGNOSTICS](docs/DIAGNOSTICS.md), Analyzer [tools/AGK_ANALYZER.md](tools/AGK_ANALYZER.md).

## Genau ein nächster Schritt

Developer acceptance 9/9 on a10759b: AGK compile/start, Jetfire 402/402, Sonec/Drone/Bomber/Flarak visual streams including tilt/flight angles, no disturbing visual change without particle rotation, pause/restart, B03 28/28 and B03e 72/72. J7.1 accepted in tested scope; no measured performance claim yet. Next J7.2: HTML5 export unchanged J7.1 code, INSERT > Benchmarks > Jetfire J7.1 timing series, all six cases, visible particles, same browser/settings as J5, screenshot. Compare against J5 J4 f5cfa8d (code 71ca85b) and repeat reference if necessary; matching events/births/fuel/active/sample counts, zero errors, 33 shared sprites / 0 fallback. Do not mix density or culling into this comparison.

Keine pauschale Wiederholung unbetroffener Selbsttests. J7.3 und Culling getrennt; keine neuen Designfreigaben durch O2.

Historische Einzelabnahmen und Arbeitsstände: [Stand vor O2](https://github.com/ChristianEngel19820128/SonecBot/blob/62de7fd2207176092112e16970267450459e07c4/HANDOFF.md). Technische Referenz: TECHNICAL.md; Releaseumfang: REAL_ALPHA_ROADMAP.md.
