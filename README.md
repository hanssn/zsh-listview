<div align="center">

# zsh-listview

Lightweight, zero-dependency Zsh plugin inspired by PowerShell's PSReadLine `ListView`.

[![Release](https://img.shields.io/github/v/release/hanssn/zsh-listview?include_prereleases&style=flat-square&color=56b6c2)](https://github.com/hanssn/zsh-listview/releases)
[![Zsh](https://img.shields.io/badge/shell-zsh-89e051?style=flat-square&logo=gnu-bash&logoColor=white)](https://www.zsh.org/)
[![Zero Dependencies](https://img.shields.io/badge/dependencies-none-success?style=flat-square)](#-features)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue?style=flat-square)](LICENSE)

<br />

![zsh-listview demo](assets/demo.gif)

</div>

Displays real-time, non-intrusive unique history suggestions below your prompt as you type, navigatable using arrow keys.

## ✨ Features

- **As-you-type**: Suggestions appear automatically without manual trigger keys.
- **Deduplicated**: Shows only unique commands from history.
- **Zero dependencies**: Pure Zsh (`ZLE` + `POSTDISPLAY`), no external binaries.
- **Clean**: No full-screen takeover, no terminal artifacts, safe multiline handling.
- **Configurable**: Customize maximum items, pointer symbol, and character threshold.

## 📦 Installation

### Quick Install / Update (Recommended)

Installs the latest GitHub release (automatically detects Oh My Zsh or falls back to `~/.zsh/zsh-listview`):

```zsh
curl -fsSL https://raw.githubusercontent.com/hanssn/zsh-listview/main/install.sh | sh
```

To update later, run the same command again.

You can also install a specific release tag or pass options:

```zsh
# Install a specific version
curl -fsSL https://raw.githubusercontent.com/hanssn/zsh-listview/main/install.sh | sh -s -- --version v0.1.0

# Force Oh My Zsh or manual directory
curl -fsSL https://raw.githubusercontent.com/hanssn/zsh-listview/main/install.sh | sh -s -- --oh-my-zsh
curl -fsSL https://raw.githubusercontent.com/hanssn/zsh-listview/main/install.sh | sh -s -- --manual
```

### Manual

Clone the repo:
```zsh
git clone https://github.com/hanssn/zsh-listview.git ~/.zsh/zsh-listview
```

Add to `~/.zshrc`:
```zsh
source ~/.zsh/zsh-listview/zsh-listview.plugin.zsh
```

### Oh My Zsh

```zsh
git clone https://github.com/hanssn/zsh-listview.git ${ZSH_CUSTOM:-~/.oh-my-zsh/custom}/plugins/zsh-listview
```
Add `zsh-listview` to your plugins array in `~/.zshrc`:
```zsh
plugins=(... zsh-listview)
```

## ⚙️ Configuration

You can customize these variables in your `~/.zshrc` **before** sourcing the plugin:

```zsh
# Max suggestions to show per page (default: 4)
ZSH_LISTVIEW_PAGE_SIZE=4

# Max history entries to scan (default: 1000)
ZSH_LISTVIEW_MAX_SEARCH=1000

# Minimum characters before showing suggestions (default: 2)
ZSH_LISTVIEW_MIN_CHARS=2

# Pointer indicator for selected item (default: "> ")
ZSH_LISTVIEW_POINTER="> "

# Indent for non-selected items (default: "  ")
ZSH_LISTVIEW_INDENT="  "

# Highlight styles (Zsh zle_highlight format)
ZSH_LISTVIEW_STYLE_ITEM="fg=244"
ZSH_LISTVIEW_STYLE_SELECTED="fg=cyan,bold"
ZSH_LISTVIEW_STYLE_MATCH="fg=yellow,bold"
```

## ⌨️ Keybindings

- `↓` (Down Arrow): Cycle forward through suggestions.
- `↑` (Up Arrow): Cycle backward through suggestions.
- `Ctrl+C` / `Alt+Space`: Dismiss list and restore original typed text.
- `Cmd+L` / `Ctrl+L`: Clear screen cleanly without leftover suggestions.
- `Delete`: Remove the currently selected suggestion from history (when cursor is at end of line).
- `Shift+Delete` / `Ctrl+Delete` / `Ctrl+X Ctrl+D`: Force-remove the currently selected suggestion from history regardless of cursor position.
- `Enter`: Execute currently selected suggestion.

## 📄 License

[MIT](LICENSE)
