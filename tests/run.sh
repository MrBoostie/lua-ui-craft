#!/usr/bin/env sh
set -eu

cd "$(dirname "$0")/../examples/pure-lua-ui"
lua_bin="${LUA_BIN:-lua}"
command -v "$lua_bin" >/dev/null 2>&1 || {
  echo "Lua interpreter not found; set LUA_BIN to lua5.4, lua5.3, or luajit" >&2
  exit 1
}
"$lua_bin" tests/test_ui.lua
"$lua_bin" tests/work.lua
"$lua_bin" ../../lua-ui-craft/scripts/replay.lua
