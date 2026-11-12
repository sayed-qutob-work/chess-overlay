# Chess overlay

An [Omarchy](https://omarchy.org) bar widget that floats Chess.com over
whatever you're watching: the board and both clocks, see-through, pinned in
a corner of the screen.

## What it does, and what it doesn't

- It's Chess.com's own web page in a Chromium app window. The widget only
  sizes, places and fades that window. It doesn't change the page, add a
  browser extension, or click anything for you.
- You start games on Chess.com's own New Game panel. **Play** opens the page
  at full size, where that panel sits beside the board; **Overlay** then
  shrinks it into your corner.
- At overlay size Chess.com shows its top bar and both player rows, so the
  window is 172px taller than the board: a 560px board takes a 560 × 732
  window.
- It isn't affiliated with Chess.com, and you play under Chess.com's terms.

It needs Omarchy 4 (Hyprland's Lua config) and a Chromium-based browser for
web apps, which is Omarchy's default. Built on Omarchy 4.5 with Hyprland
0.56.2 and Chromium.

## Install

```bash
omarchy plugin add https://github.com/sayed-qutob-work/chess-overlay --enable
```

1. Omarchy asks you to confirm, because plugins run unsandboxed in the
   shell. Then it asks which bar section to use.
2. Click the chess icon in the bar and press **Set up**. It writes
   `~/.config/hypr/chess-overlay.lua` and adds one line to
   `~/.config/hypr/hyprland.lua`, backed up first.

## Use

1. **Play**: Chess.com opens at full size. Pick a time and press Start Game.
2. **Overlay**: the window shrinks into your corner, see-through, with the
   board at the top.
3. **Full page** brings back resign, draw, rematch and chat. **Close**
   closes the window.

The widget also sets the board size (320–760px), the opacity, the corner and
the gap from the screen edges. Changes apply to an open overlay straight
away. Super+Ctrl+[ and ] fade the board in and out.

Everything the widget does is a command you can bind or run yourself:

```
chess-overlay play | full | close | opacity <+N|-N|N>
              set <board|corner|gap> <value> | status | install | uninstall
```

It lives at
`~/.config/omarchy/plugins/io.github.sayed-qutob-work.chess-overlay/bin/chess-overlay`.

## Uninstall

```bash
~/.config/omarchy/plugins/io.github.sayed-qutob-work.chess-overlay/bin/chess-overlay uninstall
omarchy plugin remove io.github.sayed-qutob-work.chess-overlay
```

Your settings stay in `~/.config/chess-overlay/`; delete that folder too if
you don't want them.

## Why Play opens the full page

In a narrow window Chess.com puts its New Game panel under the board, and it
doesn't scroll back up when a game starts. From 1000px wide it puts the
panel beside the board instead. Shrinking from the full page back to the
overlay leaves the page at the top, so the board is in view without
scrolling. [docs/NOTES.md](docs/NOTES.md) has the measurements.

## License

MIT
