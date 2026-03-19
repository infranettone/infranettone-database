#!/usr/bin/env bash

readonly SECRET_REQUIRED_KEYS=(engine host port database schema username password appName)
readonly AWS_CONTEXT_REQUIRED_KEYS=(AWS_PROFILE AWS_REGION AWS_SECRET_NAME)

require_command() {
  local cmd=""

  [[ "$#" -gt 0 ]] || die "require_command expects at least one command name."

  for cmd in "$@"; do
    command -v "$cmd" >/dev/null 2>&1 || die "Required command not found: $cmd"
  done
}

split_whitespace_to_array() {
  local raw="$1"
  local -n output_ref="$2"
  local normalized=""

  output_ref=()
  [[ -n "$raw" ]] || return 0

  normalized="${raw//$'\t'/$'\n'}"
  mapfile -t output_ref <<<"$normalized"
}

list_aws_profiles() {
  require_command aws

  local output=""
  local -a profiles=()
  local -a sorted_profiles=()
  output="$(aws configure list-profiles 2>/dev/null || true)"
  [[ -n "$output" ]] || die "No AWS profiles found. Configure one with: aws configure --profile <name>"

  mapfile -t profiles <<<"$output"
  mapfile -t sorted_profiles < <(printf "%s\n" "${profiles[@]}" | sort)
  printf "%s\n" "${sorted_profiles[@]}"
}

list_aws_regions() {
  local profile="$1"
  local -a regions=()
  local -a sorted_regions=()
  local region_output=""

  require_command aws

  region_output="$(aws ec2 describe-regions \
    --all-regions \
    --query "Regions[].RegionName" \
    --output text \
    --profile "$profile" \
    2>/dev/null || true)"

  split_whitespace_to_array "$region_output" regions

  if [[ "${#regions[@]}" -eq 0 ]]; then
    # Fallback to a safe default list when account/API permissions do not allow describe-regions.
    regions=(eu-west-1 eu-west-3 eu-central-1 us-east-1 us-east-2 us-west-1 us-west-2)
  fi

  mapfile -t sorted_regions < <(printf "%s\n" "${regions[@]}" | sort)
  printf "%s\n" "${sorted_regions[@]}"
}

list_secret_names() {
  local profile="$1"
  local region="$2"
  local secret_output=""
  local -a secret_names=()
  local -a sorted_secret_names=()

  require_command aws

  secret_output="$(aws secretsmanager list-secrets \
    --profile "$profile" \
    --region "$region" \
    --query "SecretList[].Name" \
    --output text \
    2>/dev/null || true)"

  split_whitespace_to_array "$secret_output" secret_names
  [[ "${#secret_names[@]}" -gt 0 ]] || die "No Secrets Manager secrets found in region '$region' for profile '$profile'."
  mapfile -t sorted_secret_names < <(printf "%s\n" "${secret_names[@]}" | sort)
  printf "%s\n" "${sorted_secret_names[@]}"
}

fetch_secret_json() {
  local profile="$1"
  local region="$2"
  local secret_name="$3"

  require_command aws

  aws secretsmanager get-secret-value \
    --secret-id "$secret_name" \
    --profile "$profile" \
    --region "$region" \
    --query "SecretString" \
    --output text
}

validate_secret_json() {
  local secret_json="$1"
  local key=""
  local value=""

  require_command jq

  for key in "${SECRET_REQUIRED_KEYS[@]}"; do
    value="$(jq -r --arg key "$key" '.[$key] // empty' <<<"$secret_json")"
    [[ -n "$value" ]] || die "Secret JSON is missing required key: $key"
  done
}

set_secret_variables() {
  local secret_json="$1"

  require_command jq

  declare -g SECRET_ENGINE SECRET_HOST SECRET_PORT SECRET_DATABASE SECRET_SCHEMA SECRET_USERNAME SECRET_PASSWORD SECRET_APP_NAME

  SECRET_ENGINE="$(jq -r '.engine' <<<"$secret_json")"
  SECRET_HOST="$(jq -r '.host' <<<"$secret_json")"
  SECRET_PORT="$(jq -r '.port' <<<"$secret_json")"
  SECRET_DATABASE="$(jq -r '.database' <<<"$secret_json")"
  SECRET_SCHEMA="$(jq -r '.schema' <<<"$secret_json")"
  SECRET_USERNAME="$(jq -r '.username' <<<"$secret_json")"
  SECRET_PASSWORD="$(jq -r '.password' <<<"$secret_json")"
  SECRET_APP_NAME="$(jq -r '.appName' <<<"$secret_json")"
}

clear_secret_variables() {
  unset SECRET_ENGINE SECRET_HOST SECRET_PORT SECRET_DATABASE SECRET_SCHEMA SECRET_USERNAME SECRET_PASSWORD SECRET_APP_NAME || true
}

refresh_secret_context() {
  local secret_json=""

  for key in "${AWS_CONTEXT_REQUIRED_KEYS[@]}"; do
    [[ -n "${!key:-}" ]] || die "AWS context is missing required value: $key"
  done

  secret_json="$(fetch_secret_json "$AWS_PROFILE" "$AWS_REGION" "$AWS_SECRET_NAME")"
  validate_secret_json "$secret_json"
  set_secret_variables "$secret_json"
}

bootstrap_aws_context() {
  local -a profiles=()
  local -a regions=()
  local -a secrets=()
  local secret_json=""

  mapfile -t profiles < <(list_aws_profiles)
  declare -g AWS_PROFILE
  AWS_PROFILE="$(select_from_options $'Select the AWS profile: ' profiles)"

  mapfile -t regions < <(list_aws_regions "$AWS_PROFILE")
  declare -g AWS_REGION
  AWS_REGION="$(select_from_options $'Select the AWS region: ' regions)"

  mapfile -t secrets < <(list_secret_names "$AWS_PROFILE" "$AWS_REGION")
  declare -g AWS_SECRET_NAME
  AWS_SECRET_NAME="$(select_from_options $'Select the AWS secret: ' secrets)"

  secret_json="$(fetch_secret_json "$AWS_PROFILE" "$AWS_REGION" "$AWS_SECRET_NAME")"
  validate_secret_json "$secret_json"
  set_secret_variables "$secret_json"
}

save_config() {
  local config_file="$1"

  cat >"$config_file" <<EOF
AWS_PROFILE=$(printf "%q" "$AWS_PROFILE")
AWS_REGION=$(printf "%q" "$AWS_REGION")
AWS_SECRET_NAME=$(printf "%q" "$AWS_SECRET_NAME")
EOF

  chmod 600 "$config_file"
}

load_config() {
  local config_file="$1"
  local key=""

  [[ -f "$config_file" ]] || die "Config file not found: $config_file"

  # shellcheck disable=SC1090
  source "$config_file"

  declare -g AWS_PROFILE AWS_REGION AWS_SECRET_NAME

  for key in "${AWS_CONTEXT_REQUIRED_KEYS[@]}"; do
    [[ -n "${!key:-}" ]] || die "Config file is missing required value: $key"
  done

  clear_secret_variables
}

configure_and_save_context() {
  local config_file="$1"
  bootstrap_aws_context
  save_config "$config_file"
}

initialize_context() {
  local config_file="$1"

  if [[ -f "$config_file" ]]; then
    load_config "$config_file"
    save_config "$config_file"
    info "Configuration loaded from $config_file"
    return 0
  fi

  info "No configuration file found. Starting setup wizard."
  configure_and_save_context "$config_file"
  info "Configuration saved to $config_file"
}

reconfigure_context() {
  local config_file="$1"
  configure_and_save_context "$config_file"
  info "Configuration updated in $config_file"
}
