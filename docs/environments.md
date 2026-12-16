# Umgebungskonzept TicTacTest (dev → staging → prod)

> Aufträge **324-1** (Warum mehrere Umgebungen?) und **324-2** Teile 1–3 (staging und prod aufbauen).
> Promotion-Bedingungen (Quality Gates): siehe [Testkonzept, Abschnitt „Promotion-Regeln“](../testkonzept.md#92-promotion-regeln-dev--staging--prod).
> Deployment-Details und Secrets-Konzept: [deployment.md](deployment.md).

Legende in diesem Dokument: ✅ **umgesetzt** · 📝 **nur konzeptionell** (noch nicht gebaut, gilt als Regel bzw. Ziel)

## Stand heute (16. Dezember 2026)

| Umgebung | Wo | URL | Version (Backend / Frontend) |
|---|---|---|---|
| **dev** | Devcontainer / lokal | `localhost` | lokaler Build |
| **CI** | GitHub Actions, kurzlebig | – | jeder Push |
| **staging** | AWS, `iac/envs/staging` | <http://tictactest-staging-buckets-frontend-xpju9zedatl9.s3-website-us-east-1.amazonaws.com> | siehe Versionsabfrage |
| **prod** | AWS, `iac/envs/prod` | <http://tictactest-prod-buckets-frontend-6aa57w3kiuhm.s3-website-us-east-1.amazonaws.com> | siehe Versionsabfrage |

---

# Teil A – Auftrag 324-1: Umgebungskonzept

## 1. Wozu mehrere Umgebungen?

### 1.1 Was gehört bei uns alles zur AWS-Umgebung?

| Bestandteil | Bei TicTacTest (staging bzw. prod) |
|---|---|
| **Infrastruktur** | EC2-Instanz (t2.micro, Amazon Linux 2023) mit Elastic IP, Security Group, CloudFormation-Stack mit zwei Buckets (privat: Jars, öffentlich: Frontend als S3 Static Website), Instance Profile `LabInstanceProfile`. Auf der Instanz: Corretto 25, nginx, ttyd 1.7.7, systemd-Dienst `tictactest`. Beschrieben in [`iac/modules/tictactest`](../iac/modules/tictactest). |
| **Konfiguration** | `config.js` im Frontend-Bucket (URL der Web-Konsole, von OpenTofu geschrieben), `/etc/tictactest/infra.env` (Region, Artefakt-Bucket, `MAX_CLIENTS`), Tags `Environment`, Ressourcennamen `tictactest-<env>-…`, GitHub Variables (Instanz-ID, Buckets, URLs). |
| **Artefakt** | Jar `tictactest-<v>.jar` und `tictactest-frontend-<v>.zip` aus dem GitHub-Release; auf der Instanz `/opt/tictactest/releases/<v>/`, aktive Version in `/etc/tictactest/app.env`. |
| **Daten** | Heute keine fachlichen Daten (kein Spielstand). Technisch: Logs im Journal der Instanz, Release-Jars im Artefakt-Bucket, OpenTofu-State **lokal** (`iac/envs/<env>/terraform.tfstate`). |
| **Personen** | Wir (Entwicklung/Betrieb, AWS-Zugang über Learner Lab), Lehrperson (Abnahme), Spielerinnen und Spieler (nur Frontend + Web-Konsole). |

### 1.2 Welche Probleme aus den Web-App-Aufträgen hätte eine zweite Umgebung verhindert – und welche nicht?

| Problem aus Web-App-Auftrag 2/3 | Mit staging verhindert? |
|---|---|
| Rollback-Bug: `aws s3 sync` ersetzte gleich grosse, „ältere“ Frontend-Dateien nicht (Deploy #1) | **Ja** – wäre auf staging aufgefallen, bevor Spielende ein halbes Frontend sehen. |
| Smoke-Test-Bug (`mktemp`-Rechte 0700) beim ersten Deploy | **Ja**, bzw. hat schon das Deploy-Skript abgefangen; staging hätte es vor prod gezeigt. |
| Ein Release mit kaputtem Backend wäre sofort für alle live | **Ja** – das ist der Hauptzweck. |
| Learner-Lab-SCP verbietet `GetBucketObjectLockConfiguration` | **Nein** – betrifft alle Umgebungen gleich (Konto-Einschränkung). |
| Abgelaufene / falsch eingetragene Secrets | **Nein** – gleiche Credentials für beide Umgebungen (gleiches Konto). |
| Tag-Push löste keinen Workflow aus | **Nein** – Problem der Pipeline, nicht der Zielumgebung. |
| CRLF-Zeilenenden in `user_data` (Windows-Checkout, siehe Teil B) | **Teilweise** – staging und prod haben denselben Code; aufgefallen ist es beim Aufbau von prod. |

### 1.3 Warum genügt es nicht, lokal oder im Devcontainer zu prüfen?

Lokal ist **nicht wie prod**: anderes Betriebssystem (Windows/Devcontainer statt Amazon Linux), andere Java-Version (lokal 21, Server Corretto 25), kein nginx, keine S3-Website, kein `config.js` von OpenTofu, kein systemd, kein CORS zwischen zwei Origins, kein Instance Profile. Und lokal läuft meist ein **lokaler Build**, nicht das Release-Artefakt. Genau unsere Fehler (Zeilenenden, S3-Sync, Dateirechte, Netzwerk) treten lokal gar nicht auf.

### 1.4 Warum testet man nicht einfach direkt auf prod?

Fehler treffen dort sofort echte Nutzende; Tests verändern bzw. verschmutzen echte Daten (Rangliste, Spielstände); Lasttests oder Experimente können prod lahmlegen; ein kaputter Release ist bis zum Rollback öffentlich sichtbar; und man kann nie gefahrlos „etwas ausprobieren“.

### 1.5 Wer arbeitet wo, wer bemerkt Fehler?

| Umgebung | Wer arbeitet dort | Wer bemerkt einen Fehler |
|---|---|---|
| dev | Entwickler:innen (jede:r eigene) | die Entwicklerin selbst, Unit-Tests |
| CI | niemand direkt, die Pipeline | Pipeline (rot), Commit-Autor:in per Mail |
| staging | Team, Tester:innen, Lehrperson bei der Abnahme | Smoke-Test/Versionsprüfung der Pipeline, Tester:innen bei der Abnahme |
| prod | Spielerinnen und Spieler | im schlechtesten Fall die Spielenden (Meldung) – darum Monitoring 📝 und Versionsprüfung ✅ |

### 1.6 Was wird mit mehreren Umgebungen komplizierter?

1. **Doppelte Infrastruktur**: aufbauen, aktualisieren, Kosten (zwei Instanzen = doppeltes Learner-Lab-Budget), aufräumen.
2. **Mehr Konfiguration**: Werte pro Umgebung (URLs, Instanz-ID, Buckets) in OpenTofu-State und GitHub – Verwechslungsgefahr.
3. **Mehrere Versionen gleichzeitig**: staging und prod laufen auf unterschiedlichen Versionen; Änderungserkennung „seit letztem Tag“ stimmt nicht mehr (Szenario B).
4. **Hotfixes** brauchen einen eigenen Weg an main vorbei (Szenario C).
5. **State und Migration**: getrennte States, Umbau der bestehenden Umgebung (Teil B).

### 1.7 Genügt manchmal eine einzige Umgebung?

Ja: Prototypen, Lernprojekte, interne Tools mit wenigen Nutzenden, Demos – überall wo ein Ausfall billig ist und ein Rollback schneller ist als der Aufwand einer zweiten Umgebung. Auch reine statische Seiten mit Preview-Deployments pro Pull Request (Vercel/Netlify) kommen ohne dauerhaftes staging aus.

### 1.8 Ergebnisse aus dem Plenum

> 📝 *Im Unterricht ergänzen.* Unsere drei wichtigsten Gründe für das Plenum:
> 1. Ein fehlerhafter Release trifft nicht sofort die Spielenden (Abnahme auf staging).
> 2. Das **gleiche Artefakt** wird produktionsnah geprüft (anders als lokal).
> 3. Isolation: Experimente, Neuaufbau, Infrastruktur-Änderungen zuerst auf staging.
>
> Was komplizierter wird: mehrere Versionen gleichzeitig → Änderungserkennung und Hotfix-Weg müssen neu gedacht werden.

---

## 2. Umgebungsmatrix

| Kriterium | dev | staging | prod |
|---|---|---|---|
| **Zweck** | entwickeln, ausprobieren | Release prüfen und abnehmen, bevor Spielende ihn sehen; Infrastruktur-Änderungen zuerst testen | Spielbetrieb für echte Nutzende |
| **Wer benutzt die Umgebung?** | jede:r Entwickler:in für sich | Team, Tester:innen, Lehrperson (Abnahme) | Spielerinnen und Spieler |
| **Wo läuft sie?** | Devcontainer, lokal (ttyd lokal, `python -m http.server`) | AWS, `iac/envs/staging` (bestehende Umgebung übernommen) ✅ | AWS, `iac/envs/prod` (neu) ✅ |
| **Was wird deployt?** | lokaler Build (`gradlew jar`) bzw. Dateien aus `frontend/` | **Release-Artefakt** (Jar + Frontend-Zip aus dem GitHub-Release) ✅ | **dasselbe** Release-Artefakt, das auf staging abgenommen wurde ✅ (heute von Hand) |
| **Was löst ein Deployment aus?** | die Entwicklerin selbst (manuell) | ein Release (Tag `v*`) ✅ | manuelle Promotion: Run workflow vom Release-Tag, Gates + Freigabe ✅ (324-3) |
| **Debug-Ausgaben, Fehlermeldungen, Log-Level** | alles, Stacktraces in der Konsole | wie prod, zusätzlich ausführlichere Logs (INFO/DEBUG) im Journal erlaubt 📝 | nur WARN/INFO; keine Stacktraces oder internen Infos nach aussen (`server_tokens off` ✅) 📝 |
| **Daten** (falls Spielstände/Rangliste) | Testdaten, dürfen jederzeit verloren gehen, kein Backup | Testdaten bzw. anonymisierte Kopie, dürfen zurückgesetzt werden, kein Backup | echte Daten, dürfen **nicht** verloren gehen: tägliches Backup, S3-Versioning, Wiederherstellung getestet 📝 |
| **Zugriff** (App, Logs, Shell) | nur die Entwicklerin | App: Team + Tester:innen; Logs/Shell: Team über SSM ✅ | App: alle; Logs: Betrieb; Shell nur im Notfall über SSM, **kein** SSH ✅ (Port 22 zu); Deploy nur nach Freigabe ✅ |
| **Grösse der Infrastruktur** | Laptop | t2.micro, **gleich wie prod** (Produktionsnähe) ✅ | t2.micro ✅; real: grösser bzw. mehrere Instanzen hinter Load Balancer 📝 |
| **Darf jederzeit abgebaut werden?** | ja | ja, nach Absprache im Team (im Isolationstest gemacht ✅) | **nein** – Schutz gegen versehentliches `destroy` 📝 |
| **Woran erkennt man die Umgebung?** | URL `localhost`, Frontend-Version `dev` | Namen `tictactest-staging-…`, Tag `Environment=staging` ✅, URL enthält `staging` ✅; Hinweis „STAGING“ im Frontend aus `config.js` ✅ | Namen `tictactest-prod-…`, Tag `Environment=prod` ✅, URL enthält `prod` ✅ |
| *eigene Zeile:* **OpenTofu-State** | keiner | `iac/envs/staging/terraform.tfstate`, lokal ✅ | `iac/envs/prod/terraform.tfstate`, getrennt ✅; real: Remote-Backend mit Locking 📝 |
| *eigene Zeile:* **Secrets / Zugangsdaten** | keine bzw. eigene | Learner-Lab-Credentials als Repository-Secret (gleiches Konto) ✅ | gleiche Credentials (Lab-Einschränkung) ✅; real: eigenes Konto / eigene OIDC-Rolle 📝 |
| *eigene Zeile:* **Kosten / Laufzeit** | gratis | Instanz stoppen, wenn nicht gearbeitet wird | läuft während der Abgabe; im Lab sonst ebenfalls stoppen |
| *eigene Zeile:* **Prüfung nach Deployment** | manuell | Smoke-Test auf der Instanz, Smoke-Tests von aussen, Prüfsumme, Umgebungsprüfungen ✅ | Smoke-Tests, Prüfsumme, Umgebungsprüfungen ✅ + Monitoring/Alarm 📝 |
| *eigene Zeile:* **Wer darf deployen?** | jede:r | Pipeline (automatisch bei Tag) ✅ | nur nach Gates + Freigabe durch Required Reviewer (GitHub Environment `prod`, nur Tags `v*`) ✅ |

### Vergleich mit einer anderen Gruppe

> 📝 *Im Unterricht ergänzen:* Unterschiede zur Matrix der anderen Gruppe, übernommene Zeilen.

### 2.1 Was muss auf staging und prod identisch sein?

- **Artefakt**: exakt dasselbe Jar und Frontend-Zip (gleiche SHA-256 aus `checksums.txt`). Nie für prod neu bauen.
- **Betriebssystem und Laufzeit**: Amazon Linux 2023, Corretto 25, ttyd 1.7.7 (gleiche Prüfsumme), nginx, systemd-Unit, Deploy-Skript – alles aus **demselben Modul** ✅.
- **Netzwerk-Aufbau**: Elastic IP, nur Port 80 offen, nginx vor ttyd, S3-Website + CORS ✅.
- **Deploy-Ablauf**: gleiche Skripte, gleiche Prüfungen ✅.

### 2.2 Was darf oder muss sich unterscheiden – und woher kommt der Unterschied?

| Unterschied | Quelle |
|---|---|
| URLs, Instanz-ID, Bucket-Namen, `config.js` | **Infrastruktur** (OpenTofu-Outputs) |
| Namen und Tags (`staging`/`prod`) | **Konfiguration** im Root-Modul (`environment = …`) |
| Instanzgrösse, `MAX_CLIENTS` | **Konfiguration** (Modul-Variablen, pro Umgebung setzbar) |
| Laufende Version (prod hinkt hinterher) | **Deployment** (`app.env`, nicht Infrastruktur) |
| Log-Level, „STAGING“-Banner 📝 | **Konfiguration** (`infra.env` bzw. `config.js`), **nie** im Artefakt |
| Zugriff, Freigaben, Backup 📝 | **Infrastruktur** + GitHub-Environment-Regeln |

### 2.3 Wie verhindern wir, dass jemand aus Versehen auf prod testet?

- ✅ Unterschiedliche, sprechende Namen und URLs (`…-staging-…` vs. `…-prod-…`), Tag `Environment`.
- ✅ Getrennte Verzeichnisse und States: `tofu` wirkt nur auf das Verzeichnis, in dem man steht.
- ✅ Sichtbarer Hinweis „STAGING“ im Frontend (aus `config.js`, geprüft in den Umgebungsprüfungen).
- ✅ Pipeline: prod nur über Gates + Freigabe (GitHub Environment `prod` mit Required Reviewers, nur Tags `v*`); die Umgebungsprüfungen kontrollieren, dass `config.js` zur Umgebung gehört.
- 📝 Im echten Betrieb: getrennte AWS-Konten bzw. Rollen pro Umgebung – mit staging-Credentials kann man prod gar nicht erreichen.

---

## 3. Szenarien

Notation: `main` = Stand des Branches, Versionen = Backend/Frontend gleich, sofern nicht anders angegeben.

### Szenario A – Normale Promotion

| Schritt | main | dev | staging | prod |
|---|---|---|---|---|
| Ausgangslage | v1.2.0 + 3 Commits | lokal | v1.2.0 | v1.2.0 |
| Tag `v1.3.0` auf main | v1.3.0 | lokal | v1.2.0 | v1.2.0 |
| Release-Workflow: Build, Tests, GitHub-Release | v1.3.0 | lokal | **v1.3.0** (automatisch) | v1.2.0 |
| ◆ Entscheid 1: Abnahme auf staging bestanden | v1.3.0 | lokal | v1.3.0 | v1.2.0 |
| ◆ Entscheid 2: Freigabe Promotion → Deploy prod | v1.3.0 | lokal | v1.3.0 | **v1.3.0** |

- **Artefakt**: Jar `tictactest-1.3.0.jar` und `tictactest-frontend-1.3.0.zip` aus dem GitHub-Release. Für prod wird **nicht** neu gebaut: nur das auf staging geprüfte Artefakt (gleiche Prüfsumme) beweist etwas. Ein neuer Build könnte andere Abhängigkeiten, einen anderen Compiler oder sogar anderen Code enthalten.
- **Auslöser**: Push → nur CI. Tag `v*` → Release + automatisches Deployment nach staging. prod → **manueller Knopf** (workflow_dispatch / Freigabe im Environment), erst nach bestandener Prüfung.
- **Entscheidungspunkte** (◆): (0) CI grün vor dem Tag, (1) Prüfungen + Abnahme auf staging, (2) Freigabe für prod, (3) Versionsprüfung nach dem prod-Deployment. *Was* geprüft wird und *wer* entscheidet: [Testkonzept – Promotion-Regeln](../testkonzept.md#92-promotion-regeln-dev--staging--prod).

### Szenario B – Abgelehnter Release

| Schritt | main | staging | prod |
|---|---|---|---|
| Ausgangslage | v1.2.0 | v1.2.0 | v1.2.0 |
| v1.3.0 (nur Backend) → staging | v1.3.0 | **B 1.3.0** / F 1.2.0 | 1.2.0 |
| ◆ Abnahme v1.3.0 **abgelehnt** | v1.3.0 | B 1.3.0 / F 1.2.0 | 1.2.0 |
| Korrektur + Frontend-Änderung, Tag v1.4.0 | v1.4.0 | **B 1.4.0 / F 1.4.0** | 1.2.0 |
| ◆ Abnahme v1.4.0 ok → Promotion | v1.4.0 | 1.4.0 | **B 1.4.0 / F 1.4.0** |

- Nach prod muss **beides**: prod steht auf 1.2.0 und hat die Backend-Änderung (inkl. Korrektur) nie bekommen.
- Unsere Änderungserkennung vergleicht mit dem **vorherigen Tag** (v1.3.0 → v1.4.0: nur Frontend). Für staging stimmt das, weil v1.3.0 dort lief; für prod wäre das **falsch** (Backend würde fehlen).
- Künftig: vergleichen mit der **Version, die in der Zielumgebung läuft** – z. B. `curl <VERSION_URL>` (Backend) und `<FRONTEND_URL>/version.txt` (Frontend) → `git diff v<deployed>..v<neu>` pro Teil. Regel für die Promotion nach prod: im Zweifel **immer beide Teile** deployen (idempotent, gleiches Artefakt) – Änderungserkennung nur als Optimierung.

### Szenario C – Hotfix

Ausgangslage: prod v1.2.0 (Fehler gemeldet), staging v1.3.0 in Abnahme, main hat unfertige Commits für v1.4.0.

| Schritt | main | Branch `hotfix/1.2` | staging | prod |
|---|---|---|---|---|
| Ausgangslage | v1.3.0 + WIP | – | v1.3.0 | v1.2.0 ❌ |
| Branch vom prod-Tag | v1.3.0 + WIP | ab **v1.2.0** | v1.3.0 | v1.2.0 |
| Fix committen, Tag **v1.2.1** auf dem Hotfix-Branch | v1.3.0 + WIP | v1.2.1 | v1.3.0 | v1.2.0 |
| Release v1.2.1 → **staging** (Abnahme v1.3.0 pausiert) | v1.3.0 + WIP | v1.2.1 | **v1.2.1** | v1.2.0 |
| ◆ Hotfix-Prüfung ok → prod | v1.3.0 + WIP | v1.2.1 | v1.2.1 | **v1.2.1** ✅ |
| Fix nach main (Merge / Cherry-pick) | + Fix | – | v1.2.1 | v1.2.1 |
| v1.3.0 enthält den Fix nicht → **v1.3.1** = v1.3.0 + Fix → staging | v1.3.1 | – | **v1.3.1** | v1.2.1 |
| ◆ Abnahme v1.3.1 → prod | | | v1.3.1 | **v1.3.1** |

```mermaid
gitGraph
  commit id: "…"
  commit id: "release" tag: "v1.2.0"
  branch hotfix/1.2
  checkout main
  commit id: "feature A"
  commit id: "feature B" tag: "v1.3.0"
  commit id: "WIP 1.4.0"
  checkout hotfix/1.2
  commit id: "fix: Absturz bei Eingabe" tag: "v1.2.1"
  checkout main
  merge hotfix/1.2 id: "merge hotfix"
  commit id: "release" tag: "v1.3.1"
  commit id: "WIP 1.4.0 (2)"
```

1. **Von welchem Stand aus?** Vom Tag, der auf prod läuft: `v1.2.0`. Fix auf main + neuer Release würde den ungeprüften v1.3.0 und die unfertigen v1.4.0-Commits nach prod bringen.
2. **Versionsnummer**: Patch-Version **v1.2.1** (SemVer: Bugfix, kompatibel). Tag auf dem Hotfix-Branch `hotfix/1.2`, nicht auf main.
3. **Wo testen?** Möglichkeiten:

   | Option | Vorteil | Nachteil |
   |---|---|---|
   | staging kurz mit v1.2.1 belegen (**gewählt**) | produktionsnah, keine Zusatzkosten, gleicher Ablauf | Abnahme von v1.3.0 wird unterbrochen; danach v1.3.x erneut auf staging deployen |
   | zusätzliche, kurzlebige Hotfix-Umgebung (`iac/envs/hotfix`) | staging bleibt unberührt | Aufbau dauert (~5 min), doppelte Kosten, Konfiguration in GitHub nötig |
   | nur lokal / CI testen und direkt nach prod | schnell | nicht produktionsnah – genau das wollen wir vermeiden |

   Danach: staging bekommt **v1.3.1** (= v1.3.0 + Fix), die Abnahme läuft weiter.
4. **Zurück nach main**: Hotfix-Branch nach main mergen (oder Fix-Commit cherry-picken). Vergisst man das, enthält der nächste Release (v1.3.x/v1.4.0) den Fehler wieder → **Regression auf prod** bei der nächsten Promotion.
5. **In v1.3.0?** v1.3.0 ist gebaut und unveränderlich. Er darf **ohne Fix nicht** nach prod (würde den Fehler wiederbringen). Stattdessen v1.3.1 = v1.3.0 + Fix.
6. **Was im heutigen Prozess geht davon aus, dass jeder Tag auf main liegt?** (Vermutungen, Prüfung in 324-3)
   - `release.yml` triggert auf jeden Tag `v*` – auch auf dem Hotfix-Branch ✅ vermutlich ok.
   - `detect-changes.sh`: `git describe … "${TAG}^"` findet auf dem Hotfix-Branch `v1.2.0` als Vorgänger ✅; aber Szenario B-Problem für prod bleibt.
   - GitHub markiert v1.2.1 als **„Latest release“**, obwohl v1.3.0 neuer ist → `make_latest: false` für Hotfixes nötig.
   - `CHANGELOG.md` auf main kennt v1.2.1 erst nach dem Merge.
   - Release-Body verlinkt `main/CHANGELOG.md` → falscher Stand für Hotfix-Tags.

**Vergleich Vorgehen** (Recherche: hotfix branch, GitFlow, trunk-based, fix forward):

| Vorgehen | Idee | Für uns |
|---|---|---|
| **GitFlow** | `develop`, `release/*`, `hotfix/*`, `main` = prod | zu schwergewichtig für ein Zwei-Personen-Projekt mit einem Release pro Woche |
| **Trunk-based + Fix forward** | alles auf main, Fehler mit dem nächsten Release beheben | geht nur, wenn main jederzeit releasebar ist (Feature Flags) – bei uns liegen unfertige Commits auf main |
| **Trunk-based + Hotfix-Branch ab Tag** (**gewählt**) | normal auf main; nur im Notfall `hotfix/<major.minor>` ab dem prod-Tag, danach zurück nach main | leichtgewichtig, passt zu Tag-basierten Releases |

### Szenario D – Rollback oder Hotfix?

| | Rollback auf v1.3.x | Hotfix (v1.4.1) |
|---|---|---|
| Wann | Fehler ist neu in v1.4.0 und v1.3.x war gut; keine inkompatiblen Daten-Änderungen | Fehler gab es schon vorher, oder Rollback unmöglich (Datenformat, Sicherheitslücke in allen Versionen) |
| Schneller | **Rollback** (~1–2 min, Artefakt existiert schon) | braucht Code, Review, Build, Prüfung |
| Riskanter | gering, wenn Daten kompatibel | höher: neuer, ungeprüfter Code unter Zeitdruck |

**Technischer Ablauf Rollback** ✅ (in Web-App-Auftrag 3 getestet): Deploy-Workflow mit `tag = v1.3.x`, **beide** Teile angehakt → Jar `v1.3.x` aus dem Release in den Artefakt-Bucket der Zielumgebung, `tictactest-deploy 1.3.x` per SSM, Frontend-Zip per `s3 sync` (vorher `touch`). Änderungserkennung wird umgangen (manueller Deploy deployt immer beides). Danach weicht die Umgebung vom „letzten Tag“ ab → der nächste automatische Vergleich muss mit der **laufenden** Version rechnen (siehe Szenario B).

**Mit gespeicherten Spielständen**: Hat v1.4.0 das Datenformat geändert (Migration), kann v1.3.x die neuen Daten evtl. nicht lesen → Rollback zerstört bzw. blockiert Daten. Gegenmittel: Migrationen **rückwärtskompatibel** (expand/contract: erst neues Feld zusätzlich schreiben, altes erst später entfernen), Backup vor jeder prod-Migration, Down-Migration testen. Sonst bleibt nur der Hotfix (fix forward).

---

## 4. Unser Ablauf (verbindliche Regeln)

### 4.1 Promotion-Ablauf

```mermaid
flowchart LR
  dev["dev<br/>lokaler Build"] -->|Push| ci["CI<br/>Build + Tests"]
  ci -->|"◆ CI grün<br/>Tag v* auf main"| rel["GitHub-Release<br/>Jar + Frontend-Zip<br/>(einmal gebaut)"]
  rel -->|automatisch| stg["staging<br/>Smoke-Test + Versionsprüfung"]
  stg -->|"◆ Abnahme bestanden<br/>(Testkonzept)"| gate{"Freigabe<br/>Required Reviewer"}
  gate -->|"manuell<br/>gleiches Artefakt"| prod["prod<br/>Smoke-Test + Versionsprüfung"]
  prod -->|"◆ Prüfung fehlgeschlagen"| rb["Rollback<br/>vorherige Version"]
```

### 4.2 Branching und Tagging

| Regel | |
|---|---|
| Entwicklung | auf `main` (kurzlebige Feature-Branches erlaubt, Merge nach grüner CI) |
| Release-Tags | `vMAJOR.MINOR.PATCH` auf **main** (normale Releases) |
| Hotfix-Branches | `hotfix/<MAJOR.MINOR>` (z. B. `hotfix/1.2`), erstellt **vom prod-Tag** |
| Hotfix-Tags | Patch-Version auf dem Hotfix-Branch (`v1.2.1`) |
| Rückführung | Hotfix-Branch per Merge-Commit nach main (bei Konflikten: Cherry-pick des Fix-Commits); danach Branch löschen |
| Laufende Abnahme | erhält den Fix als neue Patch-Version (`v1.3.1`), alte Version (`v1.3.0`) darf nicht nach prod |

### 4.3 Hotfix-Weg

```mermaid
flowchart TD
  bug["Fehlermeldung von prod"] --> cut["git switch -c hotfix/1.2 v1.2.0"]
  cut --> fix["Fix + Test (lokal, CI)"]
  fix --> tag["Tag v1.2.1 auf hotfix/1.2"]
  tag --> stg["Release → staging<br/>(Abnahme v1.3.0 pausiert)"]
  stg -->|"◆ Hotfix-Prüfung ok"| prod["Promotion v1.2.1 → prod"]
  prod --> back["Merge hotfix/1.2 → main"]
  back --> next["v1.3.1 = v1.3.0 + Fix → staging<br/>Abnahme fortsetzen"]
```

### 4.4 Rollback

- **Wohin**: auf die letzte Version, die in **dieser** Umgebung erfolgreich lief (prod-Historie unter GitHub *Deployments*).
- **Wie**: Deploy-Workflow (`workflow_dispatch`) mit dem alten Tag, Backend **und** Frontend. Kein Neubau, keine Infrastruktur-Änderung.
- **Wann statt Hotfix**: siehe Szenario D. Danach Ursache auf staging nachstellen und mit neuem Release beheben.

---

# Teil B – Auftrag 324-2: staging und prod aufbauen (Teile 1–3)

## 5. Ansatz wählen

| Ansatz | State | Versehentliches `tofu destroy` in der falschen Umgebung | Übernahme der bestehenden Umgebung |
|---|---|---|---|
| **Modul + Verzeichnis pro Umgebung** (**gewählt**) | eine Datei pro Verzeichnis (`envs/staging`, `envs/prod`) | man muss explizit im prod-Verzeichnis stehen; der Pfad steht im Prompt. `prevent_destroy` könnte man im Root-Modul nur für prod setzen 📝 | State-Datei ins neue Verzeichnis kopieren, Adressen `aws_x.y` → `module.tictactest.aws_x.y` verschieben (`moved` bzw. `tofu state mv`) |
| Root-Modul + `.tfvars` pro Umgebung | **ein** State, wenn man nicht aufpasst! (`-state=` bzw. Backend-Key pro Umgebung nötig) | Hoch: gleicher Befehl, nur andere `-var-file` – falsche Datei = falsche Umgebung, oder beide teilen sich einen State | sehr einfach (nichts verschieben), aber die Gefahr bleibt dauerhaft |
| Workspaces | pro Workspace getrennt (`terraform.tfstate.d/prod`) | mittel: der aktive Workspace ist unsichtbarer Zustand – `tofu workspace select prod` vergessen = falsche Umgebung | bestehender State wird zum `default`-Workspace; `default` als staging verwirrend, Umbenennen nur über `state pull/push` |

**Entscheid: Modul + Verzeichnis pro Umgebung.** Die Umgebung steckt im **Pfad** (sichtbar, nicht vergessbar), jede Umgebung hat ihren eigenen State und kann eigene Root-Einstellungen (Instanzgrösse, später `prevent_destroy`, eigenes Backend) haben, und die Ressourcen sind trotzdem nur einmal beschrieben. Der kleine Mehraufwand (zwei kurze `main.tf`/`outputs.tf`) ist bewusst in Kauf genommen.

```
iac/
├── modules/tictactest/        # alle Ressourcen, nur einmal beschrieben
│   ├── main.tf  s3.tf  outputs.tf  variables.tf  versions.tf
│   ├── user_data.yaml.tftpl
│   └── files/                 # nginx, systemd, Deploy-/Start-Skripte (LF!)
└── envs/
    ├── staging/  main.tf  outputs.tf  migration.tf  (terraform.tfstate, nicht in Git)
    └── prod/     main.tf  outputs.tf                (terraform.tfstate, nicht in Git)
```

## 6. Bestehende Umgebung wird staging (9. Dezember 2026)

Vorgehen:

1. **State gesichert**: Kopie nach `~/tofu-state-backup/staging-before-migration-*.tfstate` (ausserhalb des Repos).
2. Code umgebaut (Modul + `envs/`), State-Datei nach `iac/envs/staging/` verschoben, `environment = "staging"`.
3. `moved`-Blöcke für alle 12 Ressourcen in [`migration.tf`](../iac/envs/staging/migration.tf).
4. **`tofu plan` geprüft – und nicht sofort angewendet**, weil er mehr wollte als erwartet:

| Plan-Befund | Ursache | Entscheid |
|---|---|---|
| `aws_instance` **must be replaced** (`ami … forces replacement`) | `data.aws_ami` liefert das neueste Amazon-Linux-Image; AWS hat seit dem 25.11. ein neues publiziert. Ein latenter Fehler – jedes `apply` hätte die Instanz ersetzt. | **Nicht** in Kauf genommen: `lifecycle { ignore_changes = [ami] }`. Image-Updates werden bewusst mit `-replace` gemacht. |
| Website-Konfig, Bucket-Policy, Public-Access-Blocks, `config.js` **must be replaced** | Der Tag-Wechsel `dev → staging` aktualisiert den CloudFormation-Stack; dessen Outputs (Bucket-Namen) sind während des Plans „known after apply“ → alles, was davon abhängt, wird als Ersatz geplant. | Zweistufig: zuerst nur den Stack aktualisieren (`-target`), danach sind die Namen bekannt und es bleibt nur ein Tag-Update. |
| `-target` verweigert: *Moved resource instances excluded by targeting* | OpenTofu erlaubt `-target` nicht, solange `moved`-Blöcke offen sind. | Adressen mit **`tofu state mv`** explizit verschoben (12×). Die `moved`-Blöcke bleiben als Dokumentation (jetzt No-op). |
| Security Group **must be replaced** (`tictactest-dev-sg` → `tictactest-staging-sg`) | Name ist ForceNew. | **In Kauf genommen**: Name soll die Umgebung zeigen. Mit `create_before_destroy` (neue Gruppe zuerst). |
| CloudFormation-Stack `tictactest-dev-buckets` | Umbenennen wäre ForceNew → **neue Buckets = neue Frontend-URL**. | **Nicht** umbenannt: Modul-Variable `bucket_stack_name = "tictactest-dev-buckets"` nur für staging, Zuordnung über Tag `Environment=staging`. |

5. Ergebnis `tofu apply`: **3 added, 3 changed, 3 destroyed** – Security Group + 2 Regeln neu, Tags an Instanz, EIP und `config.js` aktualisiert. Instanz-ID, Elastic IP, Buckets und **alle URLs unverändert**; `tofu plan` danach: *No changes*.
6. **Befund**: Während des Applys war staging **~20 s nicht erreichbar** (Probe: `200 … 000 ×10 … 200`). `create_before_destroy` stand nur auf der Security Group, nicht auf den beiden Regeln → die alte Port-80-Regel wurde zuerst gelöscht. Behoben: `create_before_destroy` auch auf den Regeln (Modul).

## 7. prod aufbauen und Isolation nachweisen

### 7.1 prod

`cd iac/envs/prod && tofu init && tofu apply` → **12 Ressourcen**, alle mit `tictactest-prod-…` und `Environment=prod`:

| Output | prod |
|---|---|
| Frontend | <http://tictactest-prod-buckets-frontend-6aa57w3kiuhm.s3-website-us-east-1.amazonaws.com> |
| Web-Konsole | <http://ec2-52-204-110-144.compute-1.amazonaws.com/> |
| Versionsabfrage | <http://ec2-52-204-110-144.compute-1.amazonaws.com/version.txt> |

**Befund beim ersten Deploy**: `tictactest-deploy: cannot execute: required file not found`. Ursache: Git für Windows checkt mit `core.autocrlf=true` aus → die Server-Skripte hatten **CRLF**; OpenTofu bettet sie byte-genau in `user_data` ein → Shebang `#!/bin/bash\r`. Behoben mit `.gitattributes` (`*.sh`, `*.tftpl`, `iac/modules/tictactest/files/*` → `eol=lf`) und `tofu apply -replace=module.tictactest.aws_instance.tictactest_server` (cloud-init läuft nur beim ersten Boot; EIP blieb gleich).

**Manuelles Deployment** (wie Web-App-Auftrag 2, Release-Assets mit `sha256sum -c` geprüft): Jar **1.4.0** per S3 + SSM (`tictactest-deploy 1.4.0` → Smoke-Test ok), Frontend **1.5.0** per `s3 sync --delete --exclude config.js`. → **prod = staging = Backend 1.4.0 / Frontend 1.5.0.**

### 7.2 Isolation: staging ab- und wieder aufbauen, prod läuft weiter

| Zeit | Aktion | prod-Backend | prod-Frontend |
|---|---|---|---|
| 09:19 | Probe startet (alle 5 s) | 200 | 200 |
| 09:19–09:20 | staging-Buckets geleert, `tofu destroy` in `envs/staging` → *11 destroyed* | 200 | 200 |
| direkt danach | `tofu plan` in `envs/prod` | *No changes* | |
| 09:20–09:24 | `tofu apply` in `envs/staging` → *12 added*, Deploy 1.4.0 / 1.5.0 | 200 | 200 |
| **Summe** | 35 Messungen | **35 × 200** | 34 × 200, 1 × Timeout (3 s) |

Der eine Frontend-Timeout (09:20:26) betraf den **prod-Bucket**, der vom staging-Destroy nicht berührt wird (anderer Stack, anderer State); 20 direkt folgende Anfragen lieferten alle 200 – ein einzelner langsamer S3-Request, kein Isolationsproblem.

Beim Neuaufbau hat staging die Übernahme-Ausnahme verloren: Der Stack heisst jetzt regulär `tictactest-staging-buckets`, die Variable `bucket_stack_name` wird nicht mehr gesetzt. Neue staging-Werte:

| Output | staging (neu) |
|---|---|
| Frontend | <http://tictactest-staging-buckets-frontend-xpju9zedatl9.s3-website-us-east-1.amazonaws.com> |
| Web-Konsole | <http://ec2-44-216-175-201.compute-1.amazonaws.com/> |
| Instanz | `i-0e2992621a2d10811` |

**Nach einem Neuaufbau anzupassen** (staging): GitHub Variables `INSTANCE_ID`, `ARTIFACTS_BUCKET`, `FRONTEND_BUCKET`, `FRONTEND_URL`, `VERSION_URL` aus `tofu output -raw github_variables`, Link im README, Version erneut deployen. Automatisierung pro Environment (`gh variable set --env`) folgt in Teil 4.

### 7.3 Regeln von Teil 3 – Checkliste

| Regel | Umsetzung |
|---|---|
| Getrennter State | ✅ `envs/staging/terraform.tfstate` und `envs/prod/terraform.tfstate`; `destroy` in staging hat prod nicht berührt |
| Eindeutige Namen und Tags | ✅ `tictactest-<env>-sg`, `-eip`, `-server`, `-buckets`; Tag `Environment` über `default_tags` im Root-Modul |
| Keine Copy-Paste-Infrastruktur | ✅ alle Ressourcen in `modules/tictactest`; Root-Module enthalten nur Provider, Umgebungsname, Grösse und Outputs |
| Deployment erstellt keine Infrastruktur | ✅ unverändert: Deploy = S3 + SSM, `tofu plan` danach jeweils *No changes* |
| Keine Zugangsdaten/State im Repo | ✅ `*.tfstate`, `*.tfvars` in `.gitignore`; Credentials nur lokal bzw. als GitHub Secret |
| Kosten | Zwei t2.micro laufen parallel → Instanzen stoppen, wenn nicht gearbeitet wird |

### 7.4 Weiterführung (324-2 Teil 4, 324-3)

- **324-2 Teil 4 erledigt**: GitHub Environments `staging` und `prod` mit gleichnamigen Environment Variables, Deploy-Job mit `environment:`, Demo-Workflow `env-demo.yml`, Skript `iac/update-github-env.sh` – siehe [deployment.md 9.3](deployment.md#93-github-environments-variablen-und-secrets-324-2-teil-4).
- **324-2 Teil 5 (optional) teilweise**: STAGING-Hinweis aus `config.js` ✅, kein SSH auf prod ✅ (Port 22 zu, geprüft in `env-checks.sh`), keine Versionsnummer von nginx ✅. Nicht umgesetzt: `prevent_destroy` nur für prod (im Modul nicht per Variable steuerbar – ginge nur über einen eigenen Ressourcen-Block im prod-Root-Modul), S3-Versioning für prod.
- **324-3 erledigt**: Promotion mit Gates und Freigabe, Hotfix-Weg, Rollback, Nachweis – siehe [deployment.md 9](deployment.md#9-zwei-umgebungen-staging-und-prod-aufträge-324-2-teil-4-und-324-3).
