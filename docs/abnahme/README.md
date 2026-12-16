# Abnahmeprotokolle (staging)

Pro Release, der nach prod soll, gibt es hier eine Datei `vX.Y.Z.md` (Vorlage: [TEMPLATE.md](TEMPLATE.md)).
Die Checkliste stammt aus dem [Testkonzept, Abschnitt 9.3](../../testkonzept.md#93-abnahme-checkliste-staging).

Das **Gate 2** im Deploy-Workflow ([deploy.yml](../../.github/workflows/deploy.yml)) liest die Datei von `main`:

| Zeile im Protokoll | Wirkung |
|---|---|
| `**Ergebnis:** bestanden` | Promotion nach prod möglich (nach Freigabe) |
| `**Ergebnis:** abgelehnt` | Promotion nach prod **blockiert** – auch bei manuellem Deployment |
| Datei fehlt | Promotion blockiert (Abnahme noch nicht erfolgt) |

Protokolle werden nicht nachträglich geändert. Wird ein abgelehnter Release korrigiert, bekommt die Korrektur eine
**neue Version** mit eigenem Protokoll.
