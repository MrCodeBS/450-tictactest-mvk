# Abnahme vX.Y.Z auf staging

| | |
|---|---|
| Release | [vX.Y.Z](https://github.com/MrCodeBS/450-tictactest-mvk/releases/tag/vX.Y.Z) |
| staging-Report | `staging-report-X.Y.Z.md` am Release (Smoke-Tests, Umgebungsprüfungen) |
| Getestet am | JJJJ-MM-TT |
| Getestet von | Name |
| Backend / Frontend auf staging | X.Y.Z / X.Y.Z |

| # | Prüfung (Testkonzept 9.3) | Ergebnis | Bemerkung |
|---|---|---|---|
| 1 | Frontend öffnen: Terminal eingebettet, Versionen = Release | ✅ / ❌ | |
| 2 | Zug eingeben (`4` + Enter): X erscheint, Computer antwortet | ✅ / ❌ | |
| 3 | Ungültige Eingabe (`x`, `9`, belegtes Feld): Meldung, kein Absturz | ✅ / ❌ | |
| 4 | Partie zu Ende spielen: Ergebnis; Gegner = Spieler aus `main()` (PerfectPlayer, nicht schlagbar) | ✅ / ❌ | |
| 5 | „Neue Runde“ startet neue Partie | ✅ / ❌ | |
| 6 | Zwei Tabs: zwei unabhängige Partien | ✅ / ❌ | |
| 7 | Änderungen laut CHANGELOG sichtbar | ✅ / ❌ | |

**Ergebnis:** bestanden | abgelehnt

Begründung (bei Ablehnung):
