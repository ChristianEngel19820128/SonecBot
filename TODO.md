# SonecBot – Nächste Aufgaben

**Stand:** 28. November 2026 · **Arbeitszweig:** develop

- [ ] B03 – Explosionen und Druckwellen gemäß [PHASE_B_CONCEPT.md](docs/PHASE_B_CONCEPT.md): Gesamtplan freigegeben; B03a begonnen (Profilgrundlage, zentrale Aufrufstelle und instanzbezogene Trefferhistorie). Lebenszyklus implementiert, vorheriger Stand ce214b3 vom Entwickler erfolgreich kompiliert; auch 5322ac2 erfolgreich kompiliert. Gemeinsame Schadensgeometrie und schräge Schutzgrenzen umgesetzt, Compile a91d2f0 fehlgeschlagen; AGK-Syntaxkorrektur für Rückgabewert und min/max umgesetzt. Compile 5b86da0 vom Entwickler bestätigt; grafischer Bomben-Shader umgesetzt. Shader-Kurztest 8a671e1 lokal bestanden (6/6, 28.11.2026); diagonaler Schnitt nicht erkannt. Zusätzliche JSON-Quellprofile und Debug-Geometrie/Auslöser implementiert. Compile db6e2db fehlgeschlagen (zwei veraltete ExplosionNew-Aufrufe in jumppod.agc); Signatur korrigiert. B03a/b lokal 16/16 bestanden am 28.11.2026 (Formular db6e2db, nach Korrektur 12faa87). B03c begonnen: lineare Ringausbreitung und Distanzschaden; Nächster Schritt: Bewegungskontakte und Spawn-Grenzfälle ergänzen, B03d-Diagnose/Selbsttests vorbereiten.
- [ ] Flak-Einfahrwinkel separat nach B02 prüfen/anpassen: erst einfahren, wenn Sonec deutlich unterhalb der Flak ist (Entwicklerwunsch ca. ±120°; Winkelreferenz im vorhandenen Code prüfen). Kein Bestandteil von B02.

Abnahmeevidenz und Grenzen: [TECHNICAL.md](TECHNICAL.md). Offene Fehler: [KNOWNBUGS.md](KNOWNBUGS.md).
