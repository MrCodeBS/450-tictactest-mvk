# TicTacTest

Tic-Tac-Toe als Konsolen-Applikation (Modul 450: Testing), als Web-App in der Cloud betrieben (Modul 324: DevOps).

## Web-App

**▶ Spielen (prod): <http://tictactest-prod-buckets-frontend-6aa57w3kiuhm.s3-website-us-east-1.amazonaws.com>**

| | prod | staging |
|---|---|---|
| Frontend (S3 Static Website) | <http://tictactest-prod-buckets-frontend-6aa57w3kiuhm.s3-website-us-east-1.amazonaws.com> | <http://tictactest-staging-buckets-frontend-xpju9zedatl9.s3-website-us-east-1.amazonaws.com> |
| Web-Konsole (ttyd auf EC2) | <http://ec2-52-204-110-144.compute-1.amazonaws.com/> | <http://ec2-44-216-175-201.compute-1.amazonaws.com/> |
| Backend-Version | <http://ec2-52-204-110-144.compute-1.amazonaws.com/version.txt> | <http://ec2-44-216-175-201.compute-1.amazonaws.com/version.txt> |

Ein Release (Tag `v*`) landet automatisch auf **staging**; nach **prod** kommt er nach der Abnahme (siehe [Umgebungskonzept](docs/environments.md)).

> Läuft im AWS Learner Lab: erreichbar, solange eine Lab-Session läuft.

## Dokumentation

| Thema | Datei |
|---|---|
| Auftrag 1 – Web-Konsole, Frontend, Release-Assets | [docs/webkonsole.md](docs/webkonsole.md) |
| Auftrag 2 + 3 – Infrastruktur, Deployment, Secrets, Reflexion, Promotion | [docs/deployment.md](docs/deployment.md) |
| 324-1/324-2 – Umgebungen dev/staging/prod, Matrix, Szenarien, Promotion, Hotfix | [docs/environments.md](docs/environments.md) |
| Setup in ein eigenes Repo übernehmen (Skript) | [docs/setup-webapp.md](docs/setup-webapp.md) |
| IaC-Grundlagen (OpenTofu, EC2) | [IAC.md](IAC.md) |
| Release-Prozess | [RELEASE.md](RELEASE.md), [CHANGELOG.md](CHANGELOG.md) |
| Testkonzept inkl. Promotion-Regeln (M450) | [testkonzept.md](testkonzept.md) |

## Aufbau

```
src/                 Spiel (Backend, wird zum Jar)
frontend/            statische Webseite (plain HTML/CSS/JS)
iac/modules/         OpenTofu-Modul: EC2 + EIP + S3 + systemd/nginx/ttyd (einmal beschrieben)
iac/envs/            Root-Modul + State pro Umgebung (staging, prod)
scripts/             detect-changes.sh (was hat sich seit dem letzten Release geändert?)
.github/workflows/   ci.yml (jeder Push), release.yml (tag v*), deploy.yml (Release / manuell)
```

## Schnellstart

```bash
java -jar tictactest-<version>.jar     # lokal im Terminal spielen
git tag v1.2.0 && git push origin v1.2.0   # Release + automatisches Deployment der geänderten Teile
```
