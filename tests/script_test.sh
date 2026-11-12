#!/bin/bash

# Run bin/chess-overlay against a fake hyprctl and launcher, in a throwaway
# config folder, so nothing reaches the real compositor or Hyprland config.
# Run from anywhere: tests/script_test.sh

set -uo pipefail

repo="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
failures=0

mkdir -p "$tmp/bin" "$tmp/config/hypr" "$tmp/home" "$tmp/dotfiles"
echo '[]' >"$tmp/clients.json"

# hyprctl: logs every call; `clients -j` reads clients.json; one 2560x1440
# monitor at x=1920, like a second screen
cat >"$tmp/bin/hyprctl" <<EOF
#!/bin/bash
echo "\$*" >>"$tmp/hyprctl.log"
case "\$1 \${2:-}" in
"clients -j") cat "$tmp/clients.json" ;;
"monitors -j") echo '[{"id":0,"x":1920,"y":0,"width":2560,"height":1440}]' ;;
"configerrors "*) ;;
*) echo ok ;;
esac
EOF

# The launcher "opens" a window: an overlay-shaped client, as the rules would
cat >"$tmp/bin/omarchy-launch-webapp" <<EOF
#!/bin/bash
echo "\$*" >>"$tmp/launch.log"
echo '[{"address":"0xabc","class":"chrome-www.chess.com__play_online-Default","monitor":0,"pinned":true,"tags":[]}]' >"$tmp/clients.json"
EOF
chmod +x "$tmp/bin/hyprctl" "$tmp/bin/omarchy-launch-webapp"

run() {
  env -i PATH="$tmp/bin:/usr/bin:/bin" HOME="$tmp/home" XDG_CONFIG_HOME="$tmp/config" \
    HYPRLAND_INSTANCE_SIGNATURE=test "$repo/bin/chess-overlay" "$@"
}

fail() {
  failures=$((failures + 1))
  echo "FAIL $*"
}

expect_out() { # name, expected substring, command...
  local name=$1 want=$2 out
  shift 2
  out=$(run "$@" 2>&1) || true
  [[ $out == *"$want"* ]] || fail "$name: output lacks '$want':"$'\n'"$out"
}

expect_exit() { # name, code, command...
  local name=$1 want=$2 code=0
  shift 2
  run "$@" >/dev/null 2>&1 || code=$?
  ((code == want)) || fail "$name: exit $code, want $want"
}

log_has() { # name, substring
  grep -qF -- "$2" "$tmp/hyprctl.log" || fail "$1: hyprctl never got '$2'"
}

settings="$tmp/config/chess-overlay/settings.conf"
main="$tmp/config/hypr/hyprland.lua"
rules="$tmp/config/hypr/chess-overlay.lua"
line="dofile(\"$rules\")"

# ---- before anything is installed
expect_out "status defaults" $'board=560\ncorner=bottom-right\ngap=40\nopacity=0.5\ninstalled=false\nopen=false\nfull=false' status
expect_exit "install needs hyprland.lua" 1 install
expect_exit "play needs the rules" 1 play

# ---- install, into a hyprland.lua that is a symlink (dotfiles)
printf -- '-- my config\nrequire("hypr.bindings")\n' >"$tmp/dotfiles/hyprland.lua"
ln -s "$tmp/dotfiles/hyprland.lua" "$main"
expect_exit "install" 0 install
[[ -L $main ]] || fail "install replaced the hyprland.lua symlink"
[[ $(grep -cxF "$line" "$tmp/dotfiles/hyprland.lua") == 1 ]] || fail "install: dofile line not there exactly once"
ls "$main".bak.* >/dev/null 2>&1 || fail "install kept no backup"
grep -q '@' "$rules" && fail "install left a @MARKER@ in $rules"
grep -qF "\"$settings\"" "$rules" || fail "install: rules don't read $settings"
grep -qF "'$repo/bin/chess-overlay'" "$rules" || fail "install: rules don't call this script"
log_has "install reloads" "reload"
lua -e "hl = { window_rule = function() end, bind = function() end, dsp = { exec_cmd = function() end } } dofile('$rules')" ||
  fail "install: generated rules don't run"
expect_out "status installed" "installed=true" status

expect_exit "install twice" 0 install
[[ $(grep -cxF "$line" "$tmp/dotfiles/hyprland.lua") == 1 ]] || fail "second install added the line again"

# Rules from a hand-made setup get a warning
printf 'local chess = { class = "^chrome-www\\\\.chess\\\\.com__.*$" }\n' >"$tmp/config/hypr/chess.lua"
expect_out "warns about other rules" "$tmp/config/hypr/chess.lua" install
rm "$tmp/config/hypr/chess.lua"

# ---- settings
expect_exit "board not a multiple of 8" 1 set board 561
expect_exit "board too small" 1 set board 312
expect_exit "corner junk" 1 set corner middle
expect_exit "gap junk" 1 set gap -3
expect_exit "board 568" 0 set board 568
grep -qx 'board=568' "$settings" || fail "set board didn't save"
expect_out "status board" "board=568" status
sed -i 's/^board=.*/board=561/' "$settings"
expect_out "older board rounds down" "board=560" status
expect_exit "board 568 again" 0 set board 568

expect_exit "opacity step" 0 opacity +0.05
grep -qx 'opacity=0.55' "$settings" || fail "opacity +0.05 from 0.5: $(grep opacity "$settings")"
expect_exit "opacity ceiling" 0 opacity 5
grep -qx 'opacity=1.00' "$settings" || fail "opacity 5: $(grep opacity "$settings")"
expect_exit "opacity floor" 0 opacity -2
grep -qx 'opacity=0.20' "$settings" || fail "opacity -2: $(grep opacity "$settings")"
expect_exit "opacity junk" 1 opacity abc
expect_exit "opacity back" 0 opacity 0.5

# ---- play: opens the window, then makes it the full page
: >"$tmp/hyprctl.log"
expect_exit "play" 0 play
grep -qF "https://www.chess.com/play/online" "$tmp/launch.log" || fail "play didn't open Chess.com"
log_has "play unpins" 'hl.dsp.window.pin({ window = "address:0xabc" })'
log_has "play resizes to full" 'x = 1200, y = 900'
log_has "play centers" 'hl.dsp.window.center'
log_has "play makes it solid" 'value = "1 override"'
log_has "play tags it" 'tag = "+chess-full"'
log_has "play focuses it" 'hl.dsp.focus'

# ---- full, on a full-page window: back to the overlay, board + 172 tall
echo '[{"address":"0xabc","class":"chrome-www.chess.com__play_online-Default","monitor":0,"pinned":false,"tags":["chess-full"]}]' >"$tmp/clients.json"
expect_out "status full" $'open=true\nfull=true' status
: >"$tmp/hyprctl.log"
expect_exit "full to overlay" 0 full
log_has "overlay size" 'x = 568, y = 740'
log_has "overlay corner" "x = $((1920 + 2560 - 568 - 40)), y = $((1440 - 740 - 40))"
log_has "overlay opacity" 'value = "0.50 override"'
log_has "overlay pins" 'hl.dsp.window.pin({ window = "address:0xabc" })'
log_has "overlay untags" 'tag = "-chess-full"'

# play on an open full-page window only focuses it
: >"$tmp/hyprctl.log"
: >"$tmp/launch.log"
expect_exit "play when full" 0 play
[[ -s $tmp/launch.log ]] && fail "play opened a second window"
grep -qF 'resize' "$tmp/hyprctl.log" && fail "play resized a full-page window"
log_has "play focuses the open one" 'hl.dsp.focus'

expect_exit "close" 0 close
log_has "close" 'hl.dsp.window.close({ window = "address:0xabc" })'

# ---- uninstall
expect_exit "uninstall" 0 uninstall
[[ -L $main ]] || fail "uninstall replaced the hyprland.lua symlink"
grep -qF "chess-overlay" "$tmp/dotfiles/hyprland.lua" && fail "uninstall left a line: $(cat "$tmp/dotfiles/hyprland.lua")"
grep -qxF 'require("hypr.bindings")' "$tmp/dotfiles/hyprland.lua" || fail "uninstall lost the rest of hyprland.lua"
[[ -e $rules ]] && fail "uninstall left $rules"
[[ -f $settings ]] || fail "uninstall removed the settings"
expect_out "status after uninstall" "installed=false" status
expect_exit "uninstall twice" 0 uninstall

if ((failures)); then
  echo "$failures failed"
  exit 1
fi
echo "script_test: ok"
