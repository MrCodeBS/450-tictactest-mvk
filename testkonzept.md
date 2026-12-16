# Testkonzept Tic-Tac-Toe

**Modul 450 – Applikationen testen**  
**Projekt:** TicTacTest  
**Autor:** Berner / 5IA23c / 5IA23f  
**Status:** Vollständig aktualisiert (Stand: November 2026)

---

## 1. Ziel und Testziele

Das Testkonzept stellt die korrekte, robuste und sichere Funktion der Tic-Tac-Toe-Spiellogik sowie der Konsolen-Benutzerinteraktion sicher.

### Hauptziele:
1. **Regelkonformität & Spiellogik:** Korrekte Erkennung von Siegen (horizontal, vertikal, diagonal) und Unentschieden.
2. **Robustheit & Fehlertoleranz:** Saubere Behandlung ungültiger und böswilliger Eingaben ohne Abstürze (`NumberFormatException`, `NoSuchElementException`).
3. **Schutz vor Denial-of-Service (DoS):** Absicherung aller Test- und Spielabläufe durch strikte Timeouts (`@Timeout`), um Endlosschleifen zu verhindern.
4. **Unschlagbarer Computer-Gegner:** Verifikation des `PerfectPlayer` (Minimax), der nachweislich niemals verliert.
5. **Hohe Testabdeckung & Testqualität:** Einhaltung des **90-%-Branch-Coverage-Gates** in JaCoCo und Validierung der Teststärke durch **Mutation Testing (PITest)**.

---

## 2. Testumfang und Testobjekte

Im Testumfang befinden sich alle Kernkomponenten:
- `TicTacToeMain.isWin(Stone[] board, Stone color)`: Alle 8 Gewinnkombinationen sowie Nicht-Gewinnlagen.
- `TicTacToeMain.play(TicTacToePlayer xPlayer, TicTacToePlayer oPlayer)`: Gesamter Spielablauf, Zugvalidierung, Abbrüche, Unentschieden und Siegerückgabe.
- `TicTacToeMain.toString(Stone[] board)`: Formatierung der Konsolenansicht.
- `GreedyPlayer`: Naive Zugstrategie (erstes freies Feld von oben links).
- `PerfectPlayer`: Optimale Minimax-Zugstrategie.
- `HumanPlayer`: Interaktive Konsoleneingabe mit Input-Validierung und Dependency Injection.
- `TicTacToePlayer.Stone`: Enum-Logik (`opponent()`).

---

## 3. Teststufen und Testarchitektur (Testpyramide)

```mermaid
flowchart TD
    E2E[End-to-End-Tests: JUnit Pioneer Console I/O & Timeouts]
    PROP[Property-based Testing: jqwik Invarianten]
    INTEG[Integrationstests: Spielverläufe & Player-Kombinationen]
    UNIT[Unit-Tests: Parametrisierte Tests mit TestFixtures & AssertJ]

    UNIT --> INTEG
    INTEG --> PROP
    PROP --> E2E
```

### Stufe 1: Unit-Tests (Basis)
- Isolierte Methodenprüfung mit JUnit 5 (`@Test`, `@ParameterizedTest`, `@MethodSource`).
- Testdaten werden strukturiert über `TicTacToeTestFixtures.board(...)` bereitgestellt.
- Aussagekräftige Assertions mit **AssertJ** (`assertThat(...)`).

### Stufe 2: Integrationstests
- Zusammenspiel zweier unterschiedlicher Spieler-Typen in `TicTacToeMain.play()`.
- Simulation kompletter Runden (Gewinn X, Gewinn O, Remis).

### Stufe 3: Property-based Testing (jqwik)
- Zufallsbasierte Generierung hunderter Spielfelder und Zustände.
- Überprüfung von Invarianten:
  - Jeder Zug eines Spielers landet auf einem gültigen, zuvor freien Feld (`0..8`).
  - Ein Sieg erfordert zwingend mindestens 3 Steine der jeweiligen Farbe.
  - Das Invertieren des Gegners ist selbst-invertierend (`s.opponent().opponent() == s`).

### Stufe 4: End-to-End-Tests (JUnit Pioneer)
- Vollständiger Konsolen-Durchlauf mit simuliertem Benutzerinput über `@StdIo`, `@StdIn` und `@StdOut`.
- Prüfung echter `main()`-Aufrufe und Terminal-Ausgaben.

---

## 4. Testfälle

### 4.1 Unit- & Integrationstests (`TicTacToeMainTest`, `PerfectPlayerTest`)

| ID | Bereich | Testfall-Beschreibung | Erwartetes Ergebnis | Status |
|---|---|---|---|---|
| TC-01 | Gewinnerkennung | Horizontale Reihen (Reihe 0, 1, 2) mit `Stone.CROSS` / `CIRCLE` | `isWin() == true` | Bestanden |
| TC-02 | Gewinnerkennung | Vertikale Spalten (Spalte 0, 1, 2) mit `Stone.CROSS` / `CIRCLE` | `isWin() == true` | Bestanden |
| TC-03 | Gewinnerkennung | Diagonale 1 (0, 4, 8) und Diagonale 2 (2, 4, 6) | `isWin() == true` | Bestanden |
| TC-04 | Gewinnerkennung | Leeres Spielfeld | `isWin() == false` | Bestanden |
| TC-05 | Gewinnerkennung | Voll belegtes Spielfeld ohne 3 in einer Reihe | `isWin() == false` | Bestanden |
| TC-06 | Gewinnerkennung | Gegner hat 3 in einer Reihe, abgefragt für eigene Farbe | `isWin() == false` | Bestanden |
| TC-07 | Spielablauf | Identische Spieler-Objekte übergeben | `IllegalArgumentException` | Bestanden |
| TC-08 | Spielablauf | Spieler liefert ungültigen negativen Index (`-1`) | `IllegalStateException` | Bestanden |
| TC-09 | Spielablauf | Spieler liefert ungültigen Index (`>= 9`) | `IllegalStateException` | Bestanden |
| TC-10 | Spielablauf | Spieler liefert bereits belegtes Feld | `IllegalStateException` | Bestanden |
| TC-11 | Spielablauf | Spieler X gewinnt horizontal | Sieger `Stone.CROSS` zurückgegeben | Bestanden |
| TC-12 | Spielablauf | Spieler O gewinnt vertikal | Sieger `Stone.CIRCLE` zurückgegeben | Bestanden |
| TC-13 | Spielablauf | Alle 9 Züge gespielt ohne 3er-Reihe | `null` (Unentschieden) zurückgegeben | Bestanden |
| TC-14 | GreedyPlayer | Freies Feld auf Position 1 wählen | Position 1 gewählt | Bestanden |
| TC-15 | GreedyPlayer | Aufruf auf voll belegtem Board | `IllegalStateException` | Bestanden |
| TC-16 | PerfectPlayer | Sofortiger Siegzug bei offener 2er-Reihe | Gewinnfeld wird gewählt | Bestanden |
| TC-17 | PerfectPlayer | Gegner-Sieg blockieren bei Bedrohung | Blockierfeld wird gewählt | Bestanden |
| TC-18 | PerfectPlayer | Spiel gegen `GreedyPlayer` als Startspieler | Sieg für `PerfectPlayer` (`CROSS`) | Bestanden |
| TC-19 | PerfectPlayer | Spiel gegen `GreedyPlayer` als Zweitspieler | Sieg oder Unentschieden (keine Niederlage) | Bestanden |
| TC-20 | PerfectPlayer | Spiel gegen zweiten `PerfectPlayer` | Garantiertes Unentschieden (`null`) | Bestanden |

---

### 4.2 End-to-End-Konsolentests mit JUnit Pioneer (`TicTacToeConsoleE2ETest`)

| ID | Szenario | Eingaben (`StdIn`) | Erwartetes Verhalten | Tatsächliches Verhalten |
|---|---|---|---|---|
| E2E-01 | Vollständiger Spielablauf: Mensch gewinnt | `"0\n3\n6\n"` | Human (X) setzt 0, 3, 6; Greedy (O) setzt 1, 2. X gewinnt vertikal. | Siegmeldung `...and the winner is: CROSS` erscheint im Konsolen-Output. |
| E2E-02 | Vollständiger Spielablauf: Computer gewinnt | `"4\n5\n"` | Greedy (X) setzt 0, 1, 2. Human (O) setzt 4, 5. Greedy gewinnt horizontal. | Siegmeldung `...and the winner is: CROSS` erscheint. |
| E2E-03 | Ungültige Eingaben & Böswilliger User-Input | `"invalid_text\n-5\n99\n4\n"` | System fängt Fehleingaben ab, gibt Fehlermeldungen aus und akzeptiert schliesslich die gültige `4`. | Fehlermeldungen werden ausgegeben; kein Crash; Zug 4 wird ausgeführt. |
| E2E-04 | Belegtes Feld ausgewählt | `"0\n4\n"` (Feld 0 besetzt) | Meldung `Position 0 is already occupied`, erneute Aufforderung. | Feld 4 wird erfolgreich gewählt. |
| E2E-05 | Full Entry-Point & DoS-Schutz | `"0\n3\n6\n"` | `TicTacToeMain.main()` startet, spielt ein Match durch und beendet innerhalb von 5 Sekunden. | Erfolgreich ausgeführt unter `@Timeout(5s)`. |

---

## 5. Dokumentation von Fehlern & Test-First-Behebung

### 5.1 Gefundener Fehler 1: `Scanner`-Closure-Bug in `HumanPlayer`
- **Symptom:** In der ursprünglichen Version wurde im `HumanPlayer.play()` ein `try (var scanner = new Scanner(System.in))` verwendet.
- **Fehlerursache:** Beim Verlassen des ersten Zuges schloss der `try-with-resources`-Block den `Scanner` und damit unweigerlich den darunterliegenden Stream `System.in`. In Runde 2 war `System.in` geschlossen, was zu einer `NoSuchElementException` führte.
- **Test-First-Behebung:**
  1. Testfall geschrieben, der zwei Züge hintereinander aufruft.
  2. Implementierung refaktoriert: `Scanner` wird als Instanzvariable gehalten und `System.in` nicht mehr geschlossen.
  3. Dependency Injection ergänzt: Konstruktor `HumanPlayer(InputStream in)` hinzugefügt, sodass Konsolentests ohne globale Manipulationen möglich sind.

### 5.2 Gefundener Fehler 2: Absturz bei nicht-numerischen Eingaben
- **Symptom:** Eingaben wie `"abc"` führten zu einem unkontrollierten Absturz mit `NumberFormatException`.
- **Behebung:** `try-catch`-Block um `Integer.parseInt()` innerhalb einer `while(true)`-Schleife mit benutzerfreundlicher Wiederholungsaufforderung.

---

## 6. Testabdeckung (Coverage) & Quality Gates

### 6.1 JaCoCo Code Coverage
Die Abdeckung wird bei jedem Build via JaCoCo ermittelt (`build.gradle` -> `jacocoTestReport`):
- **Instruction Coverage:** **99.5 %** (603 von 606 Instructions abgedeckt)
- **Branch Coverage:** **100.0 %** (118 von 118 Branches abgedeckt)
- **Line Coverage:** **99.0 %**

### 6.2 CI Quality Gate (`.github/scripts/coverage_gate.py`)
In GitHub Actions prüft das Gate bei jedem Pull Request:
1. Ist die **Branch Coverage >= 90.0 %**? (Kriterium aus Modul 450)
2. Ist die Testabdeckung im Vergleich zum `main`-Branch gleich geblieben oder gestiegen?
Fällt die Abdeckung unter 90 %, schlägt der PR-Status-Check fehl (`exit 1`).

---

## 7. Mutation Testing mit PITest

Mutation Testing prüft, ob die Tests inhaltlich Fehler erkennen, indem gezielt Operatoren mutiert werden (z. B. `<` zu `<=`, `true` zu `false`, mathematische Operatoren).

### Ausführung:
```bash
./gradlew pitest --no-daemon
```

### Ergebnisse (PITest Gregor Mutator Suite):
- **Mutations Generated:** 98 Mutanten
- **Mutations Killed:** 87 Mutanten
- **Mutation Coverage (Test Strength):** **89 %**
- **Line Coverage auf mutierten Klassen:** **100 %**
- **Ausgeführte Tests pro Mutation:** 2.54 Tests/Mutation

---

## 8. Fazit und Abnahmekriterien

Alle geforderten Kriterien für Modul 450 und 324 sind erfüllt:
- [x] Unit-Tests & Integrationstests vollständig vorhanden
- [x] Unschlagbarer `PerfectPlayer` (Minimax) implementiert und getestet
- [x] JUnit Pioneer E2E-Konsolentests mit DoS-Timeouts implementiert
- [x] Property-based Testing mit `jqwik` umgesetzt
- [x] Mutation Testing mit PITest erfolgreich integriert
- [x] 90 % Branch-Coverage-Gate im CI-Script aktiv (aktuell 100 % Branch Coverage)
- [x] Release-Prozess mit `CHANGELOG.md`, `RELEASE.md` und GitHub Action `.github/workflows/release.yml`

---

## 9. Teststufen pro Umgebung und Promotion-Regeln

> Ergänzung für die Umgebungen dev → staging → prod (Auftrag 324-1, Vorbereitung 450-1).
> Umgebungskonzept, Szenarien und Abläufe: [docs/environments.md](docs/environments.md).
> ✅ umgesetzt · 📝 konzeptionell (Ausbau in Auftrag 450-1/450-2 und 324-3)

### 9.1 Welche Tests laufen wo?

| Umgebung | Was wird getestet | Tests | Status |
|---|---|---|---|
| **dev** (lokal) | eigener Code während der Entwicklung | Unit-, Property- und E2E-Konsolentests (`./gradlew test`), Spiel lokal in ttyd | ✅ |
| **CI** (jeder Push) | jeder Commit auf jedem Branch | alle JUnit-/jqwik-/Pioneer-Tests, Branch-Coverage-Gate ≥ 90 %, IaC `tofu fmt` + `validate` für staging und prod | ✅ |
| **Release** (Tag `v*`) | das Artefakt, das ausgeliefert wird | Tests erneut, Build von Jar + Frontend-Zip, SHA-256 in `checksums.txt` | ✅ |
| **staging** | das **Release-Artefakt** in produktionsnaher Umgebung | Prüfsumme, Smoke-Test auf der Instanz (ganze Partie 0–8), Smoke-Tests von aussen (`scripts/smoke-test.sh`), SHA-256 des laufenden Jars, Umgebungsprüfungen (`scripts/env-checks.sh`) | ✅ |
| **staging – Abnahme** | Verhalten aus Sicht der Spielenden | Abnahme-Checkliste (9.3); 📝 automatisierter Browser-E2E-Test (Seite laden, Partie im Terminal spielen) | 📝 |
| **prod** | dass die Promotion geklappt hat | gleiche Prüfungen wie staging nach dem Deployment: Smoke-Tests, Prüfsumme des laufenden Jars, Umgebungsprüfungen (Report als Artefakt) | ✅ |
| **prod – Betrieb** | laufender Betrieb | 📝 Monitoring: Erreichbarkeit Frontend + `/version.txt` alle 5 min, Alarm bei Fehler | 📝 |

### 9.2 Promotion-Regeln (dev → staging → prod)

Ein Release darf nur weiter, wenn **alle** Bedingungen des Übergangs erfüllt sind. Es wird **nie** neu gebaut: Weitergereicht wird immer dasselbe Artefakt (gleiche SHA-256).

| Übergang | Bedingungen (Quality Gate) | Wer entscheidet | Umsetzung in der Pipeline |
|---|---|---|---|
| **dev → main** | CI grün: alle Tests, Branch-Coverage ≥ 90 %, `tofu fmt`/`validate` für staging und prod | Pipeline | **technisch**: `ci.yml` (Tests, `coverage_gate.py`), `iac.yml` (Matrix staging/prod). Merge trotz roter CI ist möglich → Branch-Protection wäre nötig (organisatorisch) |
| **main → Release (Tag)** | Tests auf dem getaggten Commit grün, `CHANGELOG.md` ergänzt, Version nach SemVer | Entwickler:in (setzt den Tag) | Tests: **technisch** (`release.yml` → `./gradlew test`, sonst kein Release). CHANGELOG/SemVer: **organisatorisch** |
| **Release → staging** | Release gebaut, Prüfsummen vorhanden | Pipeline (automatisch) | **technisch**: `release.yml` Job `deploy-staging` → `deploy.yml` (`environment: staging`); `sha256sum --check` vor dem Deployment |
| **Deployment staging gilt als erfolgreich** | Smoke-Test auf der Instanz (sonst bleibt alte Version aktiv), Smoke-Tests von aussen (Frontend, Web-Konsole, Versionen), SHA-256 des laufenden Jars = Release, Umgebungsprüfungen | Pipeline | **technisch**: `tictactest-deploy` (SSM), Schritte *Smoke-Tests*, *Same artifact*, *Umgebungspruefungen* in `deploy.yml`; Workflow rot bei Fehler. Nur bei Erfolg wird `staging-report-X.Y.Z.md` an den Release gehängt |
| **staging → prod** | 1. Deployment auf staging erfolgreich, 2. Abnahme-Checkliste (9.3) bestanden, 3. keine offenen Fehler mit Schweregrad „hoch“, 4. Freigabe durch die verantwortliche Person | Required Reviewer im GitHub Environment `prod` | 1. **technisch**: Gate 1 – `staging-report-X.Y.Z.md` muss am Release hängen. 2. **technisch** geprüft (Gate 2: `docs/abnahme/vX.Y.Z.md` auf `main` mit `**Ergebnis:** bestanden`), Durchführung der Abnahme **organisatorisch**. 3. **technisch**: Gate 3 – `gh issue list --label schweregrad:hoch`; Labeln **organisatorisch**. 4. **technisch**: Required Reviewers, kein Admin-Bypass, nur Tags `v*` |
| **Abgelehnter Release** | darf nie nach prod, auch nicht manuell | – | **technisch**: Gate 2 bricht bei `**Ergebnis:** abgelehnt` ab; der manuelle Weg (Run workflow, prod) läuft durch dieselben Gates |
| **Deployment prod gilt als erfolgreich** | gleiche Prüfungen wie staging | Pipeline | **technisch**: dieselben Schritte in `deploy.yml` mit `environment: prod` (inkl. „kein STAGING-Hinweis“). Rollback bei Fehler: **organisatorisch** (manuell, `docs/deployment.md` 9.7) |
| **Hotfix → prod** | wie staging → prod, verkürzte Abnahme: Fehler reproduziert, Regressionstest (vor Fix rot), behoben, Kernfälle | Required Reviewer | Gates + Freigabe **technisch** wie oben; Regressionstest rot-vor-grün und Branch ab prod-Tag **organisatorisch** (Notfall-Anleitung in `docs/deployment.md` 9.6) |

**Anpassung für 324-3:** Ursprünglich war „Freigabe durch eine zweite Person“ gefordert. Im Einzelprojekt ist die einzige Person gleichzeitig Auslösende und Freigebende; GitHub erlaubt das nur mit ausgeschaltetem *Prevent self-review*. Regel daher: Freigabe durch die verantwortliche Person (Required Reviewer), im Team zusätzlich *Prevent self-review* einschalten.

**Ablehnung**: Fällt ein Release auf staging durch, bleibt er auf staging (oder staging wird auf die prod-Version zurückgesetzt); er wird **nie** nach prod befördert. Die Korrektur kommt mit einer neuen Version, die alle Gates erneut durchläuft (Szenario B).

### 9.3 Abnahme-Checkliste staging

| # | Prüfung | Erwartet |
|---|---|---|
| 1 | Frontend öffnen | Seite lädt, Terminal eingebettet, Backend- und Frontend-Version entsprechen dem Release |
| 2 | Zug eingeben (`4` + Enter) | X erscheint, Computer antwortet mit O |
| 3 | Ungültige Eingabe (`x`, `9`, belegtes Feld) | Meldung, erneute Abfrage, kein Absturz |
| 4 | Partie zu Ende spielen | Gewinner- bzw. Unentschieden-Meldung; Gegner ist der in `main()` gesetzte Spieler |
| 5 | „Neue Runde“ | neue Partie startet (neue Verbindung) |
| 6 | Zwei Tabs gleichzeitig | zwei unabhängige Partien |
| 7 | Änderungen laut `CHANGELOG.md` | sichtbar bzw. nachvollziehbar |

Ergebnis (bestanden / abgelehnt mit Grund) wird in `docs/abnahme/vX.Y.Z.md` auf `main` festgehalten (Vorlage: `docs/abnahme/TEMPLATE.md`). Die freigebende Person findet den Link in der Job Summary des Gate-Jobs ✅.
