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

do_list() {
  require_brew
  
  # Get user-installed formulae (leaves = not dependencies)
  local formulae
  formulae="$(brew leaves 2>/dev/null | sort)"
  local formulae_count
  formulae_count="$(echo "$formulae" | grep -c . || echo 0)"
  
  # Get installed casks
  local casks
  casks="$(brew list --cask 2>/dev/null | sort)"
  local casks_count
  casks_count="$(echo "$casks" | grep -c . || echo 0)"
  
  # Get tapped repositories
  local taps
  taps="$(brew tap 2>/dev/null | sort)"
  local taps_count
  taps_count="$(echo "$taps" | grep -c . || echo 0)"
  
  echo "User-installed Homebrew packages"
  hr
  
  echo
  printf "Formulae (%s):\n" "$formulae_count"
  if [[ "$formulae_count" -gt 0 ]]; then
    echo "$formulae" | sed 's/^/  /'
  else
    echo "  (none)"
  fi
  
  echo
  printf "Casks (%s):\n" "$casks_count"
  if [[ "$casks_count" -gt 0 ]]; then
    echo "$casks" | sed 's/^/  /'
  else
    echo "  (none)"
  fi
  
  echo
  printf "Taps (%s):\n" "$taps_count"
  if [[ "$taps_count" -gt 0 ]]; then
    echo "$taps" | sed 's/^/  /'
  else
    echo "  (none)"
  fi
  
  hr
}

do_info() {
  require_brew
  
  echo "Homebrew Health Dashboard"
  hr
  
  # Disk usage section
  echo
  echo "DISK USAGE:"
  local prefix cellar cache
  prefix="$(brew --prefix)"
  cellar="$(brew --cellar)"
  cache="$(brew --cache)"
  
  local prefix_sz cellar_sz cache_sz
  prefix_sz="$(size "$prefix")"
  cellar_sz="$(size "$cellar")"
  cache_sz="$(size "$cache")"
  
  printf "  Prefix: %s (%s)\n" "$prefix" "$prefix_sz"
  printf "  Cellar: %s (%s)\n" "$cellar" "$cellar_sz"
  printf "  Cache:  %s (%s)\n" "$cache" "$cache_sz"
  
  # Potential savings
  local dry_output savings
  dry_output="$(brew cleanup -s -n 2>/dev/null || true)"
  savings="$(printf "%s\n" "$dry_output" | cleanup_savings_from_output)"
  [[ -z "${savings:-}" ]] && savings="0B"
  printf "  Potential cleanup savings: %s\n" "$savings"
  
  # Installed packages counts
  echo
  echo "INSTALLED PACKAGES:"
  local formulae_count casks_count taps_count
  formulae_count="$(brew leaves 2>/dev/null | wc -l | tr -d ' ')"
  casks_count="$(brew list --cask 2>/dev/null | wc -l | tr -d ' ')"
  taps_count="$(brew tap 2>/dev/null | wc -l | tr -d ' ')"
  
  printf "  Formulae (user-installed): %s\n" "$formulae_count"
  printf "  Casks: %s\n" "$casks_count"
  printf "  Taps: %s\n" "$taps_count"
  
  # Outdated packages
  echo
  echo "UPDATES AVAILABLE:"
  local outdated_count outdated_list
  outdated_list="$(brew outdated --quiet 2>/dev/null || true)"
  
  if [[ -z "$outdated_list" ]]; then
    outdated_count=0
  else
    outdated_count="$(echo "$outdated_list" | wc -l | tr -d ' ')"
  fi
  
  if [[ "$outdated_count" -eq 0 ]]; then
    echo "  All packages are up to date!"
  else
    printf "  %s package(s) can be upgraded:\n" "$outdated_count"
    echo "$outdated_list" | sed 's/^/    /'
  fi
  
  hr
  echo "Run './brew-helper.sh doctor' to check for issues"
  echo "Run './brew-helper.sh update' to upgrade outdated packages"
}

do_outdated() {
  require_brew
  
  echo "Checking for outdated packages..."
  local outdated_list outdated_count
  outdated_list="$(brew outdated 2>/dev/null || true)"
  
  if [[ -z "$outdated_list" ]]; then
    outdated_count=0
  else
    outdated_count="$(echo "$outdated_list" | wc -l | tr -d ' ')"
  fi
  
  echo "Outdated packages"
  hr
  
  if [[ "$outdated_count" -eq 0 ]]; then
    echo "All packages are up to date!"
  else
    printf "Found %s outdated package(s):\n\n" "$outdated_count"
    echo "$outdated_list"
  fi
  
  hr
}

do_doctor() {
  require_brew
  
  echo "Running Homebrew diagnostics..."
  echo
  hr
  
  # Run brew doctor and capture output
  local doctor_output doctor_exit_code
  doctor_output="$(brew doctor 2>&1)" || doctor_exit_code=$?
  
  # brew doctor returns 0 if all is well, 1 if there are warnings
  if [[ -z "${doctor_exit_code:-}" ]]; then
    echo "Your system is ready to brew!"
  else
    echo "$doctor_output"
  fi
  
  hr
}

usage() {
  cat <<EOF
Usage: $(basename "$0") <command>

Commands:
  info     Show a health dashboard: disk usage, package counts, and outdated packages.
  disk     Show Homebrew disk usage and potential cleanup savings (dry run).
  list     List user-installed formulae (no dependencies), casks, and taps.
  outdated Show which packages have updates available.
  doctor   Run brew doctor to check for configuration issues.
  update   Update, upgrade, autoremove, cleanup (-s), then summarize.
  prune    Aggressive cleanup (no upgrades): autoremove, cleanup (-s), prune-prefix,
           then summarize reclaimed space.

Examples:
  $(basename "$0") info
  $(basename "$0") disk
  $(basename "$0") list
  $(basename "$0") outdated
  $(basename "$0") doctor
  $(basename "$0") update
  $(basename "$0") prune
EOF
}

main() {
  local cmd="${1:-}"
  case "$cmd" in
    info)     do_info ;;
    disk)     report_disk ;;
    list)     do_list ;;
    outdated) do_outdated ;;
    doctor)   do_doctor ;;
    update)   do_update ;;
    prune)    do_prune ;;
    -h|--help|"") usage ;;
    *) echo "Unknown command: $cmd" >&2; usage; exit 2 ;;
  esac
}

main "$@"