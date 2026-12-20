vim.opt.runtimepath:prepend(vim.fn.getcwd())
local u = require("utsushi")
local dir = vim.fn.tempname()
vim.fn.mkdir(dir)
local path = dir .. "/frame.lua"
local out = dir .. "/output"
local function read(name)
  return table.concat(vim.fn.readfile(out .. "/" .. name), "\n")
end
local function test()
  local minimal = { themes = { { colorscheme = "default" } } }
  local original = vim.deepcopy(minimal)
  assert(u.build(minimal, { out = out }) == 1)
  assert(not read("index.html"):find("rebelot", 1, true))
  assert(vim.deep_equal(minimal, original), "default scene mutated the manifest")
  local editor = vim.json.decode(read("editor--default.json"))
  assert(editor.cols == 68 and editor.rows == 17)
  assert(u.text(editor):find("ocean.height", 1, true))

  -- Keep the SVG supplied to the PNG encoder so this test needs no browser.
  local cwd, png = vim.fn.getcwd(), package.loaded["utsushi.png"]
  local success, failure = xpcall(function()
    vim.api.nvim_set_current_dir(dir)
    package.loaded["utsushi.png"] = function(image) return image end
    local plain = read("editor--default.svg")
    u.readme(minimal, { out = "output" })
    assert(read("default.png") == plain, "README and gallery should use the same plain screen")
    u.readme(vim.tbl_extend("force", minimal, { framed = true }), { out = "output" })
    local framed = read("default.png")
    assert(framed ~= plain and framed:find(plain, 1, true), "framed=true should wrap the screen")
  end, debug.traceback)
  package.loaded["utsushi.png"] = png
  vim.api.nvim_set_current_dir(cwd)
  assert(success, failure)

  local markdown = require("utsushi.readme").markdown
  local wave = { name = "Wave", file = "wave.png" }
  local lotus = { name = "Lotus", file = "lotus.png", background = "light" }
  local dragon = { name = "Dragon & dusk", file = "dragon.png" }
  local single = markdown("Theme", { wave }, "assets")
  assert(single:find('src="./assets/wave.png"', 1, true) and not single:find("<details>"))
  local multi = markdown("Theme", { wave, dragon, lotus }, "assets/test scheme")
  assert(multi:find('dark)" srcset="./assets/test%20scheme/wave.png"', 1, true))
  assert(multi:find('light)" srcset="./assets/test%20scheme/lotus.png"', 1, true))
  assert(multi:find("<summary>Dragon &amp; dusk</summary>", 1, true))
  local same = markdown("Theme", { wave, dragon }, "assets")
  assert(not same:find("<picture>") and same:find("<details>"))
  vim.fn.writefile({ [[vim.api.nvim_set_current_line("a </text> & </script> 日本")]] }, path)
  local scene = { path = path, name = "</script><img onerror='oops'>" }
  local spec = {
    title = "<Kanagawa & friends>",
    source = { name = "A & B", url = "https://example.org/theme?a=1&b=2" },
    scenes = { scene },
    themes = { { colorscheme = "default" }, { colorscheme = "habamax" } },
  }
  local opts = { out = out }
  assert(u.build(spec, opts) == 2)
  local html = read("index.html")
  assert(not html:find("<img onerror", 1, true))
  assert(html:find("&lt;Kanagawa &amp; friends&gt;", 1, true))
  assert(html:find('<a href="https://example.org/theme?a=1&amp;b=2">A &amp; B</a>', 1, true))
  local invalid = vim.tbl_extend("force", spec, { source = { name = "Invalid", url = "javascript:alert(1)" } })
  assert(not pcall(u.build, invalid, opts))
  assert(not html:find(dir, 1, true))
  local manifest = vim.json.decode(read("artifacts.json"))
  assert(#manifest == 2 and manifest[1].json == "frame--default.json" and not manifest[2].png)
  local image = read(manifest[1].svg)
  assert(image:find("&lt;/text&gt;", 1, true) and image:find("&amp;", 1, true))
  assert(html:find(image, 1, true), "gallery and exported SVG differ")
  local frame = vim.json.decode(read(manifest[1].json))
  assert(u.text(frame):find("a </text> & </script> 日本", 1, true))
  assert(u.build(spec, opts) == 2 and read("index.html") == html)
  local template = dir .. "/custom.html"
  vim.fn.writefile({ "<title>{{title}}</title><main>{{figures}}</main>" }, template)
  local custom = vim.tbl_extend("force", spec, { template = template })
  u.build(custom, { out = dir .. "/custom" })
  local rendered = table.concat(vim.fn.readfile(dir .. "/custom/index.html"), "\n")
  assert(rendered:find("<title>&lt;Kanagawa &amp; friends&gt;</title><main>", 1, true))
  assert(rendered:find(image, 1, true) and not rendered:find("{{figures}}", 1, true))
  vim.fn.writefile({ "<title>empty</title>" }, template)
  assert(not pcall(u.build, custom, opts))
  scene.id = "../escape"
  assert(not pcall(u.build, spec, opts))
  scene.id = nil
  spec.themes[2] = spec.themes[1]
  assert(not pcall(u.build, spec, opts))
  assert(read("index.html") == html, "last good build was overwritten")
end
local ok, err = xpcall(test, debug.traceback)
vim.fn.delete(dir, "rf")
if not ok then error(err) end
print("build: ok")
