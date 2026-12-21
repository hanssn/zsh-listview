#!/usr/bin/env sh
set -eu

REPO="hanssn/zsh-listview"
GITHUB_API="https://api.github.com/repos/${REPO}"
GITHUB_URL="https://github.com/${REPO}"

VERSION="${ZSH_LISTVIEW_VERSION:-}"
INSTALL_DIR="${ZSH_LISTVIEW_DIR:-}"
MODE=""
FORCE=0

usage() {
  cat <<EOF
Usage: install.sh [OPTIONS]

Install or update zsh-listview from GitHub Releases.

Options:
  -v, --version <tag>   Install a specific release tag (default: latest)
  -d, --dir <path>      Custom installation directory
      --oh-my-zsh       Install as an Oh My Zsh custom plugin
      --manual          Install to ~/.zsh/zsh-listview
  -f, --force           Reinstall even if the same version is already installed
  -h, --help            Show this help message

Environment variables:
  ZSH_LISTVIEW_VERSION  Same as --version
  ZSH_LISTVIEW_DIR      Same as --dir
EOF
}

log() {
  printf '%s\n' "$*"
}

err() {
  printf 'Error: %s\n' "$*" >&2
  exit 1
}

has_cmd() {
  command -v "$1" >/dev/null 2>&1
}

fetch() {
  url="$1"
  if has_cmd curl; then
    curl -fsSL "$url"
  elif has_cmd wget; then
    wget -qO- "$url"
  else
    err "curl or wget is required."
  fi
}

download_file() {
  url="$1"
  dest="$2"
  if has_cmd curl; then
    curl -fsSL "$url" -o "$dest"
  elif has_cmd wget; then
    wget -qO "$dest" "$url"
  else
    err "curl or wget is required."
  fi
}

while [ $# -gt 0 ]; do
  case "$1" in
    -v|--version)
      [ $# -ge 2 ] || err "Missing value for $1"
      VERSION="$2"
      shift 2
      ;;
    -d|--dir)
      [ $# -ge 2 ] || err "Missing value for $1"
      INSTALL_DIR="$2"
      shift 2
      ;;
    --oh-my-zsh)
      MODE="oh-my-zsh"
      shift
      ;;
    --manual)
      MODE="manual"
      shift
      ;;
    -f|--force)
      FORCE=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      err "Unknown option: $1 (use --help for usage)"
      ;;
  esac
done

has_cmd tar || err "tar is required."

# Determine installation directory
if [ -z "$INSTALL_DIR" ]; then
  if [ "$MODE" = "oh-my-zsh" ]; then
    ZSH_CUSTOM_DIR="${ZSH_CUSTOM:-${HOME}/.oh-my-zsh/custom}"
    INSTALL_DIR="${ZSH_CUSTOM_DIR}/plugins/zsh-listview"
  elif [ "$MODE" = "manual" ]; then
    INSTALL_DIR="${HOME}/.zsh/zsh-listview"
  else
    ZSH_CUSTOM_DIR="${ZSH_CUSTOM:-${HOME}/.oh-my-zsh/custom}"
    if [ -d "${HOME}/.oh-my-zsh" ] || [ -d "$ZSH_CUSTOM_DIR" ]; then
      MODE="oh-my-zsh"
      INSTALL_DIR="${ZSH_CUSTOM_DIR}/plugins/zsh-listview"
    else
      MODE="manual"
      INSTALL_DIR="${HOME}/.zsh/zsh-listview"
    fi
  fi
fi

# Resolve latest release tag if not specified
if [ -z "$VERSION" ]; then
  log "Checking latest release for ${REPO}..."
  release_json=$(fetch "${GITHUB_API}/releases/latest" 2>/dev/null || true)
  VERSION=$(printf '%s' "$release_json" | sed -n 's/.*"tag_name":[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1)

  if [ -z "$VERSION" ]; then
    tags_json=$(fetch "${GITHUB_API}/tags" 2>/dev/null || true)
    VERSION=$(printf '%s' "$tags_json" | sed -n 's/.*"name":[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1)
  fi

  [ -n "$VERSION" ] || err "Could not determine latest release or tag. Pass --version <tag> explicitly."
fi

VERSION_FILE="${INSTALL_DIR}/.version"
if [ -f "$VERSION_FILE" ] && [ "$FORCE" -eq 0 ]; then
  CURRENT_VERSION=$(cat "$VERSION_FILE" 2>/dev/null || true)
  if [ "$CURRENT_VERSION" = "$VERSION" ]; then
    log "zsh-listview ${VERSION} is already installed at ${INSTALL_DIR}."
    log "Use --force to reinstall."
    exit 0
  fi
  log "Updating zsh-listview from ${CURRENT_VERSION:-unknown} to ${VERSION}..."
else
  log "Installing zsh-listview ${VERSION} to ${INSTALL_DIR}..."
fi

TMP_DIR=$(mktemp -d)
trap 'rm -rf "$TMP_DIR"' EXIT INT TERM

TARBALL_URL="${GITHUB_URL}/archive/refs/tags/${VERSION}.tar.gz"
TARBALL_PATH="${TMP_DIR}/zsh-listview.tar.gz"
EXTRACT_DIR="${TMP_DIR}/extract"

mkdir -p "$EXTRACT_DIR"
download_file "$TARBALL_URL" "$TARBALL_PATH" || err "Failed to download ${TARBALL_URL}"
tar -xzf "$TARBALL_PATH" -C "$EXTRACT_DIR"

SOURCE_DIR=$(find "$EXTRACT_DIR" -mindepth 1 -maxdepth 1 -type d | head -n 1)
[ -n "$SOURCE_DIR" ] && [ -f "${SOURCE_DIR}/zsh-listview.plugin.zsh" ] || err "Invalid release archive."

mkdir -p "$INSTALL_DIR"
cp -f "${SOURCE_DIR}/zsh-listview.plugin.zsh" "${INSTALL_DIR}/zsh-listview.plugin.zsh"
[ -f "${SOURCE_DIR}/README.md" ] && cp -f "${SOURCE_DIR}/README.md" "${INSTALL_DIR}/README.md"
[ -f "${SOURCE_DIR}/LICENSE" ] && cp -f "${SOURCE_DIR}/LICENSE" "${INSTALL_DIR}/LICENSE"
printf '%s\n' "$VERSION" > "$VERSION_FILE"

log "Installed zsh-listview ${VERSION} to ${INSTALL_DIR}."
log ""

if [ "$MODE" = "oh-my-zsh" ]; then
  log "Make sure 'zsh-listview' is in your plugins array in ~/.zshrc:"
  log "  plugins=(... zsh-listview)"
else
  log "Make sure this line is in your ~/.zshrc:"
  log "  source ${INSTALL_DIR}/zsh-listview.plugin.zsh"
fi
log "Then reload your shell:"
log "  source ~/.zshrc"
