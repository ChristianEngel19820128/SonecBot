# SonecBot – Offene Fehler und Fehlerverdachte

Stand: 02.12.2026 · Regeln: AGENTS.md. Keine automatische Codefreigabe.

## Noch nicht vergeben – Ruckeln bei Projektilkollisionen / HTML5

Priorität: Hoch. Status: Bestätigtes Symptom, Restursache offen. Ursprünglicher Befund 2fc208e: Windows/HTML5, besonders Flammen und Fehlschüsse; später auch Bomberbomben und längere Browserläufe. Optimierungen verbesserten die Situation, abschließende Performancefreigabe nicht belegt. Soll: flüssiges Spiel bei unveränderter Treffersemantik. Reproduktion: vergleichbare Windows-/HTML5-Last, Profiler, frische/längere Sitzung; Details und Messungen in [PERFORMANCE](docs/PERFORMANCE.md). Keine isolierte Kausalzuordnung aller Restspitzen.

## Noch nicht vergeben – Plattformgebundene Objekte in falscher Zeichnungstiefe

Priorität: Offen. Status: Bestätigt (Entwicklerbeobachtung 29.11.2026), konkrete Ursache teilweise im Quellcode nachvollzogen. Soll laut Entwickler: sämtliche plattformgebundenen Objekte im jeweiligen Plattform-Zeichenpass, nicht unabhängig; frei fliegende Objekte getrennt. Referenz bf81f13: game.agc GameDraw ruft PlateAndChestDrawAll vor dem separaten WalkerDrawAll auf; plate.agc PlateAndChestDrawAll enthält JumppodDrawPlate und FlarakDrawPlate. Rauch und Mündungsfeuer ebenfalls getrennte Pässe, Zuordnung/Soll für Effekte noch zu prüfen. Reproduktion: überlappende Plattformen mit Walker bzw. anderen gebundenen Objekten beobachten; hintere Objekte dürfen nicht vor vorderer Plattform erscheinen. A5c-Regression möglich, kein früherer offener Registereintrag hierzu. Minimalvorschlag: Trägerzuordnung und alle relevanten Zeichenpfade prüfen, gebundene Objekte in jeweiligen Plattformpass integrieren, freie Objekte und gewünschte Vordergrundeffekte erhalten. Keine Codekorrektur oder Freigabe behauptet.

Historische Abnahmen und Messungen: [Stand vor O2](https://github.com/ChristianEngel19820128/SonecBot/blob/62de7fd2207176092112e16970267450459e07c4/KNOWNBUGS.md).
