# Minesweeper

A 3D Minesweeper game that runs in the browser, with easy, medium and hard boards. It is a single HTML file and works offline.

**Just play:** https://cob-tux.github.io/minesweeper/

## Install on Omarchy (Game Vibes)

This is a Game Vibes game, so on Omarchy it installs straight into Game Vibes, the games launcher. One command, no sudo:

```bash
curl -fsSL https://raw.githubusercontent.com/cob-tux/minesweeper/main/install.sh | bash -s -- --omarchy
```

It puts the game in `~/Games/vibes/minesweeper/` (`index.html` and `icon.svg`, the folder format Game Vibes looks for) and Minesweeper then shows up in the Game Vibes list with its own icon. Open Game Vibes from the app launcher, or run `omarchy-games-vibes-launch minesweeper`. The game uses your current Omarchy theme colours, and Game Vibes Studio can edit it like any game you made yourself.

- Running it again is safe: if the game is already installed and up to date it does nothing.
- If you already have a `minesweeper` game that differs, it is copied to `~/Games/.vibes-backups/` before anything is replaced.
- Preview without changing anything: add `--dry-run` after `bash -s --`.
- Remove it: add `--uninstall` after `bash -s --` (the folder is moved to `~/Games/.vibes-backups/`, not deleted).

## Install on other distros

Any Linux desktop with a browser. This downloads the game to `~/.local/share/minesweeper/` and adds a Minesweeper entry (with an icon) to your app launcher. It opens as an app window in Chrome, Chromium, Brave, Edge or Vivaldi if you have one, and in your default browser otherwise:

```bash
curl -fsSL https://raw.githubusercontent.com/cob-tux/minesweeper/main/install.sh | bash -s -- --desktop
```

No sudo. It is safe to run again, and replaced files are kept as `*.bak-<date>`. Use `--dry-run` to preview and `--uninstall` to remove it.

You don't need to install anything, though: **just play at https://cob-tux.github.io/minesweeper/**, or download [`index.html`](https://raw.githubusercontent.com/cob-tux/minesweeper/main/index.html) and open it in a browser.

With no option, `install.sh` picks Game Vibes if it finds Omarchy and the launcher entry otherwise.

## What is in this repo

- `index.html`: the self-contained game (three.js is built in). This is what the website and the desktop install use.
- `game-vibes/minesweeper/`: the same game in Game Vibes format, loading three.js from the copy Game Vibes keeps beside its games (`../three.min.js`), plus `icon.svg`.
- `install.sh`: the installer described above.

Uses [three.js](https://threejs.org) (MIT).
