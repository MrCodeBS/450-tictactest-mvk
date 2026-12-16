#!/usr/bin/env bash
# Smoke-Tests nach jedem Deployment (Auftrag 324-3 Teil 2).
# Nur lesende HTTP-Anfragen - veraendert nichts in der Umgebung.
#
#   scripts/smoke-test.sh <frontend-url> <version-url> <erwartetes-backend> <erwartetes-frontend> [report.md]
#
# Prueft:
#   1. Frontend erreichbar (index.html, HTTP 200, bindet config.js und app.js ein)
#   2. Frontend meldet die erwartete Version (version.txt)
#   3. Web-Konsole erreichbar (ttyd-Seite ueber nginx, HTTP 200)
#   4. Backend meldet die erwartete Version (/version.txt)
# Exit-Code != 0, sobald eine Pruefung fehlschlaegt.
set -uo pipefail

FRONTEND_URL="${1:?frontend-url}"; VERSION_URL="${2:?version-url}"
EXP_BACKEND="${3:?erwartetes backend}"; EXP_FRONTEND="${4:?erwartetes frontend}"
REPORT="${5:-/dev/null}"
CONSOLE_URL="${VERSION_URL%/version.txt}/"
FRONTEND_URL="${FRONTEND_URL%/}"

FAIL=0
row() { echo "| $1 | $2 | $3 |" >> "$REPORT"; echo "[$2] $1 - $3"; [ "$2" = "OK" ] || FAIL=1; }
get() { curl -fsS --max-time 10 --retry 5 --retry-delay 3 --retry-all-errors "$1"; }

{
  echo "### Smoke-Tests"
  echo
  echo "| Pruefung | Ergebnis | Detail |"
  echo "|---|---|---|"
} >> "$REPORT"

# 1. Frontend erreichbar und vollstaendig
if HTML=$(get "$FRONTEND_URL/"); then
  if grep -q 'src="config.js"' <<<"$HTML" && grep -q 'src="app.js"' <<<"$HTML"; then
    row "Frontend erreichbar ($FRONTEND_URL)" OK "HTTP 200, config.js + app.js eingebunden"
  else
    row "Frontend erreichbar ($FRONTEND_URL)" FEHLER "index.html bindet config.js/app.js nicht ein"
  fi
else
  row "Frontend erreichbar ($FRONTEND_URL)" FEHLER "nicht erreichbar"
fi

# 2. Frontend-Version
FV=$(get "$FRONTEND_URL/version.txt" | tr -d '[:space:]' || true)
[ "$FV" = "$EXP_FRONTEND" ] && row "Frontend-Version" OK "$FV" || row "Frontend-Version" FEHLER "erwartet $EXP_FRONTEND, gemeldet '${FV}'"

# 3. Web-Konsole
if CON=$(get "$CONSOLE_URL"); then
  grep -qi 'ttyd\|xterm' <<<"$CON" && row "Web-Konsole erreichbar ($CONSOLE_URL)" OK "HTTP 200, ttyd-Seite" \
    || row "Web-Konsole erreichbar ($CONSOLE_URL)" FEHLER "Antwort ist keine ttyd-Seite"
else
  row "Web-Konsole erreichbar ($CONSOLE_URL)" FEHLER "nicht erreichbar"
fi

# 4. Backend-Version
BV=$(get "$VERSION_URL" | tr -d '[:space:]' || true)
[ "$BV" = "$EXP_BACKEND" ] && row "Backend-Version" OK "$BV" || row "Backend-Version" FEHLER "erwartet $EXP_BACKEND, gemeldet '${BV}'"

echo >> "$REPORT"
exit $FAIL
