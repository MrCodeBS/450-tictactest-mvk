#!/usr/bin/env bash
# Ermittelt, welche Teile sich gegenueber der Version geaendert haben, die in der
# ZIELUMGEBUNG laeuft (Auftrag 324-1 Szenario B, 324-3 Teil 3).
#
#   scripts/detect-changes.sh <ziel-tag> <laufendes-backend> <laufendes-frontend>
#   z. B. scripts/detect-changes.sh v1.8.0 1.6.0 1.6.0
#
# Ausgabe (GitHub-Output-Format):
#   backend=true|false
#   frontend=true|false
#
# Laeuft in der Umgebung keine bekannte Version (leer, "not-deployed", Tag existiert nicht),
# wird der Teil deployt. Funktioniert in beide Richtungen (Rollback = aelterer Ziel-Tag).
set -euo pipefail

TARGET="${1:?Usage: detect-changes.sh <ziel-tag> <backend-version> <frontend-version>}"
RUN_BACKEND="${2:-}"
RUN_FRONTEND="${3:-}"

# Pfade, die das Jar beeinflussen
BACKEND_PATHS=(src/main build.gradle settings.gradle gradle.properties gradle gradlew gradlew.bat)
# Pfade, die das Frontend-Archiv beeinflussen
FRONTEND_PATHS=(frontend)

changed() { # <laufende-version> <pfade...>
  local running="$1"; shift
  local from="v${running}"
  if [ -z "$running" ] || ! git rev-parse -q --verify "refs/tags/${from}" >/dev/null; then
    echo "  laufend='${running:-?}' -> unbekannt, deployen" >&2
    echo true; return
  fi
  if [ "$from" = "$TARGET" ]; then
    echo "  laufend=${from} == Ziel -> nichts zu tun" >&2
    echo false; return
  fi
  if git diff --quiet "$from" "$TARGET" -- "$@"; then
    echo "  ${from}..${TARGET}: keine Aenderung" >&2
    echo false
  else
    echo "  ${from}..${TARGET}: geaendert" >&2
    git diff --name-only "$from" "$TARGET" -- "$@" | sed 's/^/    /' >&2
    echo true
  fi
}

echo "Backend (laeuft: ${RUN_BACKEND:-?}):" >&2
B=$(changed "$RUN_BACKEND" "${BACKEND_PATHS[@]}")
echo "Frontend (laeuft: ${RUN_FRONTEND:-?}):" >&2
F=$(changed "$RUN_FRONTEND" "${FRONTEND_PATHS[@]}")

echo "backend=$B"
echo "frontend=$F"
