-- Load hypr/chess-overlay.lua.in the way `chess-overlay install` generates
-- it, with a stand-in for Hyprland's `hl`, and check the rules it makes for
-- several settings files. Run from the repo root: lua tests/rules_test.lua

local template = assert(io.open("hypr/chess-overlay.lua.in")):read("a")
local dir = os.getenv("TMPDIR") or "/tmp"
local settings_path = dir .. "/chess-overlay-rules-test.conf"
local rules_path = dir .. "/chess-overlay-rules-test.lua"
local failures = 0

local function load_rules(settings_text)
  os.remove(settings_path)
  if settings_text then
    local f = assert(io.open(settings_path, "w"))
    f:write(settings_text)
    f:close()
  end
  local generated = template:gsub("@SETTINGS@", settings_path):gsub("@SCRIPT@", "/plugin/bin/chess-overlay")
  local f = assert(io.open(rules_path, "w"))
  f:write(generated)
  f:close()

  local made = { rules = {}, binds = {} }
  hl = {
    window_rule = function(r) table.insert(made.rules, r) end,
    bind = function(keys, dispatcher, options) table.insert(made.binds, { keys = keys, cmd = dispatcher, options = options }) end,
    dsp = { exec_cmd = function(cmd) return cmd end },
  }
  dofile(rules_path)
  return made
end

local function find(made, key)
  for _, r in ipairs(made.rules) do
    if r[key] ~= nil then return r end
  end
end

local function check(name, got, want)
  if got ~= want then
    failures = failures + 1
    print(string.format("FAIL %s: got %s, want %s", name, tostring(got), tostring(want)))
  end
end

local function check_case(label, settings_text, want)
  local made = load_rules(settings_text)
  local size, move, opacity = find(made, "size"), find(made, "move"), find(made, "opacity")
  check(label .. " width", size.size[1], want.width)
  check(label .. " height", size.size[2], want.height)
  check(label .. " move x", move.move[1], want.x)
  check(label .. " move y", move.move[2], want.y)
  check(label .. " opacity", opacity.opacity, want.opacity)
  local base = find(made, "float")
  check(label .. " float", base.float, true)
  check(label .. " pin", base.pin, true)
  for _, r in ipairs(made.rules) do
    check(label .. " class", r.match.class, ".*www\\.chess\\.com__.*")
  end
  check(label .. " binds", #made.binds, 2)
  check(label .. " bind cmd", made.binds[1].cmd, "'/plugin/bin/chess-overlay' opacity -0.05")
end

-- No settings file yet: the defaults
check_case("defaults", nil, {
  width = 560, height = 732,
  x = "(monitor_w-560-40)", y = "(monitor_h-732-40)",
  opacity = "0.50 override 0.50 override",
})

-- An older file with a board that isn't a multiple of 8
check_case("rounded", "# comment\nboard=561\ncorner=top-left\ngap=0\nopacity=0.57\n", {
  width = 560, height = 732, x = "(0)", y = "(0)",
  opacity = "0.57 override 0.57 override",
})

check_case("top-right", "board=760\ncorner=top-right\ngap=12\nopacity=1\n", {
  width = 760, height = 932, x = "(monitor_w-760-12)", y = "(12)",
  opacity = "1.00 override 1.00 override",
})

-- Junk falls back to defaults or the nearest allowed value
check_case("junk", "board=abc\ncorner=middle\ngap=-5\nopacity=3\n", {
  width = 560, height = 732, x = "(monitor_w-560-0)", y = "(monitor_h-732-0)",
  opacity = "1.00 override 1.00 override",
})

check_case("too big", "board=1000\nopacity=0.1\n", {
  width = 760, height = 932, x = "(monitor_w-760-40)", y = "(monitor_h-932-40)",
  opacity = "0.20 override 0.20 override",
})

os.remove(settings_path)
os.remove(rules_path)
if failures > 0 then
  print(failures .. " failed")
  os.exit(1)
end
print("rules_test: ok")
