#!/usr/bin/env bash
# Minesweeper (3D) installer.
#
#   Omarchy (adds it to Game Vibes):
#     curl -fsSL https://raw.githubusercontent.com/cob-tux/minesweeper/main/install.sh | bash -s -- --omarchy
#   Any other Linux desktop (app-launcher entry):
#     curl -fsSL https://raw.githubusercontent.com/cob-tux/minesweeper/main/install.sh | bash -s -- --desktop
#   With no option it picks Game Vibes if it finds Omarchy, and a desktop entry otherwise.
#
# Options: --omarchy  --desktop  --dry-run  --uninstall  -h/--help
# No sudo. Re-running is safe; anything it would replace is backed up first.

set -euo pipefail

BASE="${MINESWEEPER_BASE:-https://raw.githubusercontent.com/cob-tux/minesweeper/main}"
OMARCHY_PATH="${OMARCHY_PATH:-/usr/share/omarchy}"
SLUG="minesweeper"
TITLE_CHECK="<title>Minesweeper</title>"

MODE=""
DRY_RUN=0
UNINSTALL=0
while (($#)); do
  case "$1" in
  --omarchy) MODE=omarchy ;;
  --desktop) MODE=desktop ;;
  --dry-run) DRY_RUN=1 ;;
  --uninstall) UNINSTALL=1 ;;
  -h | --help) sed -n '2,12p' "${BASH_SOURCE[0]:-/dev/null}" 2>/dev/null | sed 's/^# \{0,1\}//'; exit 0 ;;
  *) echo "Unknown option: $1 (try --help)" >&2; exit 2 ;;
  esac
  shift
done

step() { printf '==> %s\n' "$*"; }
info() { printf '    %s\n' "$*"; }
warn() { printf ' warn: %s\n' "$*" >&2; }
die() { printf ' error: %s\n' "$*" >&2; exit 1; }
dry() { printf '    [dry-run] %s\n' "$*"; }
have() { command -v "$1" >/dev/null 2>&1; }

[[ ${EUID:-$(id -u)} -ne 0 ]] || die "Run this as your normal user, not root."
have curl || die "curl is required."

if [[ -z $MODE ]]; then
  if [[ -d $OMARCHY_PATH/default/games/vibes ]]; then MODE=omarchy; else MODE=desktop; fi
  info "Detected: $([[ $MODE == omarchy ]] && echo 'Omarchy with Game Vibes' || echo 'a regular desktop')"
fi
if [[ $MODE == omarchy && ! -d $OMARCHY_PATH/default/games/vibes ]]; then
  warn "Game Vibes was not found in $OMARCHY_PATH. Installing the game folder anyway; it shows up once Game Vibes exists."
fi
((DRY_RUN)) && step "Dry run: nothing will be changed"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
fetch() { curl -fsSL --retry 2 --max-time 120 -o "$2" "$BASE/$1" || die "Could not download $BASE/$1"; }

same() { [[ -f $1 && -f $2 ]] && cmp -s "$1" "$2"; }
stamp="$(date +%Y%m%d-%H%M%S)-$$"

# ===================================================================== Omarchy
omarchy_install() {
  local vibes="$HOME/Games/vibes" dest="$HOME/Games/vibes/$SLUG"

  if ((UNINSTALL)); then
    step "Removing Minesweeper from Game Vibes"
    if [[ -d $dest ]]; then
      if ((DRY_RUN)); then dry "move $dest to ~/Games/.vibes-backups/$SLUG-$stamp"; return; fi
      mkdir -p "$HOME/Games/.vibes-backups"
      mv "$dest" "$HOME/Games/.vibes-backups/$SLUG-$stamp"
      info "moved to ~/Games/.vibes-backups/$SLUG-$stamp (delete it if you don't want it)"
    else
      info "not installed"
    fi
    return
  fi

  step "Getting the game"
  fetch "game-vibes/$SLUG/index.html" "$TMP/index.html"
  fetch "game-vibes/$SLUG/icon.svg" "$TMP/icon.svg"
  grep -qF "$TITLE_CHECK" "$TMP/index.html" || die "The downloaded game doesn't look right; not installing."
  head -c 200 "$TMP/icon.svg" | grep -q '<svg' || die "The downloaded icon doesn't look right; not installing."

  step "Installing into Game Vibes ($dest)"
  if same "$TMP/index.html" "$dest/index.html" && same "$TMP/icon.svg" "$dest/icon.svg"; then
    info "Already installed and up to date."
  elif ((DRY_RUN)); then
    if [[ -d $dest ]]; then dry "back up $dest to ~/Games/.vibes-backups/$SLUG-$stamp, then update index.html and icon.svg"
    else dry "create $dest with index.html and icon.svg"; fi
  else
    mkdir -p "$vibes"
    if [[ -d $dest ]]; then
      mkdir -p "$HOME/Games/.vibes-backups"
      cp -a "$dest" "$HOME/Games/.vibes-backups/$SLUG-$stamp"
      info "backed up the existing copy to ~/Games/.vibes-backups/$SLUG-$stamp"
    fi
    mkdir -p "$dest"
    install -m 0644 "$TMP/index.html" "$dest/index.html.new" && mv -f "$dest/index.html.new" "$dest/index.html"
    install -m 0644 "$TMP/icon.svg" "$dest/icon.svg.new" && mv -f "$dest/icon.svg.new" "$dest/icon.svg"
    info "installed index.html and icon.svg"
  fi

  # The game loads three.js from ../three.min.js, which Game Vibes also puts there when it opens.
  local three="$OMARCHY_PATH/default/games/vibes/three.min.js"
  if [[ -f $vibes/three.min.js ]]; then
    :
  elif [[ -f $three ]]; then
    if ((DRY_RUN)); then dry "copy three.min.js to $vibes"; else mkdir -p "$vibes"; cp "$three" "$vibes/three.min.js"; info "copied three.min.js"; fi
  else
    warn "three.min.js is not in $vibes yet. Open Game Vibes once and it will appear."
  fi

  step "Done"
  if ((DRY_RUN)); then
    info "That was a dry run; nothing was changed."
  else
    info "Open Game Vibes from the app launcher; Minesweeper is in the list."
    info "Or run:  omarchy-games-vibes-launch $SLUG"
  fi
}

# ===================================================================== other desktops
desktop_install() {
  local dir="$HOME/.local/share/minesweeper"
  local apps="$HOME/.local/share/applications"
  local icons="$HOME/.local/share/icons/hicolor/scalable/apps"
  local entry="$apps/minesweeper-3d.desktop"
  local icon_file="$icons/minesweeper-3d.svg"

  if ((UNINSTALL)); then
    step "Removing Minesweeper"
    if ((DRY_RUN)); then dry "delete $dir, $entry, $icon_file"; return; fi
    rm -rf "$dir"; rm -f "$entry" "$icon_file"
    have update-desktop-database && update-desktop-database "$apps" >/dev/null 2>&1 || true
    info "removed"
    return
  fi

  step "Getting the game"
  fetch "index.html" "$TMP/index.html"
  fetch "game-vibes/$SLUG/icon.svg" "$TMP/icon.svg"
  grep -qF "$TITLE_CHECK" "$TMP/index.html" || die "The downloaded game doesn't look right; not installing."
  head -c 200 "$TMP/icon.svg" | grep -q '<svg' || die "The downloaded icon doesn't look right; not installing."

  # Pick how to open it: a Chromium-family browser gets a clean app window; anything else uses xdg-open.
  local browser="" b
  for b in google-chrome-stable google-chrome chromium chromium-browser brave-browser microsoft-edge-stable vivaldi; do
    if have "$b"; then browser="$(command -v "$b")"; break; fi
  done
  local url="file://${dir// /%20}/index.html" exec_line
  if [[ -n $browser ]]; then
    exec_line="\"$browser\" --app=${url//%/%%}"
    info "Will open it as an app window with $(basename "$browser")"
  elif have xdg-open; then
    exec_line="xdg-open ${url//%/%%}"
    info "No Chromium-based browser found; it will open in your default browser."
  else
    die "Need a browser (Chromium-based preferred) or xdg-open to open the game."
  fi

  local desktop_file="$TMP/minesweeper-3d.desktop"
  cat >"$desktop_file" <<EOF
[Desktop Entry]
Version=1.0
Type=Application
Name=Minesweeper
Comment=3D Minesweeper
Exec=$exec_line
Icon=minesweeper-3d
Terminal=false
Categories=Game;LogicGame;
StartupNotify=true
EOF

  step "Installing into $dir"
  if same "$TMP/index.html" "$dir/index.html" && same "$TMP/icon.svg" "$icon_file" && same "$desktop_file" "$entry"; then
    info "Already installed and up to date."
  elif ((DRY_RUN)); then
    dry "write $dir/index.html, $icon_file and $entry (existing files are backed up as *.bak-$stamp)"
  else
    mkdir -p "$dir" "$apps" "$icons"
    local pair src dst
    for pair in "index.html|$dir/index.html" "icon.svg|$icon_file" "minesweeper-3d.desktop|$entry"; do
      src="$TMP/${pair%%|*}"; [[ ${pair%%|*} == minesweeper-3d.desktop ]] && src="$desktop_file"
      dst="${pair#*|}"
      if [[ -f $dst ]] && ! cmp -s "$src" "$dst"; then cp -a "$dst" "$dst.bak-$stamp"; info "backed up $(basename "$dst")"; fi
      cp "$src" "$dst.new" && mv -f "$dst.new" "$dst"
    done
    chmod 0644 "$dir/index.html" "$icon_file"; chmod 0755 "$entry"
    have update-desktop-database && update-desktop-database "$apps" >/dev/null 2>&1 || true
    have gtk-update-icon-cache && gtk-update-icon-cache -q "$HOME/.local/share/icons/hicolor" >/dev/null 2>&1 || true
    info "installed"
  fi

  step "Done"
  if ((DRY_RUN)); then info "That was a dry run; nothing was changed."
  else info "Find Minesweeper in your app launcher, or just play at https://cob-tux.github.io/minesweeper/"; fi
}

if [[ $MODE == omarchy ]]; then omarchy_install; else desktop_install; fi
