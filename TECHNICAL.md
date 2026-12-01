# SonecBot – Technische Dokumentation

**Dokumentstatus:** Technische Referenz mit eingeordneten historischen Testnotizen  
**Stand:** 20. November 2026  
**Branch:** `develop`  
**Historische lokal akzeptierte Walker-Code-Referenz:** [`18f92a965810763b552bd96649607c112f966238`](https://github.com/ChristianEngel19820128/SonecBot/commit/18f92a965810763b552bd96649607c112f966238)  
**Status:** **Alpha-Walker abgeschlossen; HTML5-Pre-Alpha im itch.io-Draft eingebettet und laut Entwickler erfolgreich smoke-getestet.**

> Aktueller Wiedereinstieg: [HANDOFF.md](HANDOFF.md); Releaseplanung: [REAL_ALPHA_ROADMAP.md](REAL_ALPHA_ROADMAP.md). Dieses Dokument enthält technische Referenzwerte und ausdrücklich datierte historische Notizen. Nur aufgabenrelevante Abschnitte lesen. Historische „Test offen“-/„nächster Schritt“-Angaben sind keine aktuellen Arbeitsaufträge. Ältere Stände bleiben in Git nachvollziehbar.

## 1. Abschluss und Evidenz

Der Entwickler bestätigt nach dem letzten 3-px-Turmrückstoß: **„test bestanden. funktioniert alles wie erwartet.“** Die Aufgabe Alpha-Walker ist ausdrücklich abgeschlossen. Grafikproportionen/Animationen, Gesamtgefühl und Beinbewegung wurden lokal positiv bis optimal bewertet. Referenzvideo ca. 10.18 s, 1342×698, nominell 33 FPS Aufnahme; anhand extrahierter Frames optisch beurteilt.

Der Assistent hat Quellcode statisch geprüft, geometrische Modelle berechnet und einzelne tatsächliche AGK-Funktionskörper in eine Prüfumgebung übersetzt. **Kein eigener AGK-Compile/-Lauf, kein HTML5-/Browserlauf und keine Veröffentlichung.** Abschlusstest des Entwicklers ist nicht mit einer lückenlosen Plattform-/Randfallregression gleichzusetzen. Für den Release keine neue Walker-/IK-Politur ohne konkreten Auftrag oder nachgewiesenen Blocker.

## 2. Architektur und Hauptschleife

Aktiver AGK-Code: `source/sonec/`; historische BlitzBasic-Quellen: `source/legacy/` (nicht bearbeiten).

| Datei | Zuständigkeit |
| --- | --- |
| main.agc | Einstieg, Fenster/virtuelle Auflösung, Sync, Intro/Spiel/Pause, Windowsdiagnosen |
| game.agc | Prototypen/Pools, Initialisierung, Eingabe, Update und Draw-Reihenfolge |
| def_game.agc | Gemeinsame Typen, Objekt-/Sprite-/Kollisionsdaten, Walker-/Flash-Zusatzfelder |
| sonec.agc | Spielfigur, Waffen, Ressourcen, Bewegung und objektspezifische Kollision |
| walker.agc | Alpha-Walker: Spawn, Bewegung/IK, Ziel-/Salvenlogik, Pose, Rückstoß, Darstellung |
| controls.agc / def_joypad.agc | Eingabehelfer und Joystick-Auswahl |
| timer.agc | Eigene Zeit-/Timerhilfen; nicht mit AGK-Physik gleichsetzen |
| physics.agc / collision.agc | Gemeinsame ballistische Zeitintegration und geometrische Sweep-Verfahren; getrennt von Waffenreaktionen |
| weaponcollision.agc | Gemeinsame quellen- und ebenenbezogene Freigabe direkter Waffentreffer |
| sprite.agc | Geteilte Protosprites, SpriteData/Offsets und Zeichenpfad |
| plate.agc / chest.agc / orb.agc / mine.agc | Plattformen, Kisten, Orbs und Minen |
| bullet.agc / flame.agc / explosion.agc | Projektile, Flammen und Explosionsschaden |
| flash.agc | Gemeinsamer Mündungs-/Effektpool, Lebenszyklus und Zuordnung |
| shield.agc / energie.agc / inenergie.agc / gui.agc | Schild, Ressourcen, Energieaufnahme, HUD |
| world.agc / background.agc / tower.agc / cloud.agc | Welt, Hintergrund, Hochhäuser und Wolken |
| intro.agc / sound.agc | Intro/Menü und Sound |

Virtuelle Auflösung aktuell **900×450**, Windows-Fenster 1350×675. main.agc führt eine pausierbare virtuelle Zeit CurrentNow getrennt von der realen Millisekundenzeit. Während aktiver Pause werden Spielupdate/-eingabe ausgesetzt, Darstellung bleibt erhalten. GameInit setzt Pause/Lost zurück und initialisiert die Spielobjektpools. Tod und mehrfacher Neustart wurden vom Entwickler im lokalen HTML5-Browser bestätigt; Neustart auch im Draft-Embed. Langzeit-/Geräteabdeckung und exakter Export-SHA sind damit nicht vollständig belegt.

Objektverwaltung und Kollisionen bestehen weitgehend aus eigenen Strukturen/Pools und Kreis-/AABB-Hilfen. Keine pauschale Umstellung auf native Sprite-Physik beschlossen. Einzelne Sonec-Bewegungs-/Ereignispfade können noch bildratenabhängig sein; keine globale Zeit-/Physikänderung vor Veröffentlichung ohne konkreten Befund.


## Sonec-Treffergeometrie: verbindlicher Wiederverwendungsweg (S1–S4)

**Für neue gegnerische Angriffe keine eigene Sonec-Mittelpunkt-/Radius-Hitbox nachbauen.** Stattdessen die zentralen Funktionen in `source/sonec/sonec.agc` verwenden:

- `SonecHitCircleRadius(Sonec)`: gemeinsamer Radius der zwei Körperkreise, berücksichtigt Ducken.
- `SonecHitCircleY(Sonec,0)` und `SonecHitCircleY(Sonec,1)`: Y-Mittelpunkte der beiden Kreise; X-Mittelpunkt ist `Sonec.ObjectData.Position.x`.
- Bei neuen Schadensquellen **beide** Kreise prüfen und die Schadensauslösung pro Quelle/Ereignis zusammenfassen; ein Treffer beider Kreise darf nicht doppelt schaden. Für bewegte schnelle Projektile die Bewegungsstrecke (Sweep) berücksichtigen, nicht nur die Endposition.
- `drone.agc` / `DroneLaserDetectHit` verwendet seit S5 dieselbe Geometrie; die horizontale Laser-Sweep-Prüfung (einschließlich Sprite-Länge), die Einmal-Trefferbehandlung und die Schildlogik bleiben bestehen. **S5 vom Entwickler lokal 7/7 bestanden (22.11.2026).**
- Den Quellradius und die jeweilige Treffersemantik bewusst beibehalten: `bullet.agc` prüft Sweep, `bomber.agc` Bomben-Sweep mit Bombenradius, `mine.agc` Kreisüberlappung mit Minenradius; `explosion.agc` prüft die beiden Kreismittelpunkte gegen den Explosionsradius **ohne Addition des Sonec-Kreisradius**.
- Bei Explosionen `ExplosionDamageAllowed` **zusätzlich** aufrufen: Der Plattformschutz wird derzeit absichtlich mit `Sonec.ObjectData.Position` (bisherigem Körperzentrum) bewertet, damit der obere Kreis die Abschirmung nicht umgeht. Nicht ohne separaten Auftrag und gezielten Plattformtest ändern.
- Schild, Schadenstakt, Trefferfeedback, Rewards und Explosionserzeugung sind eigene Abläufe; nicht bei einer neuen Kollisionsquelle stillschweigend verändern. Die Taste-3-Kreisfärbung ist aktuell nur für Gegnergeschosse angeschlossen, nicht automatisch für Bomben/Minen/Explosionen.

**Evidenz:** Entwickler hat S1/S1b, S2 (7/7), S3 (7/7) und S4 (8/8) lokal bestanden gemeldet, einschließlich Plattformabschirmung direkt darunter und Treffer außerhalb der Plattformkanten. Kein eigener AGK-Compile durch den Assistenten. Bei neuen Gegnern oder Schadensarten diese Schnittstellen zuerst prüfen und die neuen Trefferfälle lokal testen.

### Sonec-Bewegung: abgeschlossene Architektur (25.11.2026)

- Verbindliche Regeln, Parameterzuständigkeit und Abnahme: [Bewegungsspezifikation](docs/SONEC_MOVEMENT_SPEC.md). Mechanische Kollisionsgeometrie von Schadensgeometrie getrennt.
- `SonecCollidePlate` koordiniert den gemeinsamen relativen Sweep/Resolver; `SonecResolveContact` behandelt frühesten Kontakt und verbleibenden Weg. `SonecPrepareSupportPath` nutzt tatsächliche Trägertranslation; `SonecReleaseSupportMotion` und `SonecSetGroundContact` übernehmen bzw. transformieren Geschwindigkeit einmalig.
- `LinkedPlateIndex` ist Tiefenebene, nicht Support; horizontales Verlassen löst Zuordnung, Landung übernimmt neue Ebene. Lokale dynamische Durchflugfreigabe statt globaler höchster Kiste.
- Direkte Seitenfront und Luft-Eckkreise, Fußlandung, Kisten-Support-Exit und Mini-Hop gemeinsam auflösen. Bewegungsparameter zentral in sonec.agc; aktuelle Werte dort prüfen.
- Temporäre CSV-Diagnose nur unter Debug-Schaltern; Messmethode vor Schlussfolgerungen prüfen. Historische technische Details im [vorherigen Stand](https://github.com/ChristianEngel19820128/SonecBot/blob/0ba2ee8c665325f25a9e7da38a86c9ca49cb7e5a/TECHNICAL.md).

## Flak/Flarak – Proto-Ressourcen und Rundenreset (B1.1, 25.11.2026)

- `TProtoFlarak` hält fünf gemeinsame Sprite-Ressourcen (Basis, Launcher, Flak, Rakete, Warnanzeige), geladen in `GameCreate` über `FlarakProtoLoad`. Instanzen speichern Zustand statt Sprite-IDs. Draw setzt instanzbezogene Position, Winkel, Frame und Farben; Debug-Pivots werden aus Instanzpose berechnet. Kein Create/Delete pro Spawn; Debug-Ressourcen weiterhin separat.
- `FlarakFirstFree` und wiederverwertbare Slots: kein Remove/Umsortieren während einer Runde; Wiederverwendung nur bei deaktivierter Stellung und zwei inaktiven Raketen. `FlarakInit` leert Liste und setzt FirstFree auf 0 in GameInit; Prototypen bleiben geladen. Sockel-Slotzuordnung, Treffergeometrie und freie Raketen bleiben erhalten.
- **Lokaler AGK-Compile und Entwicklertest bestanden (11/11, a2ea2a8, 25.11.2026):** beide Varianten, Animation/Ausrichtung/Schüsse, mehrere Stellungen, isolierte Treffer-/Wrackfarben, Sockel/Plattformbindung/Zeichenreihenfolge, Raketen/Jetstreams, freie Raketen nach Trägerabgang, Debug-Hitboxen, Neustart mit aktiven Raketen und wiederholte Neustarts ohne alte Explosionen oder sonstige Effekte. Keine offenen Einzelpunkte. Der ursprüngliche Flarak-Neustartfehler gilt im geprüften Umfang als behoben; die frühere genaue Quelle kleiner Explosionen wurde nicht separat isoliert.
- Entwickler wünscht weitere Langzeitbeobachtung bei laufenden Spieltests. Keine gesonderte Langzeitmessung, Ressourcenmessung oder HTML5-Abnahme behauptet. Die beiden Index-Recycling-Verdachtsfälle wurden anschließend präventiv korrigiert und lokal abgenommen (siehe unten).

## Vollständiger Rundenreset – Abschluss B1.2–B1.4 (25.11.2026)

- `SonecInit` initialisiert `MGun.FireBurst` und `PlasmaBlitzGun.Upload` mit 0. `GameInit` verwirft `DroneDeathEffectPending` und setzt `DroneDeathPosition` auf (0,0). Normale Waffen-, Drohnen-Zerstörungs- und Belohnungspfade unverändert.
- **Lokaler AGK-Compile und Entwicklertest bestanden (8/8, 7b9bb48, 25.11.2026):** MG einschließlich aufgewerteter Mehrfachsalve, keine ausstehende Salve nach Neustart, Plasmablitz lädt/feuert korrekt, keine Übernahme einer Teilaufladung, Drohnenverhalten, Explosion und Belohnung bei Zerstörung, keine alten Drohneneffekte/Belohnungen nach Neustart. Keine offenen Einzelpunkte, keine Auffälligkeiten gemeldet. Die präventive Drohnen-Reset-Lücke war zuvor nicht als Laufzeitfehler nachgewiesen; kein gezielt erzwungenes Pending-Ereignis behauptet.
- B1 insgesamt im geprüften Umfang abgeschlossen (19/19 gemeldete Testpunkte über beide Pakete). Entwickler wünscht Langzeitbeobachtung beider Pakete in regulären Spieltests. Keine gesonderte Langzeit-/HTML5-Abnahme oder vollständige Randfallabdeckung behauptet. Offene unabhängige Verdachtsfälle siehe KNOWNBUGS.md.

## Flammenwerfer – Partikelbewegung B2.1 (25.11.2026)

- Beim Abschuss normiert SonecFlameGunInput die Eigenbewegung und nur bei Bodenkontakt die zusätzliche Trägerbewegung auf die gemeinsame Timer-Zeitbasis (10 ms / Range 10); letzter Sonec-MoveTimer.CalcRange, Fallback Range. FlameNew übernimmt die resultierende Weltgeschwindigkeit einmalig zusätzlich zur unveränderten Schussgeschwindigkeit 1. Bereits erzeugte Partikel bleiben unabhängig.
- FlameMove bremst beide Achsen zeitabhängig mit bisheriger Bremsstärke 0.01 je 60-Hz-Referenzschritt, integriert den Weg bis zum Stillstand ohne Richtungsumkehr. Keine zusätzliche Schwerkraft. Feuerrate, Lebensdauer, Partikelgröße, Grafik, Energieverbrauch, Schaden, Kollision und Sonec-Bewegungsresolver unverändert.
- **Lokaler AGK-Compile und Entwicklertest bestanden (12/12, 1bed93b, 25.11.2026):** horizontal links/rechts im Stand, Vorwärts-/Rückwärtslaufen, horizontal/vertikal bewegte Plattformen, zusammenhängender leicht gekrümmter Strahl bei Aufstieg/Fall, horizontaler Flug, unabhängige ältere Partikel bei Richtungswechsel, keine auffälligen Lücken oder ungewollt starken diagonalen Bahnen. Keine offenen Einzelpunkte. Entwickler bewertet die Bewegung als berechenbar und fair und wünscht keine weiteren Bewegungsänderungen. Screenshot anschließend im Chat vorgelegt: gekrümmte Flammenbahn nachvollziehbar; Entwickler betont, dass die Bewegung im Spiel besser wirkt als das Standbild.
- Bewegungsfehler damit im geprüften Umfang behoben. Keine separate Framerate-/HTML5-/Langzeitmessung behauptet. Kollision und Deckung anschließend separat in B2.2/B2.3 bearbeitet und abgenommen (siehe unten).

## Flammenwerfer – Durchdringung und zeitabhängige Treffer B2.2/B2.3 (25.11.2026)

- Entwicklerentscheidung: Flammen durchdringen Objekte; keine Beschneidung oder Partikellöschung bei aktiven Treffern. Lebensdauer/Weltgrenzen und abgenommene Partikelbewegung bestimmen den Flug. Bestehende Treffergeometrien und Unverwundbarkeit geschlossener Flak/Flarak-Silos bleiben erhalten.
- Schaden 5 je Partikel und Ziel bei Erstkontakt, danach frühestens nach FLAME_DAMAGE_INTERVAL_MS = 100 ms virtueller Spielzeit bei weiterer Überlappung; keine Nachholtreffer. Individuelle FlameTargetId bei Zielerzeugung trennt neue Instanzen auch bei wiederverwendeten Slots und beide Minenlisten. HitList wird bei jeder Partikelerzeugung geleert; Flammenliste und Zielserial werden bei Rundenreset zurückgesetzt. Raketen und Bomben weiterhin sofort abfangbar, ohne Partikelverbrauch. Nicht aufgerufener Selbstschadenspfad FlameCollide und bestehende Explosions-Cooldowns unverändert.
- **Lokaler AGK-Compile und Entwicklertest bestanden (13/13, 7c44b93, 25.11.2026):** Bewegung/Strahlform unverändert, Kisten durchdrungen, mehrere Ziele hintereinander beschädigt, Orbs und beide fliegenden Minenarten, Walker-Turm, Drohne, Bomber, ausgefahrene Flak/Flarak, Jumppods und Plattform-Landminen beschädigbar; geschlossene Silos geschützt; Raketen/Bomben abgefangen; länger anhaltender Schaden plausibel; Neustart ohne Altpartikel oder Trefferzustände. Keine offenen Einzelpunkte. Zeitintervall und Instanztrennung zusätzlich im separaten Rechenmodell geprüft, keine instrumentierte Laufzeitmessung behauptet.
- Entwickler bewertet Schaden als relativ ähnlich zu älteren SonecBot-Versionen; starke Waffe mit Energieverbrauch, zunächst alles in Ordnung. Endgültiges Balancing später; keine zusätzliche Balanceänderung. B2 im geprüften Umfang abgeschlossen (25/25 gemeldete Testpunkte über beide Pakete). Keine gesonderte Langzeit-/HTML5-Abnahme behauptet.

## Granaten – früheste Kollision auf dem Flugsegment B3.1

- `collision.agc`: waffenunabhängige Rechteck- und Kreis-Sweep-Funktionen liefern Eintrittsanteil 0..1 oder -1. `TGrenade.PreviousPosition` bei Erzeugung und jedem Bewegungsschritt gesetzt. `GrenadeCollideAll` ermittelt den frühesten Treffer aller bisherigen Ziele einschließlich Bomber, Raketen und Bomben; bisherige Zieltyp-Reihenfolge nur bei Gleichstand. Bestehende Geometrie (Flak/Flarak mit 2px-Zielabtastung) und Siloschutz erhalten.
- Direktschaden an erstem Ziel, reguläre Granatendetonation am Eintrittspunkt; Abfangtreffer behalten die bisherige einzelne Zielexplosion. `GrenadeDestroy` gegen Mehrfachaufruf abgesichert; Weltgrenzenlöschung nach Kollisionsprüfung. Flugphysik und Bullet-Pfade unverändert. Bewegte Ziele zunächst an aktueller Pose, relative Bewegung bleibt B3.3. Ballistische Physik in B3.4 separat implementiert und abgenommen (siehe unten).
- **Lokaler AGK-Compile und Entwicklertest bestanden (14/14):** Implementierung 7831960, notwendige AGK-Syntaxkorrektur 7c3d73a (Sweep-Ergebnis zuerst einer lokalen Float-Variable zuweisen). Entwickler verwendete ursprüngliches Testformular mit Referenz 7831960 nach Compile-Korrektur erneut. Bestätigt: unveränderte Flugbahn/Reichweite, Kisten/Plattformen, Orbs und beide fliegenden Minenarten, Walker-Turm, Drohnen/Bomber, ausgefahrene Flak/Flarak, geschlossene Silos geschützt, Jumppods/Plattform-Landminen, Abfangen von Raketen/Bomben, nachvollziehbarer Auftreffpunkt, keine auffälligen Mehrfachexplosionen, erster Kontakt gewinnt, Weltgrenzen. Keine offenen Einzelpunkte; präzise explodierende Granaten laut Entwickler.
- Separate Rechenmodellprüfung der Sweep-Verfahren 12/12; keine instrumentierte Laufzeitmessung oder Langzeit-/HTML5-Abnahme behauptet. B3.1 abgeschlossen, übrige B3-Befunde bleiben offen.

## Flak/Flarak – früheste Kontakt-Explosionsposition und Flak-Zeitzünder B3.2

- `BulletSonecImpactEntry` nutzt die bestehende Treffersemantik (aktive Zwei-Kreis-Geometrie, bisheriger strikter Bullet-Hittest und Debug-Schalter, kein zusätzlicher Projektilradius); `CollisionCircleSweepEntry` bestimmt den frühesten Eintritt. Explosive Flak-Bullets erzeugen dort die bisherige Explosion Typ 3, keinen zusätzlichen Direktschaden. Bei fälligem Zeitzünder begrenzt `BulletMove` den Flugweg auf die Frist (auch letzter Teil-Tick); `BulletCollide` vor `BulletExplosiveFuses`. Zündzeitraum 175–200 ms unverändert.
- `FlarakRocketHitsSonec` verwendet das bisherige Segment zwischen alter und neuer rotierter Raketenspitze und beide zentralen Sonec-Kreise; Explosion Typ 3 am frühesten Eintritt. Flug, Homing, Abfangen, Lebensdauer und Weltgrenzenregeln unverändert. Standard-Bullet-Treffer und bestehende Schadens-/Schildlogik erhalten. Weltgrenzenlöschung vor Trefferprüfung sowie relative Bewegung der Kollisionspartner bleiben Randfälle für B3.3.
- **Lokaler AGK-Compile und Entwicklertest bestanden (11/11, 4a954f8):** Flak feuert in beide Richtungen, Zeit- und Kontaktzündung plausibel, Flarak-Start/Homing unverändert, Einschlag an der Raketenspitze, Stehen/Ducken, Schild und Lebenspunkte plausibel, keine auffälligen Mehrfachexplosionen, Raketen abfangbar, normale MG-Geschosse unverändert. Keine offenen Einzelpunkte. Entwickler berichtet, dass Flak gefährlicher wirkt und Treffer meist an den Beinen beim Überfliegen entstehen. Explosionsgröße und endgültiges Balancing ausdrücklich nachgelagert.
- Separate Rechenmodellprüfung 11/11, keine instrumentierte Laufzeitmessung oder Langzeit-/HTML5-Abnahme behauptet. B3.2 im geprüften Umfang abgeschlossen.

## Relative Projektil-Sweeps gegen Sonec B3.3a

- `CollisionRelativeSweepEntry` in collision.agc: relative Kreis- bzw. horizontale Kapsel-Sweeps; strikte Tangentenregel für Gegnerbullets, inklusive Randtreffer für Laser/Raketen. Keine Vergrößerung der bestehenden Treffergeometrie.
- sonec.agc: passive, begrenzte Historie der mechanisch aufgelösten Teilstrecken mit Zeitintervallen und Körperkreis-Offsets/-Radien; `SonecDamageSweepEntry` prüft nur überlappende Zeitabschnitte und liefert den Eintrittsanteil des ursprünglichen Projektilsegments. Neue Schüsse prüfen frühestens ab ihrer Erzeugung; offene Bewegungsgates werden beim folgenden simulierten Schritt berücksichtigt. Mechanische Resolver-Entscheidungen unverändert.
- `BulletSonecCircleEntry` ersetzt die bisherigen statischen Gegnerbullet-Tests einschließlich Debug-Vergleich und Kontaktanteil; Flak-Zündfrist bleibt begrenzend. Laser und Flarak-Raketen lösen ihre Treffer nach SonecCollidePlate und vor Spielerwaffen aus. Laser weiterhin 30px horizontal; Raketenspitzen-Sweep einschließlich Trägertranslation. Schadenswerte, Schild, Flugsteuerung und Explosionsschadensregeln unverändert. Bomberbomben in B3.3b gemeinsam behandelt und abgenommen (siehe unten); B3.3c Abfangziele und Weltgrenzen abgenommen (siehe unten).
- **Lokaler AGK-Compile und Entwicklertest bestanden (14/14, 0c0a111, 26.11.2026):** Lauf/Sprung/Flug, Landungen/Kistenkontakte/Mini-Hop, bewegte Plattformen, Gegnerbullets, Flak-Treffer/Explosionsposition, Raketen-Homing/Treffer, Raketenstart/Jetstream/Abfangen, Laser in beide Richtungen, Laser-Ausweichen, Stehen/Ducken, Schild/HP, Neustart und keine spürbaren Performance-Einbußen. Keine offenen Einzelpunkte, keine zusätzlichen Beobachtungen.
- Separate Rechenmodellprüfung 17/17; keine instrumentierte Performance-Messung, Langzeit- oder HTML5-Abnahme behauptet. B3.3a im geprüften Umfang abgeschlossen.

## Relative Bomberbomben-Kollision B3.3b

- `BomberBombCollideAll` ersetzt die getrennten Sonec-, Kisten- und Plattformabfragen nach SonecCollidePlate. Frühester Kontakt pro Bombe; exakte Gleichstände in bisheriger Zieltyp-/Slotreihenfolge, mehrere Bomben weiterhin in Listenreihenfolge. `SweepStartMs` und PreviousPosition je Update, kein erneuter Sweep bei Nullzeit. SonecDamageSweepEntry mit unverändertem Bombenradius; relative Kisten-AABB und bewegte Plattformoberkante mit bisheriger +5px-Spitze. Neuschüsse und neu entstandene Träger werden zeitlich eingegrenzt.
- Plattformgebundene Explosion wird vom Kontaktpunkt um die restliche Trägertranslation zur aktuellen Plattformpose mitgeführt; ExplosionAddAboveY, Abschirmung, Verbundgrafik und Reward bei zerstörter Kiste bleiben erhalten. Bei zerstörter eigener Vordergrund-Stützkiste mechanischen Slot deaktivieren und SonecCollideReset verwenden; keine rückwirkende Neuberechnung des mechanischen Weges. Flugphysik, Schadenswerte und Abfangpfade unverändert. B3.3c relative Abfangkollisionen und Weltgrenzen abgenommen (siehe unten).
- **Lokaler AGK-Compile und Entwicklertest bestanden (15/15, bf39985, 26.11.2026):** Bomberflug/Abwurf, Bombenfall, Direkttreffer auf bewegten Sonec, Schildwirkung, Kistenzerstörung/Reward, horizontale und vertikale Plattformbewegung, mitgeführte Explosion, Schutz direkt unter Plattform, Schaden außerhalb der Kanten, frühester Kontakt, Fallen nach Stützkistenzerstörung, Abfangbarkeit, keine auffälligen Mehrfachexplosionen oder spürbaren Performance-Einbußen. Keine offenen Einzelpunkte und keine zusätzlichen Beobachtungen.
- Separate Rechenmodellprüfung 18/18; keine instrumentierte Performance-Messung, Langzeit- oder HTML5-Abnahme behauptet. B3.3b im geprüften Umfang abgeschlossen.

## Relative Abfangkollisionen und Weltgrenzen B3.3c

- `CollisionTimedCircleEntry` in collision.agc prüft überlappende Zeitintervalle von MG, Granaten und Flammen mit den Zentren bewegter Flarak-Raketen und Bomberbomben. Bei geschlossenem Bewegungsgate stationäre aktuelle Pose ab letzter Framegrenze bzw. Erzeugung. `CollisionTimedAreaEntry` prüft den Zielweg gegen die aktuelle Plasma-Rechteckpose, frühestens ab Plasma-Erzeugung. MG wählt innerhalb der jeweiligen Abfang-Zielfamilie den frühesten Kontakt; Granaten behalten die gemeinsame Trefferauswahl.
- Vorhandene Radius-/Flächengrößen, Projektilverbrauch (MG/Granate verbraucht, Flamme/Plasma bleiben aktiv), Explosionsarten und Abfang-Explosionsposition am Zielendpunkt erhalten. Keine Flugphysik- oder Schadensparameteränderung. Bullets, Raketen und Bomben prüfen das letzte vollständige Flugsegment vor der Weltgrenzenlöschung. Flammen werden nach Abfangprüfung wie bisher vor übrigen Flammenschäden gelöscht. Flak-Zeitzündung außerhalb der Welt ohne Kontakt weiterhin unterdrückt, Raketenlebensdauer unverändert.
- Grenzen: keine globale Ereignissortierung zwischen Waffen-/Zielfamilien, keine exakte Begrenzung auf Grenzübertrittszeit, keine zusätzliche frameübergreifende Zielhistorie; Plasma-Pose und wachsender Flammenradius am aktuellen Update abgetastet. B3.3 im vereinbarten Umfang abgeschlossen; B3.4 Flugphysik separat abgenommen (siehe unten).
- **Lokaler AGK-Compile und Entwicklertest bestanden (15/15, 66ddfe5, 26.11.2026):** Raketen und Bomben mit allen vier Waffen abfangbar, Flammen und Plasma bleiben aktiv, Abfangexplosionen/Verbrauch plausibel, Weltgrenzenlöschung und normale Flak-Zeit-/Kontaktzündung unverändert, keine auffälligen Mehrfachexplosionen oder spürbaren Performance-Einbußen. Keine offenen Einzelpunkte und keine zusätzlichen Beobachtungen.
- Separate Rechenmodellprüfung 16/16; keine instrumentierte Performance-Messung, Langzeit- oder HTML5-Abnahme behauptet.

## Gemeinsame ballistische Flugphysik B3.4

- physics.agc: PhysicsLaunchVelocity, PhysicsHorizontalRangeGravity und PhysicsBallisticStep; Einheiten px, ms, px/ms, px/ms², positives Y nach unten. Analytische konstante Gravitation und optionaler linearer Luftwiderstand (Werfer: 0); keine Abhängigkeit von Sprite, Kollision oder Waffenlogik. Ersetzt das Quadrieren der vertikalen Beschleunigung pro GrenadeMove-Update. Bestehender Bewegungstakt und lineare Sweeps bleiben erhalten; gekrümmte Flugbahn innerhalb eines einzelnen Kollisionssegments weiterhin linear angenähert.
- Granatwerfer 3 px/ms horizontal, 675 px Referenzreichweite ab Mündung bei stehender Referenzhöhe minus vertikaler Granaten-Halbausdehnung, ca. 225 ms rechnerische Flugzeit. Konstante Gravitation beim Ducken und im Flug, entsprechend andere Reichweite; unveränderte Eingabe, Feuerrate, Munition, Rückstoß, Schadens- und Abfangreaktionen. Spätere Wurfgranaten und kombinierte Eingabe getrennt.
- **Lokaler AGK-Compile und Entwicklertest bestanden (12/12, 1c32657, 26.11.2026):** horizontale Schüsse beidseitig, flache gleichmäßig gekrümmte Flugbahn, ca. 3/4 Bildschirmbreite im Stehen, kürzer im Ducken/länger aus höherer Position, Treffer und Abfangen, Explosionsposition, Feuerrate/Munition/Rückstoß, übrige Waffen/Sonec-Bewegung und Weltgrenzen bestätigt. Entwickler bewertet Granatwerfer gegenüber früherer unpräziser Version als verbessert. Neuer separater Tiefenüberdeckungsbefund in KNOWNBUGS.md, kein offener B3.4-Einzeltest.
- Separate Rechenmodellprüfung 15/15; keine instrumentierte Framezeitmessung, Langzeit-/HTML5-Abnahme oder tatsächliche Nutzung des optionalen Luftwiderstands im Spiel behauptet. B3.1–B3.4 im vereinbarten Umfang abgeschlossen.

## Waffen-Tiefenfreigabe (26.11.2026)

- TWeaponDepth / WeaponDepthAllows: gesperrte Plattformidentitäten und getrennte Hintergrund-Unterebenen. MG, Granatwerfer, Flammenpartikel und Walker-MG übernehmen beim Abschuss eine unveränderliche Momentaufnahme; aktives Plasma übernimmt aktuelle Pose und Freigabe vor der Schadensprüfung, abgelöster Resteffekt behält den letzten Zustand. Sonec nutzt SONEC_DEPTH_PASSAGE und gültigen mechanischen PassThroughChestIndex sowie tatsächliche Hintergrundkisten-Überdeckung. Walker nutzt vorhandene Bewegungshülle und Trägergeometrie. Eindeutige Plattform-ID pro Erzeugung schützt Projektil-Snapshots vor Slot-Recycling; dieselbe ID wird in der späteren präventiven Flarak-Recycling-Korrektur verwendet (siehe unten).
- Direkte bestehende Trefferpfade einschließlich zusätzlicher Bullet-Kistenprüfung gefiltert; freie Gegner/Abfangziele, Flak, Bomberbomben, indirekte Explosionen, Bewegungsmechanik unverändert. Neu erzeugte Plattformen nicht in alten Snapshots; Walker-Überdeckung angenähert, keine neuen Körperteil-Trefferzonen.
- **Lokaler AGK-Compile und Entwicklertest bestanden (18/18, 8d3c8a1, 26.11.2026):** alle vier Waffen gegen Hintergrundkisten und bei Durchflug, freie Hintergrund-/Vordergrundziele, plattformgebundene Ziele, andere Ebenen, gespeicherte Projektilfreigabe, Live-Plasma, freie Gegner/Abfangen, Walker-MG, Flak/Bomber, Explosionen/Deckung, Bewegung/Animation, Neustart und subjektive Performance bestätigt. Keine offenen Einzelpunkte. Entwickler: großer Testaufwand, zufriedenstellend. Separater Rechenmodelltest 22/22; keine instrumentierte Langzeit- oder HTML5-Abnahme.
- Separater mechanischer Befund: unerwarteter Durchfall durch tiefer liegende Plattform mit Todesfolge; Zusatzkorrektur lokal abgenommen (siehe unten). Keine nachgewiesene Regression durch weaponcollision.agc.

## Landefreigabe tieferer Plattformen (26.11.2026)

- Quell-/Rechenmodell reproduzierte gültige relative Fußkreuzung, die wegen bestehender PASSAGE und naher höherer Kiste verworfen wurde. Exakter ursprünglicher Todesablauf ohne Trace nicht nachgewiesen. SonecLowerLandingAllowed ergänzt nur die Top-Kandidatenauswahl für aktive tiefere Träger und deren mechanische Kisten/Sockel. Vergleich interpolierter Trägeroberkanten am Kontaktzeitpunkt; SonecRememberLandingReference speichert bei Landung/Entkopplung und am erreichten Frame-Ende die letzte gültige Trägerhöhe. Kein Zusatzfilter vor erster Landung; nach Trägerverlust letzte bekannte Höhe. Bestehende Top-Geometrie, frühester Kontakt, Seiten-/Unterseitenregel, Aufwärtsdurchflug, Waffenfreigabe und Bewegungsphysik unverändert.
- **Lokaler AGK-Compile und Entwicklertest bestanden (6/6, 5bfba31, 26.11.2026):** Landung auf tieferen Plattformen nach Entkopplung, Kisten/Sockeln und bewegten tieferen Plattformen, Aufwärtsdurchflug höherer Plattformen, reguläre Bewegung/Seitenkontakte/Waffenfreigabe plausibel. Keine offenen Einzelpunkte. Rechenmodell 20/20, keine instrumentierte Langzeit-/HTML5-Abnahme. Im vereinbarten Umfang abgeschlossen.

## Präventive Plattform-/Flarak-Recycling-Korrektur (26.11.2026)

- TFlarak.CarrierPlateId übernimmt vorhandene TPlate.WeaponDepthId bei Spawn. FlarakDetachRecycledPlate deaktiviert alte Stellungen/Wracks vor Neubelegung des Trägerslots in PlateAdd; löst aktive Raketen ohne zusätzliche Bewegungsintegration, Flarak-Slot bleibt bis Ende beider Raketen belegt. FlarakCarrierMatches prüft Trägeridentität in Update, Zeichnung, Rauch, Sockelplatzierung/-mechanik und Walker-Tiefenerfassung. Keine neuen ID-Zähler oder Änderungen an Spawnwahrscheinlichkeit, Raketenphysik und Rauchgestaltung.
- Explosion.LastFlarakTargetId nutzt vorhandene eindeutige FlameTargetId neben LastFlarakHitMs; beim Wechsel der Zielinstanz nur zugehörigen Cooldown zurücksetzen. ExplosionNew leert beide Listen. Gleiches Ziel behält bisherigen Schadensrhythmus; Pools und IDs beim Rundenneustart zurückgesetzt.
- **Lokaler AGK-Compile und Entwicklertest bestanden (6/6, 985bde4, 26.11.2026):** Flak/Flarak normal, Wracks/Rauch, Raketen bei Trägerverlust, Explosionsschaden, Neustart und längerer Spielbetrieb ohne auffällige Recyclingfehler. Keine offenen Einzelpunkte. Getrennte Modellprüfung 19/19; exakte seltene Recycling-Sequenzen nicht separat lokal reproduziert, keine instrumentierte Langzeit-/HTML5-Messung oder allgemeine Prüfung aller Objekttypen. Beide registrierten Verdachtsfälle im vereinbarten Umfang präventiv bearbeitet.
- Bug-Chat abgeschlossen: 155/155 lokale Testpunkte in 13 Implementierungspaketen, eine Compile-Korrektur, keine funktionale Nachkorrektur. Kein Beleg vollständiger Fehlerfreiheit.

## 3. Alpha-Walker: unveränderter Referenzstand

### Pivots und IK

- Walker.ObjectData.Position ist die feste IK-Hüfte.
- Beide Thigh-Spritepivots liegen dort; der rote F1-Punkt ist dieser Hüftanschluss.
- WalkerPartsCalculate bindet den **Corpus-Anchor** an diese Hüfte. Die Corpus-Neigung hält diesen Punkt fest.
- **Corpus-Offset = Corpus.Position** trägt den Tower-Pivot. HUD „Pivot“ bezeichnet diesen Turmpunkt, nicht den roten Hüftpunkt.
- Feste lokale Fußziele, Zweiknochen-IK, Stand-/Schwungbein, sanfte Standrückkehr und Kantenwende sind akzeptiert. Walker-Testtempo 0.05; Fußgelenk liegt für optische Auflage 8 px über Plattformoberkante.
- Kistenstopp/freie Spawns sind lokal getestet. Hülle ±50 px plus 5 px horizontaler Freiraum; Spezialfälle nicht automatisch vollständig abgenommen.

### Aktuelle Parameter

| Parameter | Wert |
| --- | --- |
| Erkennungsreichweite | Game.Screen.Width, aktuell 900 virtuelle px |
| Zielvorbereitung | 400 ms |
| Maximale Zielneigung | ±30° |
| Anfangsfehler / Minimum | ±3° / ±1° |
| Verbesserung | 0.5° pro erfolgreicher Salve, Cap 5 |
| Zufall | (random(0,200)-100)*AimErrorMax/100.0 |
| Schussabstand innerhalb Salve | 150 ms |
| Timer zwischen Salvenaufnahmen | 1800 ms |
| Recovery nach Schuss 2 | 300 ms |
| Turmseiten-Schwenk | 2.0×400 = 800 ms |
| Schwenkbreiten | 100/85/70/55/40 % |
| Rohrrückstoß | 5 px 60 ms, 10 px 120 ms, 5 px 120 ms, danach 0; je Rohr 300 ms |
| Turmrückstoß | 3 px halten 60 ms, linear 90 ms zurück, insgesamt 150 ms je Schuss |

WALKER_TEST_FIRE=1 und WALKER_TARGET_AIM_TEST=1 bleiben aktiv: Trotz Namen sind sie Teil des akzeptierten aktuellen Salven-/Zielpfads. **Nicht als vermeintlich übrig gebliebene Diagnosen abschalten.** Alter fester Diagonaltest WALKER_DIAGONAL_TEST_FIRE=0; Standpose-Test=0; IK-Sprites=1.

### Ziel-/Salvengeometrie

Die Zielposition wird einmal vor der Salve gespeichert; keine fortlaufende perfekte Verfolgung. WalkerAcquireBurstAim nutzt die Reichweiten-/Vorne-Prüfung der neutralen Mündung und korrigiert den idealen Winkel aus Hüft-Zielvektor und Mündungs-Querversatz. Dadurch wird die anschließende gemeinsame Rotation des Corpus-/Waffenaufbaus berücksichtigt. Danach bleiben ±30°-Begrenzung, einmaliger Fehler und Lernfortschritt erhalten. Beide Geschosse verwenden denselben gespeicherten AimAngle.

Der frühere Tiefversatz wurde mathematisch eingegrenzt; der Entwickler meldete später bei 0° Streuung perfektes Zielen und bei kleinem Fehlerbereich plausibles Verhalten. Ursache negativer Random-Grenzen nicht isoliert bewiesen: im Diagnosecommit wurden zugleich Eingabebereich und Streuung verändert. Näherer räumlicher Trefferbereich entsteht bereits bei konstantem Winkelzufall; zusätzlicher Distanzfaktor/Vorhalt bleibt optional.

Turmseite kann unabhängig von Lauf-/Corpus-/Beinrichtung Sonec zugewandt werden. Begonnenes Schwenken wird beendet, währenddessen beginnt keine Salve; während Vorbereitung/Feuer/Recovery kein neuer Seitenwechsel. Optik erfolgt über horizontale Projektion der beiden vorhandenen Seitenbilder, keine zusätzliche Draufsicht.

### Rückstoß und Flash

Zeichenfolge: **Rohr[0] → Tower → Rohr[1]**. Erster Schuss vorne [1], zweiter hinten [0]. Eigene zeitbasierte Rohrimpulse werden nach Wiederaufbau der neutralen Teile addiert; keine Positionsakkumulation.

Der Turmimpuls wird pro Schuss neu gestartet, nicht addiert. Er verschiebt Tower samt beiden Rohrpositionen/-ankern entgegen FireAngle. Die Turm-AABB wird aus der bewegten Pose berechnet, danach der einzelne Rohrimpuls addiert. Corpus, Hüfte und Beine bleiben unbeeinflusst.

Bullet und Flash entstehen vor Rückstoß am Mündungspunkt des tatsächlich feuernden Rohrs. TFlash speichert AttachedWalkerIndex und AttachedBarrelIndex; FlashNew setzt beide auf −1, damit Poolreuse andere Effekte nicht übernimmt. WalkerFlashFollowAll rechnet den aktuellen Rohr- und Turmrückstoß aus dem Barrel-Anchor heraus: Flash bleibt neutral am Schussort, folgt aber Eltern-/Plattformbewegung. Nicht erneut an den rückwärts laufenden Rohrpunkt binden.

### Grafik/Proto: tatsächlicher eingecheckter Stand

Entwickler-Art-/Proto-Commit [0051b8b](https://github.com/ChristianEngel19820128/SonecBot/commit/0051b8bee28b43f1f5cce787fbc5b412889bfa60); aktuelles barrel.png **3×40 px**, Alpha-Grenzen (0,0)-(3,40).

| Seite | Barrel Offset | Barrel Anchor |
| --- | --- | --- |
| Rechts | (0,35) | (1.5,-6) |
| Links | (0,35) | (1.5,-8) |

Das sind die echten, lokal akzeptierten Entwicklerwerte, nicht die frühere 4-px-Zwischenlösung (2,35)/(2,...). Nicht auf vermeintlich ideale Mittelpunkte zurücksetzen. Die aktuelle Zielberechnung verwendet den tatsächlichen Mündungsversatz.

## 4. Zeichenpfad, Timer und Windowsdiagnosen

SpriteDraw verwendet Float-Positionen ohne Floor, Halbierungen mit *0.5 und in jedem Draw korrekt skalierte Offsets. Geteilte Protosprites werden nacheinander gezeichnet; der spezielle Schwenkpfad stellt veränderte Skalen/Offsets anschließend wieder her.

Timer-Multiplikator ist 1000.0/Span statt 1000/Span. Nach Entwicklerbefund können reine Integer-Operanden Bruchteile verlieren, auch bei Float-Zielvariable. Bei benötigter Genauigkeit Float-Operand **vor** Division einsetzen. Keine ungeprüfte globale Ersetzung: diskrete Schwellen können beabsichtigt sein.

Windows-Arbeitsrenderer ist #renderer "Basic" (OpenGL); die lokalen A/B-Tests favorisierten ihn gegenüber Vulkan auf RX 6600 XT/Lenovo T24t-20. Kein allgemeiner GPU-/HTML5-Nachweis. HTML5 fordert SetVSync(1), Windows je WINDOWS_VSYNC_TEST ebenfalls oder Fallback 60 FPS. Alte Kommentare zu zwingender Rückkehr auf Prefer Best sind nicht aktuelle Entscheidung.

Hochhausbewegung standardmäßig positiver dt-Pfad (B); Plattformbewegung im Normalbetrieb weiter bisheriger Timerpfad (A). In der Entwicklungsrunde 19./20.11. wurden die Debug-Funktionen auf die Zifferntasten 1–7 für Windows/HTML5 gelegt; ältere F-Tastenangaben sind historische Bezeichnungen. Die A/B-Diagnosen sind keine automatische Freigabe zur Bewegungsumstellung. M1 ist zurückgestellt; seine Behandlung vor Release wird in der Roadmap entschieden.

**Historische Walker-Diagnose-Einschränkung (damals F1):** Die Textzeile Flash ist noch vereinfacht aus Barrel0 gebildet; sie misst nicht den tatsächlichen neutralisierten Pool-Flash. Echte Markerbewegung wurde vom Entwickler bestätigt; Animation insgesamt akzeptiert. Debugtext später pflegen.

## 5. Weitere Mechaniken und bekannte Grenzen

- Sonec-Energie: normales Maximum 4000, Start 4500; vorläufige Testwerte, kein endgültiges Alpha-Balancing. HUD-Overload-Anzeigebereich 1500, Deckkraft `HUD_BAR_ALPHA=100`; die Anzeige erhöht keine tatsächliche Kapazität.
- Schild: lokal bestätigte proportional ladungsabhängige Explosionsabsorption bis 80 %, 500-ms-Regenerationspause nach Schaden, dynamische Größe und rote HUD-Schadensspur. Standardgrößenfaktor 0.8 akzeptiert; nicht weiter verkleinern. Stärkere Upgrades nicht umgesetzt.
- Schildradius und Körperkollision unterscheiden: K1d verwendet aktiv zwei Körperkreise mit Segment-Sweep gegen Gegnerbullets; die Waffe ist ausgenommen. Ein älterer Diagnoseprototyp ist kein aktueller Schadensstatus. Ladung/Animationsframe langfristig getrennt betrachten.
- Explosionen: zeitbasierter Modus 30 Schaden je 100 ms; neutraler Schaden/Kettenreaktionen beabsichtigt. Walker-Turm-Explosionstreffer sind ergänzt und lokal akzeptiert. E1b trennt die Schadenszeitpunkte einfacher/intelligenter Minen; 9/9 Entwicklertests gemeldet.
- Gegnerbullets nutzen die vorhandene `ShieldAbsorbDamage`-Berechnung; aktiver geladener Schild reduziert den Health-Schaden entsprechend der Absorption. Kein pauschaler Vollschutz. K1b/K1c-Segmentprüfungen wurden jeweils mit 12/12 Entwicklertests abgenommen.
- Walker-Bullets sollen eigene Walker/Orbs nicht treffen; Kisten/Minen vorläufig schon. Weitere Matrix/Tunneling/OBB-Fragen offen.
- K1b nutzt für Orb, Walker-Turm und Kiste einen Segmenttest gegen die um den Kugelradius erweiterte Ziel-AABB; dies ist keine pixelgenaue Formprüfung. Minen behalten den Kreissweep, Gegnerbullets den Sonec-Körpersweep.
- Doppelskalierung bei Kisten-/Flammenkollision korrigiert; wachsende Flammenkreise gegen Kisten lokal positiv. Spätere Orbs-/Minen-Radiusregression und reine Seiteneffekte getrennt prüfen. Spielerflammen-Sonec-Aufruf ist nicht automatisch aktiver Schadenspfad.
- Sonecs eigener Bullet-Radius 25 px / Flash-Radius 33 px ist vom Walker getrennt.
- Upgrade-/Dropbalance, Energieaufnahme-Kosten, Transparenz und Schusssound-Entkopplung sind spätere Aufgaben.
- Crystals ist Vergleichsquelle für HTML5-Controller/Highscore-/Speicherfragen, kein Auftrag zu Änderungen in dessen Repository.

## 6. HTML5, Testbedingungen und Performancebeobachtung

- Tastatursteuerung einschließlich Umbelegung, Speicherung und Restore Defaults ist umgesetzt. Der Entwickler meldete am 18.11. den aktualisierten itch.io-Draft-Embed mit 12/12 bestanden.
- HTML5-Gamepad-Funktion wurde mit Xbox- bzw. kompatiblem Controller gemeldet. Nach der ersten Eingabe kann die Erkennung etwa 2–3 Sekunden dauern; Tastatureingaben benötigen den Fokus im Spiel-Canvas. Hilfetexte dazu sind ergänzt.
- Entwicklungsstand, lokal getesteter Export und tatsächlich hochgeladener Build sind getrennte Angaben. Der genaue Export-SHA ist nicht durchgehend belegt; der Draft-Test vom 18.11. deckt spätere Alpha-Änderungen nicht automatisch ab.
- Prüfungen nach Änderung wählen: Browser-/Eingabe-/Timing-Themen gezielt in HTML5, übergreifende Prüfung an Meilensteinen oder im eigenen HTML5-Chat. Kein vollständiger Plattformtest für jede Dokumentations- oder Detailänderung.
- AGK-Compile, Export und Laufzeittests führt der Entwickler aus. Aktuelle Planung und der nächste Schritt stehen in HANDOFF/TODO; es gibt keine feste Release-Deadline.

### Browserneustart nach längeren Tests – Entwicklerbeobachtung vom 20.11.2026

Der Entwickler berichtet von Performance-Einbußen nach längerem Testen, die sich durch einen Browserneustart wieder besserten. Erneute Beobachtung am 26.11.2026 nach der Waffen-Tiefenfreigabe: auch Chat-Texteingabe träge, Browserneustart beabsichtigt. Kein isolierter Nachweis der Ursache, kein belegter Zusammenhang mit Spiellaufzeit oder neuer Waffenlogik, keine neue Messung.

Für vergleichbare Tests dieselbe Build-Revision und Umgebung festhalten; Zustand direkt nach Browserneustart und nach längerer Sitzung getrennt beurteilen. Vor einem Vergleich bei auffälliger Trägheit eine frische Sitzung als Ausgangspunkt prüfen, die Auffälligkeit der längeren Sitzung aber ebenfalls dokumentieren. Ein flüssiger Neustart allein schließt ein Laufzeitproblem nicht aus.

Unabhängig davon verschwand das beobachtete Bewegungsruckeln laut Entwickler bei 75 Hz Monitorfrequenz. Die M1-Ursachenuntersuchung ist zurückgestellt; daraus weder eine bewiesene Ursache noch eine automatische Release-Gate-Abnahme ableiten.


## Aktuelle Phase B und Optimierungsarchitektur

B01 zentrale Schadensgrundlage, B02 externe Schadensmatrix und B03 Explosionen/Druckwellen mit kontinuierlichen Projektilkontakten funktional abgenommen. B03e Performance separat offen. Fachkonzept: [PHASE_B_CONCEPT](docs/PHASE_B_CONCEPT.md). Technische Einzelheiten und Abnahmen: [B01–B03](https://github.com/ChristianEngel19820128/SonecBot/blob/62de7fd2207176092112e16970267450459e07c4/TECHNICAL.md#phase-b--b01-zentrale-schadensgrundlage).

Flame: gemeinsamer Emitter mit unabhängigen Deadlines, explizitem Ursprung/Eigentümer und Zielpolicy; dichter Produktionspfad, 338ms Lebensdauer, analytische Vorwärtsbewegung und geerbte Geschwindigkeit getrennt; keine neue gegnerische Schadenswirkung freigegeben. Jetfire: gemeinsame Erzeugung, feste Zeitbasis, dichter Speicher, LUT und gemeinsame Sprites; J7.1 ohne Partikelrotation abgenommen. REF: 165/166 Parameter konvertiert, absichtliche Bomber-Impact-Kopie bleibt. Messdaten und offene Schritte siehe PERFORMANCE, Diagnose siehe DIAGNOSTICS.

## Verbindliche projektspezifische Schutzregeln

- AGK Tier 1: Rückgabeausdrücke von endfunction/exitfunction konservativ über typisierte lokale Variable auswerten (beobachteter Compilerfehler). Allgemeine Erkenntnisse gezielt in der AGK Knowledge Base nachschlagen; keine Änderung dort durch O2.
- Manueller Swap-Pfad: Sprite bei DrawSprite sichtbar halten; kein unnötiges Ausblenden. Bei zusätzlichem automatischem Render/Sync Sichtbarkeit separat prüfen.

Historische technische Details, ältere Parameter und Einzelabnahmen: [Stand vor O2](https://github.com/ChristianEngel19820128/SonecBot/blob/62de7fd2207176092112e16970267450459e07c4/TECHNICAL.md). Bei konkreten Änderungen aktuellen Quellcode prüfen; ältere Abschnitte oben sind keine neuen Arbeitsaufträge.
