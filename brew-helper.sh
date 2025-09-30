#!/usr/bin/env bash
set -euo pipefail

require_brew() {
  if ! command -v brew >/dev/null 2>&1; then
    echo "Error: Homebrew ('brew') not found in PATH." >&2
    exit 1
  fi
}

hr() { printf '%*s\n' 70 | tr ' ' '-'; }

size() {
  local p="$1"
  if [[ -e "$p" ]]; then
    du -sh "$p" 2>/dev/null | awk '{print $1}'
  else
    printf "0B"
  fi
}

cleanup_savings_from_output() {
  awk '/^Total:/ {print $2} /^Would free:/ {print $3}' | tail -n1
}

report_disk() {
  require_brew
  local prefix cellar cache
  prefix="$(brew --prefix)"
  cellar="$(brew --cellar)"
  cache="$(brew --cache)"

  local prefix_sz cellar_sz cache_sz
  prefix_sz="$(size "$prefix")"
  cellar_sz="$(size "$cellar")"
  cache_sz="$(size "$cache")"

  local dry_output savings
  dry_output="$(brew cleanup -s -n 2>/dev/null || true)"
  savings="$(printf "%s\n" "$dry_output" | cleanup_savings_from_output)"
  [[ -z "${savings:-}" ]] && savings="0B"

  echo "Homebrew disk usage"
  hr
  printf "Prefix: %s (%s)\n" "$prefix" "$prefix_sz"
  printf "Cellar: %s (%s)\n" "$cellar" "$cellar_sz"
  printf "Cache:  %s (%s)\n" "$cache" "$cache_sz"
  echo
  printf "Potential cleanup savings (dry run): %s\n" "$savings"
  hr
}

do_update() {
  require_brew
  echo "Checking for outdated formulae..."
  local before_outdated
  before_outdated="$(brew outdated --quiet | wc -l | tr -d ' ')"

  echo "Running: brew update && brew upgrade && brew autoremove && brew cleanup -s"
  brew update
  brew upgrade
  brew autoremove

  local real_output savings
  real_output="$(brew cleanup -s 2>&1 || true)"
  savings="$(printf "%s\n" "$real_output" | cleanup_savings_from_output)"
  [[ -z "${savings:-}" ]] && savings="(not reported)"

  echo
  echo "Update summary"
  hr
  printf "Outdated before: %s\n" "$before_outdated"
  local after_outdated
  after_outdated="$(brew outdated --quiet | wc -l | tr -d ' ')"
  printf "Outdated after:  %s\n" "$after_outdated"
  printf "Cleanup freed:   %s\n" "$savings"
  hr
}

do_prune() {
  require_brew
  echo "Running aggressive cleanup (no upgrades):"
  echo "brew autoremove && brew cleanup -s && brew cleanup --prune-prefix"
  brew autoremove

  # capture actual reclaimed space from the first cleanup
  local real_output savings
  real_output="$(brew cleanup -s 2>&1 || true)"
  savings="$(printf "%s\n" "$real_output" | cleanup_savings_from_output)"
  [[ -z "${savings:-}" ]] && savings="(not reported)"

  # prune dead symlinks/dirs in prefix for extra hygiene
  brew cleanup --prune-prefix >/dev/null 2>&1 || true

  echo
  echo "Prune summary"
  hr
  printf "Cleanup freed: %s\n" "$savings"
  echo "Note: --prune-prefix removed dead links/dirs under the Homebrew prefix."
  hr
}

usage() {
  cat <<EOF
Usage: $(basename "$0") <command>

Commands:
  disk     Show Homebrew disk usage and potential cleanup savings (dry run).
  update   Update, upgrade, autoremove, cleanup (-s), then summarize.
  prune    Aggressive cleanup (no upgrades): autoremove, cleanup (-s), prune-prefix,
           then summarize reclaimed space.

Examples:
  $(basename "$0") disk
  $(basename "$0") update
  $(basename "$0") prune
EOF
}

main() {
  local cmd="${1:-}"
  case "$cmd" in
    disk)   report_disk ;;
    update) do_update ;;
    prune)  do_prune ;;
    -h|--help|"") usage ;;
    *) echo "Unknown command: $cmd" >&2; usage; exit 2 ;;
  esac
}

main "$@"

