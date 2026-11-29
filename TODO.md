# SonecBot – Nächste Aufgaben

**Stand:** 28. November 2026 · **Arbeitszweig:** develop

- [ ] B03e – Performance-Nachbesserung: 23/23 ursprüngliche Funktionschecks, 36/36 Selbsttests und 217 CSV-Ereignisse; späterer Entwickler-Leistungstest Windows/HTML5 nicht bestanden (starkes Ruckeln insbesondere Flammen/Fehlschüsse). Erster Optimierungsschritt: konservative Sweep-Broadphase und phasenweiser HUD-Profiler, 6 zusätzliche Selbsttests. Nächster Schritt: lokaler Compile, F9 (18/18 und 24/24), F10-Profiler mit vergleichbaren Flammen-Szenarien. Danach mathematische Flak-Kompositprüfung ohne Raster, Trefferintervall-/Cache-/Ereignisoptimierung nach Messung. B04 wartet.
- [ ] B04 – Walker: Trefferzonen und Schadensmodell gemäß [PHASE_B_CONCEPT.md](docs/PHASE_B_CONCEPT.md); nächsten konkreten Implementierungsschritt fachlich vorbereiten. B03 abgeschlossen im dokumentierten Testumfang.
- [ ] Hover: Energieverbrauch und sichtbaren Jetstream während aktivem Schweben ergänzen. Entwicklerbegründung: reguläre Sprungmechanik lässt mehr Energie verfügbar. Verbrauchsrate und Emissionsparameter separat festlegen, kein vorgezogener Umbau in B03.
- [ ] Flak-Einfahrwinkel separat nach B02 prüfen/anpassen: erst einfahren, wenn Sonec deutlich unterhalb der Flak ist (Entwicklerwunsch ca. ±120°; Winkelreferenz im vorhandenen Code prüfen). Kein Bestandteil von B02.

Abnahmeevidenz und Grenzen: [TECHNICAL.md](TECHNICAL.md). Offene Fehler: [KNOWNBUGS.md](KNOWNBUGS.md).
