#!/usr/bin/env bash
# Uebertraegt die OpenTofu-Outputs einer Umgebung in das gleichnamige GitHub Environment.
# Nach jedem "tofu apply" ausfuehren, das Werte aendert (z. B. nach destroy/apply).
#
#   iac/update-github-env.sh staging
#   iac/update-github-env.sh prod
#
# Voraussetzung: GitHub CLI "gh" eingeloggt (gh auth login), Rechte auf das Repo.
# Setzt nur Variablen (nicht geheim). Die AWS-Credentials bleiben Repository-Secrets,
# weil im Learner Lab beide Umgebungen im selben Konto liegen.
set -euo pipefail

ENV_NAME="${1:?Usage: update-github-env.sh <staging|prod>}"
case "$ENV_NAME" in staging|prod) ;; *) echo "Umgebung muss staging oder prod sein" >&2; exit 1 ;; esac
DIR="$(cd "$(dirname "$0")/envs/$ENV_NAME" && pwd)"

# Environment anlegen (idempotent; Schutzregeln fuer prod werden im Web-UI gepflegt)
gh api --method PUT "repos/{owner}/{repo}/environments/$ENV_NAME" >/dev/null

out() { (cd "$DIR" && tofu output -raw "$1"); }
for pair in INSTANCE_ID:instance_id ARTIFACTS_BUCKET:artifacts_bucket FRONTEND_BUCKET:frontend_bucket \
            FRONTEND_URL:frontend_url VERSION_URL:version_url; do
  name="${pair%%:*}"; output="${pair##*:}"
  value="$(out "$output")"
  gh variable set "$name" --env "$ENV_NAME" --body "$value"
  echo "  $ENV_NAME: $name=$value"
done

gh variable list --env "$ENV_NAME"
