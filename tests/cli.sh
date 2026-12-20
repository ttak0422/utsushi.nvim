#!/bin/sh
set -eu
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export UTSUSHI_CHROME="$tmp/missing-chrome"
cat >"$tmp/scene.lua" <<'LUA'
vim.api.nvim_set_current_line(" Hello")
LUA
cat >"$tmp/spec.lua" <<'LUA'
return {
  themes = { { colorscheme = "default" } },
  scenes = { { path = vim.env.SCENE } },
}
LUA
export SCENE="$tmp/scene.lua"
check_exit() {
  expected=$1
  shift
  actual=0
  "$@" >"$tmp/stdout" 2>"$tmp/stderr" || actual=$?
  if [ "$expected" -ne "$actual" ]; then
    cat "$tmp/stdout" "$tmp/stderr"
    exit 1
  fi
}

check_exit 2 ./bin/utsushi build "$tmp/spec.lua" --png --out "$tmp/failure"
test ! -e "$tmp/failure/index.html"
check_exit 0 ./bin/utsushi build "$tmp/spec.lua" --out "$tmp/gallery"
grep -Fq "$tmp/gallery/index.html" "$tmp/stdout"
test -s "$tmp/gallery/artifacts.json"
test -s "$tmp/gallery/scene--default.json"
grep -q "Hello" "$tmp/gallery/scene--default.svg"
grep -q "Hello" "$tmp/gallery/index.html"
echo 'cli: ok'
