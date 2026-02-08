# Brew Helper

A lightweight Bash helper script for inspecting and cleaning up a Homebrew installation. The script exposes three primary subcommands: `disk`, `update`, and `prune`. When run with no arguments it prints the usage/help text from the script's `usage()` function.

## What it does (summary)

- `disk` — Print sizes of Homebrew locations (prefix, cellar, cache) and show any potential savings from a `brew cleanup` dry run. Useful when you only want to inspect disk usage and what could be reclaimed.
- `update` — Update Homebrew packages, remove stale versions, and perform cleanup to free disk space. This is intended to be a safe, standard maintenance operation.
- `prune` — Perform a more aggressive cleanup/prune of Homebrew-managed files. Use when you want to free more disk space and are comfortable with more aggressive removal of stale files.

## Requirements

- Homebrew must be installed and available on `PATH` (the script checks for `brew` and will exit if missing).

## Usage

Make sure that the file has executable permissions

```bash
chmod +x ./brew-helper.sh
```

Run the helper with one of the subcommands:

```bash
# Show help/usage (same as running without args)
./brew-helper.sh

# Inspect disk usage and potential cleanup savings
./brew-helper.sh disk

# List user-installed packages (formulae, casks, taps)
./brew-helper.sh list

# Update packages, remove stale versions and clean up disk space
./brew-helper.sh update

# Aggressively prune additional files to free more space
./brew-helper.sh prune
```

## License

MIT License — use, modify, and redistribute as you like.

