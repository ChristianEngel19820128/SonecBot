# SonecBot – Offene Fehler und Fehlerverdachte

Stand: 26.11.2026 · develop. Regeln: [AGENTS.md](AGENTS.md).
Vor automatisierten Prüfungen auf Dubletten prüfen. Keine automatische Codefreigabe. Behobene oder widerlegte Einträge nach Nachweis entfernen; Historie in Git. IDs erst nach geprüfter Zuordnung vergeben.

## Aktueller Stand

**Offener Entwicklerbefund (B03c/d, 10c427b):** Beim Abfangen von Flarak-Raketen sowie Bomber-Bomben durch eine Granate wird die erwartete Granatenexplosion nicht ausgelöst. Beide Fälle gemeinsam untersuchen; Quellbefund b9729e6: GrenadeCollideAll konsumiert die Granate in BestType 1–3 per GrenadeDelete statt GrenadeDestroy; das frühere Einzelexplosionsverhalten war ausdrücklich kommentiert. Entwickler hat Korrektur freigegeben. Jetzt ein gemeinsamer GrenadeDestroy-Aufruf nach jeder ausgewählten Kollision; bisherige Projektil-Explosion bleibt erhalten. Status: Korrektur eingecheckt, lokaler Regressionstest offen. Keine Regression gegenüber B03 nachgewiesen. Letzte präventive Recycling-Korrektur lokal AGK-bestanden (6/6 auf 985bde4, 26.11.2026); Nachweis in TECHNICAL.md und Git. Keine Aussage über Fehlerfreiheit des gesamten Spiels oder vollständige Langzeit-/HTML5-Abdeckung. Neue konkrete Befunde bei Bedarf nach obigen Regeln aufnehmen.
