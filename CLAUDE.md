# Chess overlay — project instructions

Omarchy bar widget: Chess.com's own web page in a Chromium app window,
floating see-through over a video in a corner. The repo root is the plugin
(`manifest.json`, entry point `Panel.qml`).

## Read first

`docs/NOTES.md`: the measured window sizes (board × (board + 172)), the
start-a-game flow, and why there is no browser extension. Measure, don't
estimate: if a number isn't there, measure it before relying on it.

## Rules

- **Never touch the page.** No extension, no injected CSS/JS, no keys or
  clicks sent to the window. Everything is window size, position, opacity
  and pinning (Chess.com User Agreement 4(C); docs/NOTES.md).
- **Ask before resizing or capturing the user's chess window.** Its title
  doesn't change during a game, so `hyprctl clients` can't tell if one is
  running.
- **Nothing is written inside the plugin folder** at runtime: the Omarchy
  shell watches it and reloads every plugin on a write. Settings go to
  `~/.config/chess-overlay/settings.conf`, rules to
  `~/.config/hypr/chess-overlay.lua`.
- The board size must be a multiple of 8 everywhere (script, rules, slider).
  The `+ 172` lives in both `bin/chess-overlay` and the rules template; keep
  them equal (the tests check both).

## Files

| Path | What |
|---|---|
| `bin/chess-overlay` | Everything: play/full/close, settings, status, install/uninstall |
| `hypr/chess-overlay.lua.in` | Hyprland rules template; `install` bakes in the script and settings paths |
| `Panel.qml` | The bar widget; runs the script, shows `status` |
| `tests/` | `lua tests/rules_test.lua` and `tests/script_test.sh` (fake hyprctl, throwaway config folder; never touch the real compositor) |

The user's personal version (with the extension) lives in
`~/omarchy-dotfiles` and is separate from this repo.
