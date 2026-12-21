# Changelog

All notable changes to this project will be documented in this file.

## [v0.1.0] - 2026-12-21

### Added
- Real-time, deduplicated Zsh history suggestions below the prompt (`ZLE` + `POSTDISPLAY`).
- Configurable options (`ZSH_LISTVIEW_MAX_ITEMS`, `ZSH_LISTVIEW_MIN_CHARS`, `ZSH_LISTVIEW_POINTER`, `ZSH_LISTVIEW_INDENT`).
- Substring matching, match highlighting, and history delete shortcut.
- Sliding window pagination for navigating suggestions.
- `install.sh` script for easy installation and updates from GitHub Releases.
- GitHub Actions release workflow on `v*` tags.

### Fixed
- Display newest history entries first.
- Optimize history scan and fix selection loop and subscript bug.
