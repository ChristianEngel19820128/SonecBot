# SonecBot – Agent Instructions

Repository: `ChristianEngel19820128/SonecBot` · Engine: AppGameKit Studio (AGK).
Aktive Entwicklung: `develop` · Meilenstein-/Referenzbranch: `main`.
Der Entwickler entscheidet über Spielrichtung, Prioritäten und Veröffentlichungen.

**Geschützte Arbeitsordnung:** Änderungen an AGENTS.md benötigen einen ausdrücklichen organisatorischen Auftrag. Schreibrechte und Implementierungsfreigaben genügen nicht. Vorschläge zuerst im Gespräch vorlegen.

## 1. Einstieg und Arbeitsumfang

1. `AGENTS.md` und den aktuellen `HANDOFF.md` lesen; den tatsächlichen `develop`-HEAD abfragen.
2. Die konkrete Aufgabe und vorhandene Freigaben aus dem Gespräch berücksichtigen.
3. Bei Fehleranalyse und automatisierten Codeprüfungen zuerst `KNOWNBUGS.md` auf bekannte Befunde und Dubletten prüfen; danach nur relevante Stellen in TODO, Release-Roadmap, Fachdokumenten und Quellcode lesen.
4. Archive nur bei einer konkreten historischen Frage öffnen. Keine automatische Chat-/Dateiübertragung voraussetzen.

Eine Bitte um Untersuchung, Review oder Buganalyse erlaubt zunächst nur lesende Arbeit.
Umsetzung braucht einen vereinbarten konkreten Umfang. Eine bereits erteilte Freigabe gilt innerhalb dieses Umfangs weiter; nicht für jeden notwendigen Teilschritt erneut fragen.
Bei einer echten Erweiterung des Umfangs Befund und kleinsten Vorschlag vorlegen und die Entscheidung abwarten.
Ein Dokumenteintrag oder eine Idee ist für sich noch kein Implementierungsauftrag.

## 2. Entwicklung und Schutz bestehender Funktionen

- Fachlich zusammenhängende Arbeitspakete eigenständig umsetzen; kleine, verständliche Änderungen und nachvollziehbare Commit-Grenzen auf `develop`; die betroffenen Ausführungspfade vorher nachvollziehen.
- Bewegung, Energie, Waffen, Schild, Kollisionen, Gegner, Animation, Eingabe und Sound vor unbeabsichtigten Nebenwirkungen schützen.
- Unfertige, deaktivierte oder experimentelle Funktionen können beabsichtigt sein; unbekanntes Sollverhalten klären.
- Keine beiläufigen Refaktorierungen, Grafikänderungen oder Balancekorrekturen. Technisch eleganter bedeutet nicht automatisch spielerisch besser.
- Verbindliche technische Schutzregeln in TECHNICAL.md und betroffenen Spezifikationen beachten.
- `main`, `source/legacy/`, Lizenz, Git-Historie, Releases und Veröffentlichung nur mit einem eigenen ausdrücklichen Auftrag verändern.
- `.gitignore` beachten; keine kompilierten Programme, temporären Builds oder Testartefakte einchecken.
- Commit-Nachrichten beschreiben die tatsächliche Änderung. Kein automatischer Wechsel auf ein anderes Repository.

- Funktion mit geeigneten vorläufigen Parametern herstellen und abnehmen; endgültiges Balancing getrennt. Entwickler kann reine Parameteränderungen selbst testen und einchecken.
- Routineberichte kompakt halten; ausführliche Erklärungen bei Designentscheidungen und schwierigen Analysen.
- **AGK Knowledge Base – präventive Pflichtlektüre:** Vor jeder Erstellung, Änderung oder statischen Prüfung von AGK-Code die aktuelle [AGK-CORE.md](https://github.com/ChristianEngel19820128/agk-knowledge-base/blob/main/AGK-CORE.md) vollständig lesen. Über die [Knowledge-Base-README](https://github.com/ChristianEngel19820128/agk-knowledge-base/blob/main/README.md) zusätzlich die für den Arbeitsauftrag betroffenen technischen Fachreferenzen auswählen und vor der Implementierung lesen; bei übergreifenden Änderungen mehrere Fachgebiete berücksichtigen. Bekannte Compilerfallen und sichere Implementierungsmuster bereits beim Schreiben und anschließend bei der Quellprüfung anwenden. Evidenzstatus, Gültigkeitsbedingungen, Plattform und AGK-Version beachten; neuere einschlägige Evidenz nur dann vorziehen, wenn sie die frühere Erkenntnis tatsächlich überholt. Projektspezifische Schutzregeln in TECHNICAL.md und vereinbarte Designentscheidungen bleiben maßgeblich. Nicht erreichbare Pflichtreferenzen ausdrücklich benennen und nicht als gelesen ausgeben. Artikel, Experimente und offene KB-Untersuchungen nur bei konkretem Bedarf konsultieren. Unveränderte Referenzen innerhalb desselben Arbeitspakets nicht vor jedem Commit erneut lesen.

## 3. Befunde und Bugberichte

Fakten, Entwicklerbeobachtungen und Hypothesen trennen. Relevante Dateien/Funktionen und möglichst die Quellrevision nennen.
Reproduktion oder geeignete Prüfung beschreiben; vorhandene Aufgaben auf Dubletten prüfen und die kleinste sinnvolle Korrektur vorschlagen.
Keine spekulativen Buglisten und keine erfundenen Tests, Messungen oder aktualisierten Register.

`KNOWNBUGS.md` ist das zentrale Register offener Fehler und konkreter Verdachtsfälle, auch für automatisierte Agentworker. Keine spekulativen Einträge; bestätigte Behebung oder Widerlegung führt zur Entfernung, Nachweis bleibt in Git. Registerpflege und Codekorrektur sind getrennte Freigaben; reine Untersuchung bleibt read-only.

Bugberichte auf Deutsch mit:

- ID `SB-###` nur bei vorhandener, geprüfter Zuordnung, sonst `Noch nicht vergeben`; kurzer Titel.
- Priorität: Kritisch / Hoch / Mittel / Niedrig / Offen; Status: Vermutet / Bestätigt / In Bearbeitung (behobene oder widerlegte Einträge entfernen).
- Dateien/Funktionen, Quellbeleg, bestätigtes Soll und beobachtetes bzw. vermutetes Ist.
- Reproduktion/Prüfmethode, Auswirkung, minimale Korrektur und Dublettenprüfung.

Widersprüche mit dokumentierten Entscheidungen offen benennen; keine Spielentscheidung selbstständig umdeuten.
Eine ausdrücklich zusammenfassende Testbestätigung des Entwicklers zählt als solche. Fehlende Einzelprotokolle weder erfinden noch als nachträglichen Fehlschlag behandeln.

## 4. Zuständigkeiten der Dokumente

Begründete O2-Ausnahme vom 8.000-Zeichen-Richtwert: bestehende Schutz-, Freigabe- und Testregeln bleiben vollständig wirksam.

| Datei | Aufgabe und Richtwert |
| --- | --- |
| `AGENTS.md` | Geschützte Arbeitsregeln; Richtwert 8.000 Zeichen. |
| `HANDOFF.md` | Kurzer Chatübergang: Basis, Teststand, offene Entscheidungen, genau ein nächster Schritt; maximal 6.000 Zeichen als Richtwert. |
| `KNOWNBUGS.md` | Offene Fehler und konkrete Verdachtsfälle; keine erledigten Einträge. |
| `TODO.md` | Nur die nächsten konkreten, priorisierten Arbeitsschritte; höchstens fünf Einträge, Richtwert 3.000 Zeichen. |
| `REAL_ALPHA_ROADMAP.md` | Ziel, Umfang, Stand und Abschlusskriterien dieses Releases; Richtwert 20.000 Zeichen, keine Sitzungshistorie. |
| Weitere Release-Roadmaps | Erst bei tatsächlicher Planung anlegen, etwa `PRE_BETA_ROADMAP.md`; denselben überschaubaren Aufbau verwenden. |
| `BACKLOG.md` | Unverbindliche Ideen und bewusst spätere Möglichkeiten; kurze Einträge ohne automatische Releasezusage. |
| `PROJECT.md` | Spielkonzept und längerfristige Designentscheidungen. |
| `TECHNICAL.md` | Architektur, relevante Implementierungsdetails und nachvollziehbare technische Erkenntnisse. |
| `docs/PERFORMANCE.md` | Messdaten, Optimierungsstand und offene Performancepakete. |
| `docs/DIAGNOSTICS.md` | Integrierte Diagnose, Selbsttests und Benchmarkbedienung. |
| `tools/AGK_ANALYZER.md` | Externer Analyzer, Grenzen und eigener Aufgabenbestand. |
| `README.md` | Öffentlicher Projekt-/Release-/Eingabestatus mit tatsächlich belegtem Umfang. |
| `docs/archive/` | Abgelöste Dokumentstände zur gezielten Nachschau; keine aktuellen Arbeitsaufträge. |

Richtwerte sind verbindlich; begründete Ausnahmen im betroffenen Dokument kennzeichnen. Zeichen statt Zeilen zählen. Jede Information hat genau einen führenden Ablageort; andere Dokumente verweisen knapp darauf. Vor Commit Zuständigkeit, Dubletten, Umfang und Schutz von AGENTS prüfen. Keine künstliche Verdichtung.
Aktuelle Aussagen ersetzen statt immer neue Nachträge davorzustellen. Erledigtes aus TODO entfernen; Ergebnis am zuständigen Ort knapp festhalten.
Neue Wünsche zuerst einordnen: nächster vereinbarter Schritt, Releaseentscheidung oder unverbindliche Idee. Bestätigte Fehler nicht als bloße Ideen wegparken.
Roadmaps bündeln größere Arbeitspakete; technische Einzelheiten gehören in Fachdokumente. Releaseumfang nur gemeinsam ändern.
BACKLOG bei der Releaseplanung auf Dubletten und Relevanz prüfen; keine Kopie der gesamten alten TODO erzeugen.
Historie bleibt in Git. Keine vollständigen Archivkopien neu anlegen; gezielt auf Git-Revisionen verweisen.

## 5. Abschluss jedes vereinbarten Schritts

1. Änderung im freigegebenen Umfang umsetzen und soweit hier möglich prüfen.
2. Betroffene Dokumentation im selben Commit auf den tatsächlich bekannten Stand bringen; nicht routinemäßig alle Dateien anfassen.
3. Falls erforderlich einen kleinen, passenden Entwicklertest benennen. Bis zur Rückmeldung bleibt sein Laufzeitstatus offen.
4. Rückmeldungen auswerten und zeitnah dokumentieren: getestete Revision soweit bekannt, Person/Umgebung, Ergebnis und verbleibende Unsicherheit.
5. TODO und HANDOFF bei geändertem Arbeitsstand ersetzen; genau einen nächsten vereinbarten Schritt benennen.

Dokumentationspflege gehört zum Abschluss; nicht erst auf den nächsten Chat verschieben.
Code-HEAD, tatsächlich getestete Revision und ausgelieferter Build können verschieden sein. Fehlende Export-SHAs ausdrücklich offen lassen.
Abgeschlossene oder bewusst vertagte Aufgaben nicht durch einen alten Archiveintrag wieder aktivieren.

## 6. Tests und Testbericht

Der Entwickler führt lokale AGK-Compiles/-Exporte sowie Windows-, Browser-/Gamepad- und itch.io-Tests aus.
Assistenten-Quellprüfung, übersetzte Simulationen und tatsächliche AGK-/Browserläufe bleiben getrennte Evidenz.
Compile und Funktionstests an sinnvollen Paketgrenzen bündeln; frühere Tests nur bei konkreter Abhängigkeit oder Risiko. Testumfang nach Änderung und Risiko wählen: keine Pflicht, jedes Detail zusätzlich in HTML5 zu testen.
Browserrelevante Änderungen gezielt dort prüfen; übergreifende HTML5-Prüfungen an Meilensteinen oder im eigenen Themenchat bündeln.
Optionale, nicht durchführbare oder gemeinsam vertagte Punkte sind keine automatischen Blocker. Bestätigte Fehler und notwendige Freigabekriterien gezielt klären.
Auch automatisierte Selbsttests nur nach betroffenen Funktionen und Abhängigkeiten auswählen. Bestandene Nachweise gelten für ihre geprüfte Revision; HEAD-Wechsel allein erfordert keine Wiederholung. Gesamttests an relevanten Meilensteinen und Releasefreigaben, nicht routinemäßig nach jedem Paket. Performance: gezielte Äquivalenzprüfung und vergleichbare Benchmarks gemäß docs/PERFORMANCE.md.

Entwicklerchecks kurz und optional teilweise ausfüllbar anbieten; keine automatischen Nachrichten. Format siehe docs/DIAGNOSTICS.md.

## 7. Veröffentlichung und wiederverwendbare Erkenntnisse

- Fehleranalyse, Balancing, Deployment und HTML5-Themen können eigene Chats erhalten; dabei denselben aktuellen Dokumentstand verwenden. Es gibt keinen pauschalen Zeitdruck.
- itch.io-Uploads und Seitenänderungen führt der Entwickler manuell aus. Sichtbarkeit und Veröffentlichung benötigen einen eigenen ausdrücklichen Auftrag; Git-Merge und Deployment sind getrennte Vorgänge.
- Öffentliche Release-/itch.io-Texte in englischem Markdown vorbereiten; 💚 bleibt die vereinbarte Kennzeichnung. Secret-URL-Tokens nicht in öffentliche Dokumentation schreiben.
- Übertragbare AGK-Erkenntnisse mit Revision, Evidenz und offenen Fragen vormerken; Knowledge-Base-TODO oder andere Repositories nur mit eigener Freigabe ändern. Projektbeobachtung nicht als allgemeines Engine-Verhalten ausgeben.
