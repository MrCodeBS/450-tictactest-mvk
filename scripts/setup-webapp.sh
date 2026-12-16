#!/usr/bin/env bash
# =============================================================================
# setup-webapp.sh - TicTacTest-Pipeline (staging + prod) in ein anderes Repo uebernehmen
#
# Uebernimmt die TECHNIK: Frontend, OpenTofu (Modul + staging/prod), Workflows
# (Release -> staging, Promotion -> prod mit Gates), Smoke-Tests und Umgebungspruefungen.
# Uebernimmt KEINE Dokumentation und keine Abnahmeprotokolle - die schreibt jede:r selbst.
#
# Usage:
#   scripts/setup-webapp.sh copy   <ziel-repo>                 # Dateien ins Ziel-Repo kopieren
#   scripts/setup-webapp.sh infra  <ziel-repo> [staging|prod]  # tofu init + apply (Standard: beide)
#   scripts/setup-webapp.sh github <ziel-repo>                 # Environments, Variablen, Secrets, prod-Schutz
#   scripts/setup-webapp.sh all    <ziel-repo>                 # alles nacheinander
#
# Voraussetzungen:
#   - git, tofu (OpenTofu >= 1.6), curl; fuer "github": gh CLI eingeloggt (gh auth login)
#   - Learner Lab gestartet, Credentials aus "AWS Details -> AWS CLI: Show"
#     in ~/.aws/credentials (oder AWS_SHARED_CREDENTIALS_FILE gesetzt)
#   - Ziel-Repo baut build/libs/tictactest-<version>.jar
#     (build.gradle: archiveBaseName = 'tictactest', version = project.findProperty('projVersion') ?: '1.0.0')
# =============================================================================
set -euo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CMD="${1:-}"
DEST="${2:-}"
ONLY_ENV="${3:-}"
ENVS=(staging prod)

die()  { echo "FEHLER: $*" >&2; exit 1; }
info() { echo -e "\n==> $*"; }
usage() { sed -n '2,20p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 1; }
need() { command -v "$1" >/dev/null 2>&1 || die "'$1' nicht gefunden - bitte installieren"; }

[ -n "$CMD" ] && [ -n "$DEST" ] || usage
[ -d "$DEST/.git" ] || die "$DEST ist kein Git-Repository"
DEST="$(cd "$DEST" && pwd)"
if [ -n "$ONLY_ENV" ]; then
  case "$ONLY_ENV" in staging|prod) ENVS=("$ONLY_ENV") ;; *) die "Umgebung muss staging oder prod sein" ;; esac
fi

# -----------------------------------------------------------------------------
copy_files() {
  info "Kopiere Pipeline-Dateien nach $DEST"

  # Bestehende Dateien sichern statt ueberschreiben
  local backup="$DEST/.webapp-backup-$(date +%Y%m%d-%H%M%S)"
  for f in frontend iac scripts .github/workflows/release.yml .github/workflows/deploy.yml \
           .github/workflows/env-demo.yml .github/workflows/iac.yml; do
    if [ -e "$DEST/$f" ]; then
      mkdir -p "$backup/$(dirname "$f")"
      cp -r "$DEST/$f" "$backup/$f"
      echo "  gesichert: $f -> ${backup#$DEST/}/$f"
    fi
  done

  # Frontend
  mkdir -p "$DEST/frontend"
  cp -r "$SRC/frontend/." "$DEST/frontend/"

  # OpenTofu: Modul komplett, pro Umgebung nur main.tf/outputs.tf/Lockfile
  # (kein State, keine Backups, keine migration.tf - die betrifft nur unsere alte Umgebung)
  mkdir -p "$DEST/iac/modules" "$DEST/iac/envs"
  cp -r "$SRC/iac/modules/tictactest" "$DEST/iac/modules/"
  for e in staging prod; do
    mkdir -p "$DEST/iac/envs/$e"
    cp "$SRC/iac/envs/$e/main.tf" "$SRC/iac/envs/$e/outputs.tf" "$DEST/iac/envs/$e/"
    [ -f "$SRC/iac/envs/$e/.terraform.lock.hcl" ] && cp "$SRC/iac/envs/$e/.terraform.lock.hcl" "$DEST/iac/envs/$e/"
  done
  cp "$SRC/iac/update-github-env.sh" "$DEST/iac/"

  # Workflows und Skripte
  mkdir -p "$DEST/.github/workflows" "$DEST/scripts"
  cp "$SRC/.github/workflows/"{release,deploy,env-demo,iac}.yml "$DEST/.github/workflows/"
  cp "$SRC/scripts/"{detect-changes,smoke-test,env-checks}.sh "$DEST/scripts/"
  chmod +x "$DEST/scripts/"*.sh "$DEST/iac/update-github-env.sh"

  # Abnahme: nur Vorlage und Erklaerung, keine fremden Protokolle
  mkdir -p "$DEST/docs/abnahme"
  cp "$SRC/docs/abnahme/README.md" "$SRC/docs/abnahme/TEMPLATE.md" "$DEST/docs/abnahme/"

  # Repo-Namen in der Vorlage ersetzen
  local remote
  remote="$(git -C "$DEST" remote get-url origin 2>/dev/null | sed -E 's#(git@github.com:|https://github.com/)##; s#\.git$##')"
  [ -n "$remote" ] && sed -i "s#MrCodeBS/450-tictactest-mvk#$remote#g" "$DEST/docs/abnahme/"*.md

  # .gitignore: State, Plans, tfvars, Backups nie committen
  local gi="$DEST/.gitignore"; touch "$gi"
  for p in '.webapp-backup-*/' '**/.terraform/*' '*.tfstate' '*.tfstate.*' '*.tfvars' '!*.tfvars.example' 'tfplan' '*.pem'; do
    grep -qxF "$p" "$gi" || echo "$p" >> "$gi"
  done

  # .gitattributes: Server-Skripte immer LF (sonst bricht user_data, wenn auf Windows ausgecheckt)
  local ga="$DEST/.gitattributes"; touch "$ga"
  for p in '*.sh text eol=lf' '*.tftpl text eol=lf' 'iac/modules/tictactest/files/* text eol=lf'; do
    grep -qxF "$p" "$ga" || echo "$p" >> "$ga"
  done
  # Bereits mit CRLF kopierte Dateien sofort auf LF bringen
  find "$DEST/iac/modules/tictactest" "$DEST/scripts" -type f \( -name '*.sh' -o -name '*.tftpl' -o -path '*/files/*' \) \
    -exec sed -i 's/\r$//' {} +

  echo "  fertig. Pruefen mit: git -C \"$DEST\" status"
  echo "  Die Dokumentation (environments.md, deployment.md, Testkonzept) schreibst du selbst."
}

# -----------------------------------------------------------------------------
create_infra() {
  need tofu; need curl
  for e in "${ENVS[@]}"; do
    info "[$e] tofu init + apply in $DEST/iac/envs/$e"
    ( cd "$DEST/iac/envs/$e"
      tofu init -input=false
      tofu apply -input=false   # fragt nach Bestaetigung ("yes")
      local url; url="$(tofu output -raw version_url)"
      info "[$e] warte, bis die Instanz eingerichtet ist (cloud-init, ca. 2-3 min)"
      for _ in $(seq 1 40); do
        if v="$(curl -fs -m 5 "$url")"; then echo "  [$e] bereit: version.txt = $v"; break; fi
        sleep 10
      done
      tofu output frontend_url
    )
  done
}

# -----------------------------------------------------------------------------
setup_github() {
  need gh
  gh auth status >/dev/null 2>&1 || die "gh nicht eingeloggt - zuerst: gh auth login"
  cd "$DEST"

  for e in "${ENVS[@]}"; do
    info "[$e] Environment + Variablen aus tofu output"
    bash iac/update-github-env.sh "$e"
  done

  info "Repository-Variable AWS_REGION (fuer beide Umgebungen gleich)"
  gh variable set AWS_REGION --body "us-east-1"

  info "Repository-Secrets aus der AWS-Credentials-Datei (Werte werden nicht angezeigt)"
  local credfile="${AWS_SHARED_CREDENTIALS_FILE:-$HOME/.aws/credentials}"
  for k in aws_access_key_id aws_secret_access_key aws_session_token; do
    local val
    val="$(sed -n "/^\[default\]/,/^\[/{s/^$k[[:space:]]*=[[:space:]]*//p}" "$credfile" | head -n1 | tr -d '\r')"
    [ -n "$val" ] || die "$k nicht in $credfile gefunden"
    printf '%s' "$val" | gh secret set "$(echo "$k" | tr '[:lower:]' '[:upper:]')"
  done

  info "Schutz fuer prod: Required Reviewer (du), kein Admin-Bypass, nur Tags v*"
  local uid; uid="$(gh api user --jq .id)"
  printf '{"reviewers":[{"type":"User","id":%s}],"prevent_self_review":false,"can_admins_bypass":false,"deployment_branch_policy":{"protected_branches":false,"custom_branch_policies":true}}' "$uid" \
    | gh api -X PUT "repos/{owner}/{repo}/environments/prod" --input - >/dev/null
  if ! gh api "repos/{owner}/{repo}/environments/prod/deployment-branch-policies" --jq '.branch_policies[].name' | grep -qx 'v\*'; then
    gh api -X POST "repos/{owner}/{repo}/environments/prod/deployment-branch-policies" -f name='v*' -f type=tag >/dev/null
  fi
  echo "  prod: Reviewer gesetzt, Deployments nur von Tags v*"

  info "Kontrolle"
  for e in staging prod; do echo "  [$e]"; gh variable list --env "$e" | sed 's/^/    /'; done
  echo "  [Repository-Secrets]"; gh secret list | sed 's/^/    /'

  info "Naechste Schritte"
  cat <<EOF
  1. Committen und pushen:
       git -C "$DEST" add -A && git -C "$DEST" commit -m "feat: staging/prod-Pipeline" && git -C "$DEST" push
  2. Release taggen -> landet automatisch auf staging:
       git -C "$DEST" tag v1.0.0 && git -C "$DEST" push origin v1.0.0
  3. Abnahme auf staging, Protokoll docs/abnahme/v1.0.0.md (Vorlage TEMPLATE.md) auf main committen
  4. Promotion: Actions -> Deploy -> Run workflow -> "Use workflow from: Tags -> v1.0.0", Umgebung prod
     -> Gates -> Freigabe (Review deployments) -> prod
  Learner-Lab-Secrets laufen pro Session ab: neue Werte -> "$0 github $DEST" erneut (oder von Hand).
EOF
}

# -----------------------------------------------------------------------------
case "$CMD" in
  copy)   copy_files ;;
  infra)  create_infra ;;
  github) setup_github ;;
  all)    copy_files; create_infra; setup_github ;;
  *)      usage ;;
esac
