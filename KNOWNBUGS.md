# SonecBot – Offene Fehler und Fehlerverdachte

Stand: 26.11.2026 · develop. Regeln: [AGENTS.md](AGENTS.md).
Vor automatisierten Prüfungen auf Dubletten prüfen. Keine automatische Codefreigabe. Behobene oder widerlegte Einträge nach Nachweis entfernen; Historie in Git. IDs erst nach geprüfter Zuordnung vergeben.

## Aktueller Stand

## Noch nicht vergeben – Ruckeln bei Projektilkollisionen

Priorität: Hoch. Status: Bestätigt (Symptom), Ursache noch vermutet. Entwickler meldet starkes Ruckeln in HTML5 und Ruckeln unter Windows, besonders Flammenwerfer und offenbar ohne Treffer; frühere Performancefreigabe zurückgezogen. Referenz: develop 2fc208e (exakter Export-SHA offen). Soll: flüssige Kollisionsprüfung ohne Verlust des Durchtunnelschutzes. Quellverdacht: collision.agc CollisionFlarakEntry, flarak.agc FlarakAreaHits (verschachtelte Raster-/Zeitabtastung), wiederholte Kandidatensuche. Reproduktion: Flammenwerfer in Luft, nahe Flak/Flarak mit Fehlschüssen und Treffern, Windows/HTML5 vergleichen. Broadphase 503a0a5: Compile/Selbsttests bestanden, Windows deutlich besser, HTML5 nicht. Flammen-Kreisprüfung gegen unveränderte Flak-Kompositformen ohne räumliches Raster umgesetzt; Screenshot danach 36/36 B03e, Flak-Profiler 0.04/3 ms gegenüber 0.10/19 ms (unstandardisiert, Plattform nicht angegeben). Lesende Trefferintervall-Vorprüfung für Flammen-Körperkontakte ergänzt, neuer Laufzeittest offen. Ressourcen-/Browserauslastung als mögliche zusätzliche Ursache, nicht belegt. Keine Dublette im Register. B03e bleibt offen.

## Frühere Abnahmen

 Granaten-Abfangkorrektur 52a31b1 lokal 6/6 bestanden; Nachweis in TECHNICAL.md und Git. Letzte präventive Recycling-Korrektur lokal AGK-bestanden (6/6 auf 985bde4, 26.11.2026); Nachweis in TECHNICAL.md und Git. Keine Aussage über Fehlerfreiheit des gesamten Spiels oder vollständige Langzeit-/HTML5-Abdeckung. Neue konkrete Befunde bei Bedarf nach obigen Regeln aufnehmen.

Zwischenstand ba0b0e9: Windows-Screenshot 44/44 B03e, Flak-Maximum 2 ms, allgemeine subjektive Verbesserung; vollständige Flüssigkeit noch nicht bestätigt. Positionscache-Optimierung umgesetzt; Laufzeittest offen. HTML5 erst nach Windows-Abnahme.

Zwischenstand 683003e: 52/52 B03e, Windows-Ereignisphase Spitze 14 ms, Flak 2 ms. Selektives Replay und konservative Kandidatenwiederverwendung umgesetzt; Leistung und Regression offen.

Zwischenstand 45afa73: B03e 64/64, Ereignisphase 0.09/4 ms, Flak 0.04/2 ms im Windows-Screenshot. CPU laut Entwickler ca. unter 3–4 %. Windows-Flüssigkeit noch nicht explizit bestätigt; Fehler bleibt offen.

Nachtest 29.11.: Windows nur geringfügige Rest-Ruckler; HTML5 sehr deutliche Verbesserung, besonders Flammenwerfer. Historische allgemeine HTML5-Performance und 75-Hz-Beobachtung (M1, TECHNICAL.md Abschnitt 6) können auf weitere Ursachen hinweisen, nicht als neue B03e-Regression belegt. Restproblem offen, weitere Kollisionsänderung erst bei Messbefund; Game-Loop-Diagnose vorgeschlagen.

Weitere konkrete Ursache gefunden: zwei alte CSV-Diagnosen automatisch aktiv (Edge je Update, Explosionsmessung Windows je Explosion). Freigegebene Korrektur: zentral Windows-only und opt-in, Browser-Sperre vor Datenaufbereitung/I/O; Laufzeitnachweis offen. Zusammenhang mit Rucklern nicht quantifiziert.

Nachtest 66b42c8: 82/82 Selbsttests, Windows-HUD CSV-Flags 0, Flammen-/Flak-Spitzen 2/1 ms. HTML5 Rest-Ruckler; lokaler VSync-aus/Rate-75-Versuch laut Entwickler nur 45 FPS, VSync reaktiviert. Ursache nicht isoliert; Game-Loop-Profilierung empfohlen. CSV-Dateizeitstempel/HTML5-BLOCKED-Anzeige noch nicht separat bestätigt.

Game-Loop-Nachtest 048c6c5: Windows laut Entwickler flüssig (2837 Intervalle, max 19 ms), HTML5 lokal phasenweise Ruckler (1255 Intervalle, max 90 ms, sim im längsten Intervall 74 ms). HTML5 CSV BLOCKED bestätigt. Rendering ebenfalls deutlich teurer; Ursachen noch nicht isoliert. Weitere Teilphasen-/Renderlayer-Diagnose vorgeschlagen, keine Codeänderung.

HTML5-Nachtest 317b7dd: Ruckler bei Granaten laut Entwickler auch ohne Dekoration. 2508 Intervalle, max 57 ms; längste Simulation 48 ms, davon world 37 ms. Keine zeitlich korrelierte Granatenmessung, Ursache offen. Rundenreset der Profiler-/A/B-Statistik erschwert Langzeittest; weitere Diagnose vorgeschlagen.

HTML5-Nachtests auf dem rundenübergreifenden Profiler (Entwicklerscreenshots 29.11.2026, Basis bd8b632, lokale Export-SHA nicht separat bestätigt): 3 Runden/6800 Intervalle, frame 19.63/134 ms avg/max, >20/34/50 ms 1898/100/18, sim 8.54/119, draw 7.83/25; weapon hits 1.00/105/105, grenade scan 0.17/85/51, replay 0.04/50/50, blast process 0.62/32/0, blast flak 0.34/32/0 ms avg/max/worst. Ohne eigene Schüsse, Gegner aktiv: 2 Runden/5464 Intervalle, frame 17.64/79 ms, >20/34/50 ms 359/38/9, sim 7.11/69, draw 7.45/30; weapon hits 0.58/7/3, explosions 0.52/56/56, blast flak 0.21/54/54. Alle Renderlayer und Culling an, CSV BLOCKED. Entwickler meldet CPU-Lüfter ab ersten Plattformen/Gegnern und Ruckler durch Bomberbomben. Detail-Worst bezieht sich auf längstes Loop-Intervall, nicht allgemein Sim-Worst. Teilpfade nicht addieren. Ungleich lange, nicht standardisierte Spielsitzungen; keine isolierte Kausalzuordnung einzelner Rasterpfade.

Freigegebenes erstes Optimierungspaket: vorberechnete Punktgeometrie pro Zielpose (Schaft, Werfer, Flak-Halbkreis) für Granatenraster, FlarakAreaHits (Plasma/Explosionen) und Druckwellenradius; bisheriges 2px-Raster, zeitliche Abtastung, Kontaktreihenfolge und Referenz FlarakPointHits erhalten. Lesende ExplosionHitEligible-Prüfung vor Flak-Geometrie, tatsächliche Trefferannahme und Trace unverändert. Bei beschränkten Bomben nur geometrisch gültige Punkte auf Explosions-/Plattformschutz prüfen. Drei zusätzliche Selbsttests: Punktvergleich beide Varianten über Posen und Trefferberechtigung inkl. Wiederholungsgrenze, Wave und unveränderter Historie. Soll 18/18 + 67/67. Replay und Rendering unverändert. Fehler bleibt bis Leistungsnachweis offen.

Nachtest bf81f13 am 29.11.2026: Entwickler bestätigt AGK-Compile, reduzierte Granaten- und Bomberbombenruckler, keine auffällige Treffergeometrie; Screenshot B03 18/18 und B03e 67/67 (85/85). HTML5-Screenshot, 2 Runden/7165 Intervalle, frame 18.22/76 ms avg/max, >20/34/50 ms 1012/36/11; sim 7.39/66, draw 7.85/23, cloud 1.14/4/1, world 2.13/53/2, platform/AI 0.81/4/2, mech 1.45/5/2, weapon hits 0.62/57/57, explosions 0.37/35/0; tower/platform 0.24/52/0, energy 1.51/4/1, grenade scan 0.09/56/56, replay 0.01/12/0, blast process 0.36/35/0, blast flak 0.09/34/0 ms avg/max/worst. Alle Renderlayer/Culling an, Wolken active/draw/skip 38/24/15, CSV BLOCKED. Maxima gegenüber vorherigen Sitzungen reduziert, aber nicht standardisiert; tower/platform-Spitze liegt nicht im längsten Intervall. Lüfter weiterhin stark, keine CPU/GPU-Auslastungsmessung. Performanceabnahme insgesamt offen.

## Noch nicht vergeben – Plattformgebundene Objekte in falscher Zeichnungstiefe

Priorität: Offen. Status: Bestätigt (Entwicklerbeobachtung 29.11.2026), konkrete Ursache teilweise im Quellcode nachvollzogen. Soll laut Entwickler: sämtliche plattformgebundenen Objekte im jeweiligen Plattform-Zeichenpass, nicht unabhängig; frei fliegende Objekte getrennt. Referenz bf81f13: game.agc GameDraw ruft PlateAndChestDrawAll vor dem separaten WalkerDrawAll auf; plate.agc PlateAndChestDrawAll enthält JumppodDrawPlate und FlarakDrawPlate. Rauch und Mündungsfeuer ebenfalls getrennte Pässe, Zuordnung/Soll für Effekte noch zu prüfen. Reproduktion: überlappende Plattformen mit Walker bzw. anderen gebundenen Objekten beobachten; hintere Objekte dürfen nicht vor vorderer Plattform erscheinen. A5c-Regression möglich, kein früherer offener Registereintrag hierzu. Minimalvorschlag: Trägerzuordnung und alle relevanten Zeichenpfade prüfen, gebundene Objekte in jeweiligen Plattformpass integrieren, freie Objekte und gewünschte Vordergrundeffekte erhalten. Keine Codekorrektur oder Freigabe behauptet.
