# Show help/usage (same as running without args)
./brew-helper.sh

# Show health dashboard (recommended for daily checks)
./brew-helper.sh info

# Inspect disk usage and potential cleanup savings
./brew-helper.sh disk

# List user-installed packages (formulae, casks, taps)
./brew-helper.sh list

# Check which packages have updates available
./brew-helper.sh outdated

# Run diagnostics to check for issues
./brew-helper.sh doctor

# Update packages, remove stale versions and clean up disk space
./brew-helper.sh update

# Aggressively prune additional files to free more space
./brew-helper.sh prune