# SonecBot – Aktuelle Übergabe

**Stand:** 28. November 2026 · **Arbeitszweig:** develop

## Einstieg

- AGENTS.md und diese Übergabe lesen, tatsächlichen develop-HEAD prüfen.
- Entwickler entscheidet Design, übernimmt Grafik/Sound, lokale Tests und reine Parameterfeinjustierung.
- Assistent implementiert vereinbarte Pakete, prüft Quellen und pflegt betroffene Dokumentation.
- Develop ist nicht der veröffentlichte itch.io-Build.

## Aktueller Projektstand

- Real Alpha, Arbeitsblock A im vereinbarten Umfang abgeschlossen (25.11.2026); A6a Hintergrundkisten lokal AGK-bestanden (10/10, 1a3f642, 25.11.2026); Walker-Durchlässigkeit fd4c4ed anschließend zusammenfassend vom Entwickler akzeptiert (lokale SHA nicht separat bestätigt); A6b größere Rudelformation lokal AGK-bestanden (8/8, f4fd80a, 25.11.2026); Pod-/Minen-Spawnreserve 211fe09 vom Entwickler am 25.11.2026 mit Compile und Sichtprüfung zusammenfassend akzeptiert (lokale SHA nicht separat bestätigt); A5c plattformgebundene Zeichnungsreihenfolge implementiert, lokaler Teiltest 2/6 auf f77a8c3 (25.11.2026); zunächst vier Sichtpunkte mangels überlappender Plattformen offen; im A6b-Test f4fd80a bestätigt der Entwickler die korrekte Tiefendarstellung der Plattformen und ihrer Elemente zusammenfassend. A5c damit abgenommen, keine nachträglichen Einzelhaken oder gesonderte Raketen-/Wrackmatrix behauptet. A5: J1 (Jumppod und gemeinsame Sockelmechanik) lokal abgenommen, 10/10 am 25.11.2026 auf bb16236; J1a (automatischer Aufwärts-Stufenwechsel, oberer Trigger, Mini-Hop abwärts) lokal abgenommen, 9/9 am 25.11.2026 auf ddc24e8; J2 (Landmine als Attrappe) lokal abgenommen, 12/12 am 25.11.2026 auf 517763f; J3 (mechanische Flak/Flarak-Sockel) lokal abgenommen, 10/10 am 25.11.2026 nach Compile-Korrektur ec23637 (Testformular c2858e9; lokale SHA nicht separat bestätigt); J4 (universelle Rauch-Unit) funktional lokal abgenommen, 15/15 am 25.11.2026 nach Compile-Korrektur e17440a (Testformular d35a6e8; lokale SHA nicht separat bestätigt); visuelle Feinjustierung, vertikale Trägerübernahme f591fc7 und Entwicklerstand a2db24a am 25.11.2026 zusammenfassend akzeptiert. A5 einschließlich A5c und Platzierungskorrektur abgeschlossen; keine weiteren Rauchänderungen. [A5-Spezifikation](docs/JUMPPOD_SPEC.md).
- Minen, Walker, Drohne, Bomber, Flarak/Flak, Warnungen und zentrale Rewards im bisherigen Umfang umgesetzt und lokal geprüft.
- Bewegungsumstellung A–G2d einschließlich Jetstream am 25.11.2026 abgeschlossen und vom Entwickler akzeptiert.
- Gemeinsamer Kontaktresolver, Restweg, Trägerbewegung, Tiefenebenen, Fuß-/Kistenkanten, Mini-Hop, Sprung/Jetpack und Rückstoß implementiert.
- Fachliche Endfassung und Abnahme: [Bewegungsspezifikation](docs/SONEC_MOVEMENT_SPEC.md).
- Langzeitbeobachtung und weitere Parameterfeinjustierung möglich; keine separate HTML5-/Langzeitabnahme oder vollständige Randfallmatrix behauptet.
- Schadensgeometrie mit zwei Körperkreisen bleibt von mechanischer Bewegung getrennt.
- Bug-Chat: B1 (vollständiger Neustart-Reset) im geprüften Umfang abgeschlossen. B1.1 Flak/Flarak-Proto und Neustart lokal AGK-bestanden (11/11, a2ea2a8); B1.2–B1.4 MG-Salvenzähler, Plasmablitz-Ladestand und Drohnen-Zerstörungsereignis lokal AGK-bestanden (8/8, 7b9bb48), beide am 25.11.2026. Keine Auffälligkeiten in der zweiten Abnahme. Entwickler wünscht fortlaufende Langzeitbeobachtung beider Pakete bei normalen Spieltests; keine gesonderte Langzeit-/HTML5-Abnahme. Index-Recycling-Verdachtsfälle separat in [KNOWNBUGS.md](KNOWNBUGS.md).
- Energieüberschuss, Overload und Gegnergefährlichkeit im nachgelagerten Gameplay-Balancing behandeln.
- Debug-Masterschalter und Diagnosemöglichkeiten erhalten; keine beiläufigen Änderungen.
- Keine Deadline; HTML5, Deployment, Balancing und Fehleranalyse getrennt behandeln.

## Arbeitsprozess

- Paketorientierte Entwicklung und gebündelte Tests gemäß AGENTS.md sind bewährter Standard.
- Keine erneuten Freigaben innerhalb vereinbarter Pakete; neue Designentscheidungen abstimmen.
- Statische Prüfungen und lokale AGK-Evidenz unterscheiden.
- Dokumentation aktualisieren statt Testchronik anhängen; Routineberichte kompakt halten.
- Prozessretrospektive abgeschlossen: verbliebene Bewegungsphasen in einem Chat ohne Limit, Entwickler berichtet etwa doppelte Effizienz.

## Genau ein nächster Schritt

B01 und B02 (Phase B) im vereinbarten Umfang abgeschlossen. B01: 59/59 lokale Prüfpunkte, 402/402 CSV-Treffer korrekt. B02: 31/31 manuelle Prüfpunkte (B02ab 10/10 auf 0ebecb5, B02c 15/15 auf f6211a3, B02d 6/6 mit unverändertem Programm und temporärer JSON-Änderung), AGK-Selbsttest 31/31. Zwei aktive CSV-Aufzeichnungen: 670 Ereignisse, 623 Treffer rechnerisch korrekt, 47 Zerstörungen; keine Duplikate oder Sequenzlücken gemeldet. Externe Matrixänderung Massive.Kinetic 75 → 100 ohne Compile nachgewiesen, danach laut Entwickler auf 75 zurückgesetzt. Grenzen und Details in [TECHNICAL.md](TECHNICAL.md). Nächster Schritt: B03 (Explosionen und Druckwellen) anhand des Konzepts und tatsächlichen Quellcodes vorbereiten, 20 Designpunkte und Gesamtplan freigegeben; B03a begonnen (Profilgrundlage, zentrale Aufrufstelle und instanzbezogene Trefferhistorie, Entwickler meldet erfolgreiche lokale AGK-Kompilierung des vorherigen Stands ce214b3; keine Funktionstests behauptet). Lebenszyklus nun unabhängig von der Animation im zentralen Update implementiert; Entwickler bestätigt auch lokale AGK-Kompilierung von 5322ac2. Gemeinsame Kreis-/Rechteck-/Flarak-Geometrie und schräge Schadensbeschneidung implementiert (Randabtastung 2px bei verdecktem nächstem Punkt, 1px Grenzhöhe bei direktem Plattformkontakt); Lokaler Compile a91d2f0 meldet nicht erlaubten Funktionsaufruf in endfunction und nicht vorhandene min/max-Befehle; Fehler in exitfunction vermutlich Folgefehler. Quellkorrektur: Rückgabe über lokale Variable und eigene Float-Min/Max-Funktionen. Entwickler bestätigt erfolgreichen Compile 5b86da0 (auch Folgefehler nicht mehr vorhanden). Grafische Bombenbeschneidung nun mit gemeinsamem geometrischem Shader und 8px weichem Übergang auf der exponierten Seite umgesetzt; Shader-Kurztest 8a671e1 vom Entwickler am 28.11.2026 bestanden (6/6 einschließlich Compile, Start ohne Shaderfehler, mittiger/Randtreffer, weicher Übergang und unveränderte übrige Explosionen); diagonaler Schnitt laut Beobachtung nicht erkannt. Sichtbarkeit der Diagonale damit nicht separat belegt; kein bestätigter Shaderdefekt. Quellstand: zusätzliche JSON-Quellprofile, Grafik-/Soundauswahl, explizite Profilerzeugung und Debug-Datei mit F10/F11/F12 für Flächen-/Bombentest und Schutzlinien umgesetzt; Bombenkomposit-Grafik bleibt fest auf Rot/Weiß, vollständige Druckwellen-Diagnose folgt B03c/d. Compile db6e2db meldet zwei veraltete ExplosionNew-Aufrufe in jumppod.agc. Beide auf Profilparameter migriert, bisherige individuelle Schadens-/Skalenwerte und daraus abgeleiteter Standardradius erhalten. B03a/b am 28.11.2026 vom Entwickler vollständig bestanden (16/16, einschließlich Diagonale/Grafik, JSON 1 fallback 0); Formular db6e2db, nach Compile-Korrektur 12faa87, lokale SHA nicht separat bestätigt. B03c begonnen: lineare Ausbreitung, Ring, einmalige Treffer und Distanzschaden über gemeinsame Zielgeometrie; bisher nur radialer Sweep bei aktueller Zielpose, bewegte Zieltrajektorien und Spawn-Grenzfälle noch offen. Entwickler meldet erfolgreichen Compile und Grundwirkung der Druckwelle (Objekt beschädigt/zerstört, Wirkungsradius deutlich größer als Platzhaltergrafik), lokaler SHA nicht separat bestätigt; aktueller Entwickler-HEAD 704200c enthält eigene Objektgrafiken. Bewegte Kreis-/Rechteckziele jetzt anhand von Start-/Endpose und synchron interpolierter Ringbewegung geprüft (2px adaptive Unterteilung, linearisierte Kontaktintervalle); neue Ziel-ID ohne Startpose nur am aktuellen Ring geprüft. Entwickler bestätigt Compile der Bewegungserweiterung c377ec1 (lokale SHA nicht separat bestätigt) und liefert Wave-Grafiken unter gfx/explosions/wave/wave001.png ff. Eigenständiger Grafiktyp 5 lädt fortlaufende Frames bis zur ersten Lücke, Originalfarben, automatische Skalierung auf maximalen Radius und Standarddauer entsprechend Wirkungsdauer; Grafikbestand und sichtbare Deckung noch nicht verifiziert. Flarak-Kompositbewegung noch offen. Nächster Schritt: Flarak-Bewegung und B03d-Diagnose/Selbsttests ergänzen; neuer Stand ungeprüft. Flak-Einfahrwinkel bleibt separat in TODO. Keine späteren B-Pakete vorgezogen.

## Referenzen

- [TODO.md](TODO.md): unmittelbar anstehende Arbeit.
- [REAL_ALPHA_ROADMAP.md](REAL_ALPHA_ROADMAP.md): Releaseumfang.
- [KNOWNBUGS.md](KNOWNBUGS.md): offene Fehler.
- [BACKLOG.md](BACKLOG.md): Ideen.
- [PROJECT.md](PROJECT.md), [TECHNICAL.md](TECHNICAL.md): Fachreferenzen.
- Historische Übergabe und Bewegungsprotokolle: Git-Stand 0ba2ee8c665325f25a9e7da38a86c9ca49cb7e5a.
