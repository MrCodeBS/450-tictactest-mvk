#!/usr/bin/env bash
# Umgebungspruefungen (Auftrag 324-3 Teil 2 / 450-2): prueft Anforderungen aus der
# Umgebungsmatrix (docs/environments.md). Nur lesend, veraendert nichts.
#
#   scripts/env-checks.sh <umgebung> <frontend-url> <version-url> <report.md> <junit.xml>
#
# Schreibt einen Markdown-Report und einen JUnit-Report (Artefakt im Workflow).
set -uo pipefail

ENV_NAME="${1:?umgebung}"; FRONTEND_URL="${2%/}"; VERSION_URL="${3:?version-url}"
REPORT="${4:?report.md}"; JUNIT="${5:?junit.xml}"
HOST="$(sed -E 's#^https?://([^/:]+).*#\1#' <<<"$VERSION_URL")"
CASES=""; FAILS=0; N=0

check() { # <name> <ok:0|1> <detail>
  N=$((N+1))
  local name="$1" ok="$2" detail="$3"
  if [ "$ok" = 0 ]; then
    echo "| $name | OK | $detail |" >> "$REPORT"; echo "[OK] $name - $detail"
    CASES+="  <testcase classname=\"env.$ENV_NAME\" name=\"$name\"/>"$'\n'
  else
    FAILS=$((FAILS+1))
    echo "| $name | FEHLER | $detail |" >> "$REPORT"; echo "[FEHLER] $name - $detail"
    CASES+="  <testcase classname=\"env.$ENV_NAME\" name=\"$name\"><failure message=\"$detail\"/></testcase>"$'\n'
  fi
}
closed() { ! timeout 4 bash -c "</dev/tcp/$HOST/$1" 2>/dev/null; }

{
  echo "### Umgebungspruefungen ($ENV_NAME)"
  echo
  echo "| Pruefung | Ergebnis | Detail |"
  echo "|---|---|---|"
} >> "$REPORT"

CFG=$(curl -fsS --max-time 10 "$FRONTEND_URL/config.js" || true)

# 1. config.js gehoert zu dieser Umgebung (kein Mischen staging/prod)
grep -q "environment: \"$ENV_NAME\"" <<<"$CFG"; check "config.js nennt Umgebung '$ENV_NAME'" $? "$(grep -o 'environment: "[a-z]*"' <<<"$CFG" || echo 'fehlt')"
grep -q "$HOST" <<<"$CFG"; check "Frontend zeigt auf Web-Konsole dieser Umgebung" $? "$HOST"

# 2. Hinweis STAGING nur ausserhalb von prod (kommt aus der Konfiguration, nicht dem Artefakt)
if [ "$ENV_NAME" = "prod" ]; then
  ! grep -q 'showBanner: true' <<<"$CFG"; check "kein STAGING-Hinweis auf prod" $? "showBanner nicht gesetzt"
else
  grep -q 'showBanner: true' <<<"$CFG"; check "STAGING-Hinweis aktiv" $? "showBanner: true"
fi

# 3. Nur Port 80 offen: ttyd (7681) und SSH (22) von aussen geschlossen
closed 7681; check "ttyd-Port 7681 von aussen geschlossen" $? "$HOST:7681"
closed 22;   check "SSH-Port 22 von aussen geschlossen" $? "$HOST:22"

# 4. Keine internen Infos nach aussen
SERVER=$(curl -sSI --max-time 10 "$VERSION_URL" | tr -d '\r' | awk -F': ' 'tolower($1)=="server"{print $2}')
! grep -q '[0-9]' <<<"$SERVER"; check "nginx verraet keine Versionsnummer" $? "Server: ${SERVER:-?}"

# 5. Versionsabfrage mit CORS fuer das Frontend
curl -sSI --max-time 10 "$VERSION_URL" | grep -qi '^access-control-allow-origin: \*'; check "CORS-Header auf /version.txt" $? "Access-Control-Allow-Origin: *"

# 6. Oeffentlicher Bucket enthaelt keine internen Dateien
for f in terraform.tfstate .git/config checksums.txt; do
  code=$(curl -s -o /dev/null -w '%{http_code}' --max-time 10 "$FRONTEND_URL/$f")
  [ "$code" = 403 ] || [ "$code" = 404 ]; check "kein '$f' im Frontend-Bucket" $? "HTTP $code"
done

echo >> "$REPORT"
{
  echo '<?xml version="1.0" encoding="UTF-8"?>'
  echo "<testsuite name=\"env-checks-$ENV_NAME\" tests=\"$N\" failures=\"$FAILS\">"
  printf '%s' "$CASES"
  echo "</testsuite>"
} > "$JUNIT"

[ "$FAILS" = 0 ]
