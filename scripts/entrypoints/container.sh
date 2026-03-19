#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/../.." && pwd)"
readonly CONFIG_FILE="$ROOT_DIR/config.txt"
readonly SCHEMA_FILE="$ROOT_DIR/schemes/infranettone.sql"

source "$ROOT_DIR/scripts/lib/core/ui.sh"
source "$ROOT_DIR/scripts/lib/features/aws_context.sh"
source "$ROOT_DIR/scripts/lib/features/quality.sh"

run_test_option_1() {
  info "Test option 1 placeholder. Add your custom logic here."
}

run_test_option_2() {
  info "Test option 2 placeholder. Add your custom logic here."
}

apply_infranettone_schema() {
  require_command psql
  [[ -f "$SCHEMA_FILE" ]] || die "Schema file not found: $SCHEMA_FILE"
  refresh_secret_context

  case "${SECRET_ENGINE,,}" in
    postgres|postgresql)
      ;;
    *)
      die "Selected secret engine is '$SECRET_ENGINE'. This action only supports PostgreSQL."
      ;;
  esac

  info "Applying schema with psql..."
  info "  Host: $SECRET_HOST"
  info "  Port: $SECRET_PORT"
  info "  Database: $SECRET_DATABASE"
  info "  Schema: $SECRET_SCHEMA"
  info "  Schema file: $SCHEMA_FILE"

  local maintenance_db="postgres"
  local psql_args=(
    -v ON_ERROR_STOP=1
    -v target_db="$SECRET_DATABASE"
    -v target_schema="$SECRET_SCHEMA"
    -v target_owner="$SECRET_USERNAME"
    -h "$SECRET_HOST"
    -p "$SECRET_PORT"
    -U "$SECRET_USERNAME"
    -f "$SCHEMA_FILE"
  )

  if [[ "$SECRET_DATABASE" == "postgres" ]]; then
    maintenance_db="$SECRET_DATABASE"
  fi

  if ! PGPASSWORD="$SECRET_PASSWORD" psql "${psql_args[@]}" -d "$maintenance_db"; then
    if [[ "$maintenance_db" == "$SECRET_DATABASE" ]]; then
      die "Failed to apply schema using database '$maintenance_db'."
    fi

    warn "Failed using maintenance database '$maintenance_db'. Retrying with '$SECRET_DATABASE'."
    PGPASSWORD="$SECRET_PASSWORD" psql "${psql_args[@]}" -d "$SECRET_DATABASE" ||
      die "Failed to apply schema using database '$SECRET_DATABASE'."
  fi

  info "Schema applied successfully."
}

show_current_context() {
  info "Current configuration:"
  info "  AWS profile: $AWS_PROFILE"
  info "  AWS region: $AWS_REGION"
  info "  AWS secret: $AWS_SECRET_NAME"
}

run_main_menu() {
  local selected_option=""
  local -a menu_options=(
    "Reconfigure AWS profile/region/secret"
    "Apply infranettone schema"
    "Run test option 1"
    "Run test option 2"
    "Show current configuration"
    "Exit"
  )

  while true; do
    selected_option="$(select_from_options $'Choose an option: ' menu_options)"

    case "$selected_option" in
      "Reconfigure AWS profile/region/secret")
        reconfigure_context "$CONFIG_FILE"
        ;;
      "Apply infranettone schema")
        apply_infranettone_schema
        ;;
      "Run test option 1")
        run_test_option_1
        ;;
      "Run test option 2")
        run_test_option_2
        ;;
      "Show current configuration")
        show_current_context
        ;;
      "Exit")
        break
        ;;
      *)
        die "Unexpected menu option: $selected_option"
        ;;
    esac
  done
}

main() {
  initialize_context "$CONFIG_FILE"
  run_main_menu
}

case "${1:-}" in
  quality|local-quality)
    shift
    run_local_quality "$@"
    ;;
  "")
    main "$@"
    ;;
  *)
    die "Unsupported command: $1. Use: $0 [quality|local-quality]"
    ;;
esac
