# SonecBot – Nächste Aufgaben

**Stand:** 28. November 2026 · **Arbeitszweig:** develop

- [ ] B03e – Lokale Gesamtabnahme 23/23, Selbsttests B03/B03e je 18/18, Replayfehler und rückläufige Ereigniszeiten laut Entwickler 0, keine Auffälligkeiten bei Performance/Neustart. Bericht bezeichnet b2e86ea; exakter lokaler SHA nach F9-HUD-Korrektur nicht separat bestätigt. CSV-Auswertung bestanden im aufgezeichneten Umfang: 217 Ereignisse, 214 Kollisionsupdates, 0 rückläufige Zeiten, 0 doppelte Ereignisschlüssel; drei Updates mit zwei geordneten Ereignissen. Nächster Schritt: angekündigter gezielter Leistungstest, danach B03e abschließen.
- [ ] B04 – Walker: Trefferzonen und Schadensmodell gemäß [PHASE_B_CONCEPT.md](docs/PHASE_B_CONCEPT.md); nächsten konkreten Implementierungsschritt fachlich vorbereiten. B03 abgeschlossen im dokumentierten Testumfang.
- [ ] Hover: Energieverbrauch und sichtbaren Jetstream während aktivem Schweben ergänzen. Entwicklerbegründung: reguläre Sprungmechanik lässt mehr Energie verfügbar. Verbrauchsrate und Emissionsparameter separat festlegen, kein vorgezogener Umbau in B03.
- [ ] Flak-Einfahrwinkel separat nach B02 prüfen/anpassen: erst einfahren, wenn Sonec deutlich unterhalb der Flak ist (Entwicklerwunsch ca. ±120°; Winkelreferenz im vorhandenen Code prüfen). Kein Bestandteil von B02.

Abnahmeevidenz und Grenzen: [TECHNICAL.md](TECHNICAL.md). Offene Fehler: [KNOWNBUGS.md](KNOWNBUGS.md).
