#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
infra_dir="$repo_root/infra"

usage() {
  cat <<'USAGE'
Usage: scripts/deploy.sh [--infra-only | --code-only] [--yes]

Creates the Azure resources with Terraform, then deploys the store app by zip
deploy. Terraform asks you to approve the plan before it applies.

Options:
  --infra-only         Run Terraform only. Skip building and deploying code.
  --code-only          Deploy code only. Skip Terraform. Exits with code 2 if
                       Terraform has no outputs yet.
  --yes                Skip the approval prompt. Passes -auto-approve and
                       -input=false to terraform apply.
  --help               Show this help.

Needs an Azure CLI login (az login) and infra/terraform.tfvars, copied from
infra/terraform.tfvars.example. The toggles sre_agent_enabled and
sre_agent_monthly_unit_limit live in that file, so every run uses them.
USAGE
}

infra=true
code=true
assume_yes=false

while [[ $# -gt 0 ]]; do
  case "$1" in
    --infra-only)
      code=false
      shift
      ;;
    --code-only)
      infra=false
      shift
      ;;
    --yes)
      assume_yes=true
      shift
      ;;
    --help | -h)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

if [[ "$infra" == false && "$code" == false ]]; then
  echo "Use only one of --infra-only and --code-only" >&2
  exit 2
fi

step="start"
tmp="$(mktemp -d)"
cleanup() {
  local status=$?
  rm -rf "$tmp"
  if [[ $status -ne 0 ]]; then
    echo "Deploy failed at step: $step" >&2
  fi
}
trap cleanup EXIT

tf_outputs=""
read_outputs() {
  step="read Terraform outputs"
  tf_outputs="$(terraform -chdir="$infra_dir" output -no-color -json 2>/dev/null || true)"
  resource_group="$(tf_output resource_group_name)"
  app_name="$(tf_output app_name)"
  app_url="$(tf_output app_url)"
  local name value
  for name in resource_group app_name app_url; do
    value="${!name}"
    if [[ -z "$value" ]]; then
      echo "Terraform has no output for $name. Run scripts/deploy.sh without --code-only first." >&2
      exit 2
    fi
  done
}

tf_output() {
  jq -r --arg name "$1" '.[$name].value // empty' <<<"${tf_outputs:-}" 2>/dev/null || true
}

if [[ "$code" == true && "$infra" == false ]]; then
  read_outputs
fi

step="check Azure login"
subscription_id="$(az account show --query id -o tsv)"
export ARM_SUBSCRIPTION_ID="$subscription_id"

if [[ "$infra" == true ]]; then
  step="check infra inputs"
  if [[ ! -f "$infra_dir/terraform.tfvars" ]]; then
    echo "infra/terraform.tfvars is missing. Copy infra/terraform.tfvars.example to infra/terraform.tfvars and set github_repository." >&2
    exit 1
  fi

  step="terraform init"
  terraform -chdir="$infra_dir" init -input=false

  step="terraform apply"
  apply_args=()
  if [[ "$assume_yes" == true ]]; then
    apply_args+=(-auto-approve -input=false)
  fi
  terraform -chdir="$infra_dir" apply ${apply_args[@]+"${apply_args[@]}"}
fi

if [[ "$code" == true ]]; then
  if [[ "$infra" == true ]]; then
    read_outputs
  fi

  step="build the store app"
  (cd "$repo_root" && npm ci && npm run build)

  step="stage the store app"
  app_stage="$tmp/app"
  mkdir -p "$app_stage"
  cp -R "$repo_root/dist" "$app_stage/dist"
  cp "$repo_root/package.json" "$repo_root/package-lock.json" "$app_stage/"
  (cd "$app_stage" && npm ci --omit=dev)
  (cd "$app_stage" && zip -qr "$tmp/app.zip" .)

  step="deploy the store app"
  # Without --async the CLI can keep polling after the deployment has finished.
  az webapp deploy --resource-group "$resource_group" --name "$app_name" --src-path "$tmp/app.zip" --type zip --async true

  step="wait for the store app deployment"
  deployed=false
  for _ in $(seq 1 60); do
    if [[ "$(az webapp log deployment list --resource-group "$resource_group" --name "$app_name" --query '[0].complete' -o tsv 2>/dev/null || true)" == "true" ]]; then
      deployed=true
      break
    fi
    sleep 10
  done
  if [[ "$deployed" != true ]]; then
    echo "The store app deployment did not complete within 10 minutes" >&2
    exit 1
  fi

  step="wait for the store app"
  healthy=false
  for _ in $(seq 1 36); do
    if [[ "$(curl -s -o /dev/null -m 10 -w '%{http_code}' "$app_url/healthz" || true)" == "200" ]]; then
      healthy=true
      break
    fi
    sleep 5
  done
  if [[ "$healthy" != true ]]; then
    echo "The store app did not answer 200 on $app_url/healthz within 3 minutes" >&2
    exit 1
  fi
  echo "Store app: $app_url"
fi

step="done"
