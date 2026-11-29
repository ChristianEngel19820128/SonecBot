# SonecBot – Nächste Aufgaben

**Stand:** 28. November 2026 · **Arbeitszweig:** develop

- [ ] B03e – Performance-Nachbesserung: 23/23 ursprüngliche Funktionschecks, 36/36 Selbsttests und 217 CSV-Ereignisse; späterer Entwickler-Leistungstest Windows/HTML5 nicht bestanden (starkes Ruckeln insbesondere Flammen/Fehlschüsse). Erster Optimierungsschritt: konservative Sweep-Broadphase und phasenweiser HUD-Profiler, 6 zusätzliche Selbsttests. Compile 503a0a5 und F9 18/18 + 24/24 bestätigt; Windows-Flammenwerfer deutlich besser, HTML5 keine erkennbare Verbesserung. HUD-Screenshot 3357 Samples, pose 0.06/1, events 0.11/3, flame 0.26/9, flak 0.10/19 ms avg/max. Direkte Kreis-Kompositprüfung für Flammen ohne räumliches Raster ergänzt, 12 neue Selbsttests. Screenshot nach e0e7925: B03 18/18, B03e 36/36, 15204 Samples, pose 0.06/1, events 0.11/4, flame 0.19/8, flak 0.04/3 ms avg/max; Plattform nicht separat angegeben. Lesende Flammen-Trefferintervall-Vorprüfung an allen acht Körperzielpfaden ergänzt, 8 Tests. Nächster Schritt: Compile, F9 (18/18 und 44/44), Vergleichstest Windows/HTML5; anschließend Positionscache-/Ereignisoptimierung. B04 wartet.
- [ ] B04 – Walker: Trefferzonen und Schadensmodell gemäß [PHASE_B_CONCEPT.md](docs/PHASE_B_CONCEPT.md); nächsten konkreten Implementierungsschritt fachlich vorbereiten. B03 abgeschlossen im dokumentierten Testumfang.
- [ ] Hover: Energieverbrauch und sichtbaren Jetstream während aktivem Schweben ergänzen. Entwicklerbegründung: reguläre Sprungmechanik lässt mehr Energie verfügbar. Verbrauchsrate und Emissionsparameter separat festlegen, kein vorgezogener Umbau in B03.
- [ ] Flak-Einfahrwinkel separat nach B02 prüfen/anpassen: erst einfahren, wenn Sonec deutlich unterhalb der Flak ist (Entwicklerwunsch ca. ±120°; Winkelreferenz im vorhandenen Code prüfen). Kein Bestandteil von B02.

Abnahmeevidenz und Grenzen: [TECHNICAL.md](TECHNICAL.md). Offene Fehler: [KNOWNBUGS.md](KNOWNBUGS.md).
