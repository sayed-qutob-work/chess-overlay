# Notes: what was measured, and why it's built this way

Every number here was measured. Anything not listed was not; measure it
before building on it.

## Setup it was measured on

Omarchy 4.5 (4.5.0-3), Hyprland 0.56.2, Chromium, on a 2560 × 1440 monitor
at scale 1 (2026-11-12).

## Chess.com's page at overlay size (2026-11-12)

Measured by resizing the app window with `hyprctl`, capturing only that
window with `grim`, and finding the board's edges from the square pattern
(25 window sizes; the browser extension below turned off).

| What | Measured |
|---|---|
| Layout | Narrow (sidebar under the board) up to at least 900px wide; wide (sidebar beside the board) at 1000px |
| Above the board | 106px at every width: Chess.com's top bar plus the opponent's row |
| Below the board | 66px: your own row, the clock box from +10 to +50; the New Game panel starts right after |
| Window for a board of B | Exactly **B × (B + 172)**, at B = 320, 400, 560, 760. At B + 171 the board drops to B − 8 |
| Board width | A multiple of 8 (whole-pixel squares). A 561px window gets a 560 board and a 1px gap |
| Too-short window | The board shrinks to fit: 561 × 611 gives a 432 board, with 64px empty on each side |
| Full page, 1200 × 900 | Wide layout, 568 board, sidebar beside it |

## Starting a game (2026-11-12)

- In the narrow layout a freshly opened window comes up scrolled down to the
  New Game panel, with only the bottom of the board in view.
- After Start Game, Chess.com does **not** scroll back up to the board (seen
  by the user in a real game).
- Resizing to 1200 × 900 and back puts the page at the top: measured in the
  lobby, and confirmed by the user in a game with the Full page and Overlay
  buttons. That's why `play` opens the full page and Overlay shrinks it.
- The window title stays "Play Chess Online for FREE - 2 Player Chess -
  Chess.com" during a game, so nothing outside the page can tell a game
  started; switching to the overlay is a click.

## Why there's no browser extension

The version this came from used a Chromium extension that hid everything
but the board and clocks with CSS, and clicked the time control and Start
Game for you. It made a smaller window possible (board + 50), but:

- Chess.com's User Agreement, section 4(C), bars using "automation software
  (bots), hacks, modifications (mods) or any other unauthorized third-party
  software designed to modify the Services", and any process that
  circumvents "the navigational structure or presentation of the Services".
  The Fair Play Policy names "browser extensions" in its list of what not to
  use during play. The penalty is a closed account, labelled publicly. Both
  pages read on 2026-11-12, last updated March 25, 2026.
- Its script found buttons by their English text, so it did nothing for
  anyone using Chess.com in another language, and it depended on
  Chess.com's class names.
- `omarchy plugin add` can't install a browser extension.

Hiding the New Game panel is what made the auto-click necessary; with the
page left alone, Chess.com's own panel does the job.

## Not measured yet

- Browsers other than Chromium. The window rules match any
  `<browser>-www.chess.com__…` class, but only Chromium's was seen.
- Monitors smaller than 1200 × 900, where the full page is clamped to the
  monitor's size.
- Scales other than 1.
