# SonecBot – Nächste Aufgaben

**Stand:** 28. November 2026 · **Arbeitszweig:** develop

- [ ] B03e – Kontinuierliche Projektilkontakte zentralisieren: erster Schritt bewegte Minen (MG/Granate), Kontaktposition bei Kreiszielen und Granaten-Abfangpfaden umgesetzt; MG/Bomberbomben-Abfangposition interpoliert. Compile d467042 bestätigt. MG/Flamme/Plasma-Abfangpositionen für Raketen und Bomben interpoliert. Compile f7aafb8 bestätigt. Bewegte Rechtecke (Orb, Kiste, Plattform, Walker-Turm, Drohne, Bomber, beide Jumppod-Rechtecke) mit zentralem zeitlichem Sweep und Granaten-Oberflächenkontakt umgesetzt. Compile 301d954 bestätigt. Flarak-/Flak-Komposit für MG/Granate über zeitlich interpolierte Position, Winkel, Ausfahrframe und Rise-Zeit zentralisiert; numerische Abtastung. Compile bdbff7f bestätigt. Flammen-Zielbewegung für bestehende Ziele zentralisiert, runde Rechteckkontakte über stückweise quadratische Distanzprüfung, Bomber behält bisherige rechteckige Erweiterung; Cull nach letztem Flammentreffer. Nächster Schritt: lokaler Compile; danach globale Kollisionsreihenfolge.
- [ ] B04 – Walker: Trefferzonen und Schadensmodell gemäß [PHASE_B_CONCEPT.md](docs/PHASE_B_CONCEPT.md); nächsten konkreten Implementierungsschritt fachlich vorbereiten. B03 abgeschlossen im dokumentierten Testumfang.
- [ ] Hover: Energieverbrauch und sichtbaren Jetstream während aktivem Schweben ergänzen. Entwicklerbegründung: reguläre Sprungmechanik lässt mehr Energie verfügbar. Verbrauchsrate und Emissionsparameter separat festlegen, kein vorgezogener Umbau in B03.
- [ ] Flak-Einfahrwinkel separat nach B02 prüfen/anpassen: erst einfahren, wenn Sonec deutlich unterhalb der Flak ist (Entwicklerwunsch ca. ±120°; Winkelreferenz im vorhandenen Code prüfen). Kein Bestandteil von B02.

Abnahmeevidenz und Grenzen: [TECHNICAL.md](TECHNICAL.md). Offene Fehler: [KNOWNBUGS.md](KNOWNBUGS.md).
