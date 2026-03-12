#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
readonly CONFIG_FILE="$ROOT_DIR/config.txt"

source "$ROOT_DIR/scripts/lib/ui.sh"
source "$ROOT_DIR/scripts/lib/aws.sh"
source "$ROOT_DIR/scripts/lib/quality.sh"

run_test_option_1() {
  info "Test option 1 placeholder. Add your custom logic here."
}

run_test_option_2() {
  info "Test option 2 placeholder. Add your custom logic here."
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
  quality | local-quality)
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
