# Pipeline (staging + prod) in ein eigenes Repo übernehmen

[`scripts/setup-webapp.sh`](../scripts/setup-webapp.sh) übernimmt die **Technik** dieser Lösung in ein anderes
TicTacTest-Repo: Frontend, OpenTofu-Modul mit `staging` und `prod`, Release- und Deploy-Workflows mit Gates,
Smoke-Tests und Umgebungsprüfungen.

**Nicht** übernommen werden Dokumentation (`environments.md`, `deployment.md`, Testkonzept) und Abnahmeprotokolle –
die sind Teil der eigenen Arbeit. Mitgeliefert wird nur die Vorlage `docs/abnahme/TEMPLATE.md`.
Wer das Skript verwendet, muss erklären können, was es tut (siehe Tabelle unten und die Kommentare in den Dateien).

## Voraussetzungen

| Was | Prüfen mit |
|---|---|
| Git Bash / Linux / WSL / Devcontainer | `bash --version` |
| OpenTofu ≥ 1.6 | `tofu version` |
| GitHub CLI, eingeloggt im **eigenen** Account | `gh auth status` |
| Learner Lab gestartet (grüner Punkt) | – |
| Credentials aus *AWS Details → AWS CLI: Show* in `~/.aws/credentials` | `aws sts get-caller-identity` (falls AWS CLI vorhanden) |
| Build erzeugt `build/libs/tictactest-<version>.jar` | `build.gradle`: `archiveBaseName = 'tictactest'`, `version = project.findProperty('projVersion') ?: '1.0.0'` |
| Release-Workflow baut zusätzlich `tictactest-frontend-<version>.zip` und `checksums.txt` | wird mit `release.yml` mitgeliefert |

## Ablauf

```bash
# beide Repos nebeneinander klonen
git clone https://github.com/MrCodeBS/450-tictactest-mvk.git
git clone https://github.com/<user>/<repo>.git

450-tictactest-mvk/scripts/setup-webapp.sh copy   <repo>             # Dateien kopieren (Bestehendes wird gesichert)
450-tictactest-mvk/scripts/setup-webapp.sh infra  <repo>             # staging + prod aufbauen (je "yes" bestätigen)
450-tictactest-mvk/scripts/setup-webapp.sh github <repo>             # Environments, Variablen, Secrets, prod-Schutz

cd <repo>
git add -A && git commit -m "feat: staging/prod-Pipeline" && git push
git tag v1.0.0 && git push origin v1.0.0                              # Release -> automatisch staging
```

Danach: Abnahme auf staging durchführen, Protokoll `docs/abnahme/v1.0.0.md` (aus `TEMPLATE.md`) auf `main`
committen, dann **Actions → Deploy → Run workflow → Use workflow from: Tags → v1.0.0**, Umgebung **prod** →
Gates → **Review deployments** → Freigabe.

## Was das Skript macht

| Schritt | Aktion |
|---|---|
| `copy` | Kopiert `frontend/`, `iac/modules/tictactest/`, `iac/envs/{staging,prod}/` (nur `main.tf`, `outputs.tf`, Lockfile – kein State), `iac/update-github-env.sh`, die Workflows `release.yml`, `deploy.yml`, `env-demo.yml`, `iac.yml` und die Skripte `detect-changes.sh`, `smoke-test.sh`, `env-checks.sh`. Ergänzt `.gitignore` (State, tfvars) und `.gitattributes` (Server-Skripte immer LF). Vorhandene Dateien landen in `.webapp-backup-<datum>/`. |
| `infra [staging\|prod]` | `tofu init` + `tofu apply` je Umgebung (eigener State in `iac/envs/<env>/`), wartet bis `/version.txt` antwortet. |
| `github` | Legt die Environments `staging` und `prod` an und setzt deren Variablen aus `tofu output` (`update-github-env.sh`), setzt `AWS_REGION` und die drei AWS-Secrets (Werte werden nie angezeigt) und schützt `prod`: Required Reviewer = eingeloggte Person, kein Admin-Bypass, Deployments nur von Tags `v*`. |

## Wichtig

- **Secrets laufen pro Learner-Lab-Session ab.** Neue Werte in `~/.aws/credentials`, dann
  `setup-webapp.sh github <repo>` erneut – oder die drei Secrets von Hand ersetzen (nur den Wert nach dem `=`).
  Vor einer prod-Freigabe zuerst die Secrets erneuern, dann freigeben (die Secrets werden erst nach der Freigabe gelesen).
- `terraform.tfstate` bleibt lokal bei der Person, die `infra` ausgeführt hat – nicht committen, nicht löschen.
- Vor `tofu destroy` die beiden Buckets leeren (CloudFormation löscht nur leere Buckets). Nach `destroy`/`apply`
  `setup-webapp.sh github <repo>` erneut ausführen (neue IDs und URLs).
- Zwei laufende Instanzen verbrauchen doppelt Budget – ausserhalb der Arbeit das Lab beenden.
