vim.opt.runtimepath:prepend(vim.fn.getcwd())
local capture = require("utsushi.capture")
local dir = vim.fn.tempname()
vim.fn.mkdir(dir .. "/colors", "p")

local function fixture(name, source)
  local path = dir .. "/" .. name .. ".lua"
  assert(vim.fn.writefile(vim.split(source, "\n"), path) == 0)
  return path
end

local function fails(pattern, opts)
  local ok, err = pcall(capture, opts)
  assert(not ok and tostring(err):find(pattern, 1, true), tostring(err))
end

local function test_redraw()
  local read = require("utsushi.grid")
  local encode = vim.mpack.encode
  local start = encode({ 1, 1, vim.NIL, vim.NIL }) .. encode({ 2, "redraw", {
    { "default_colors_set", { 0xffffff, 0, 0 } },
    { "grid_resize", { 1, 4, 2 } },
    { "grid_cursor_goto", { 1, 0, 0 } },
    { "grid_line", { 1, 0, 0, { { "a", 0, 4 } } }, { 1, 1, 0, { { "b", 0, 4 } } } },
    { "grid_scroll", { 1, 0, 2, 1, 3, 1, 0 } },
  } })
  local fill = encode({ 2, "redraw", { { "grid_line", { 1, 1, 1, { { "x", 0 }, { "y" } } } } } })
  local flush = encode({ 2, "redraw", { { "flush", {} } } })
  local done = encode({ 1, 2, vim.NIL, true })
  assert(not pcall(read, start .. fill .. done, "default", 4, 2), "accepted missing flush")
  assert(not pcall(read, start .. flush .. done, "default", 4, 2), "accepted missing cells")
  local frame = read(start .. fill .. flush .. done, "default", 4, 2)
  for y, expected in ipairs({ "abba", "bxyb" }) do
    local text = vim.tbl_map(function(cell) return cell.text end, frame.lines[y])
    assert(table.concat(text) == expected)
  end
end

local function test()
  test_redraw()
  fixture("colors/testtheme", [[
    assert(vim.o.background == "light" and vim.o.termguicolors)
    vim.g.colors_name = "testtheme"
    vim.api.nvim_set_hl(0, "Probe", {
      fg = "#111122", bg = "#abcdef", sp = "#001234",
      bold = true, italic = true, undercurl = true, reverse = true,
    })
  ]])
  local scene = fixture("test scene", [[
    assert(vim.o.cmdheight == 0 and vim.o.laststatus == 2)
    assert(vim.g.colors_name == "testtheme")
    vim.o.statusline = "status"
    local a = vim.api
    local done = false
    vim.defer_fn(function()
      a.nvim_buf_set_lines(0, 0, -1, false, { "日本é", "hidden" })
      a.nvim_buf_set_extmark(0, a.nvim_create_namespace("test"), 0, 0, {
        hl_group = "Probe", end_col = 6, virt_text = { { "xyz", "Comment" } },
      })
      a.nvim_win_set_cursor(0, { 1, 6 })
      local buf = a.nvim_create_buf(false, true)
      a.nvim_buf_set_lines(buf, 0, -1, false, { "浮窓" })
      a.nvim_open_win(buf, false, {
        relative = "editor", row = 1, col = 0, width = 6, height = 1,
        style = "minimal", border = "rounded",
      })
      done = true
    end, 15)
    assert(vim.wait(1000, function() return done end))
  ]])
  local opts = {
    scene = scene, cols = 42, rows = 12, colorscheme = "testtheme",
    rtp = { dir }, background = "light",
  }
  local frame = capture(opts)
  assert(vim.deep_equal(frame, capture(opts)), "capture is not deterministic")
  assert(frame.colorscheme == "testtheme" and frame.cols == 42 and frame.rows == 12)
  assert(frame.cursor.row == 1 and frame.cursor.col == 5)
  local lines, first = frame.lines, frame.lines[1]
  assert(first[1].text == "日" and first[2].text == "" and first[3].text == "本")
  assert(first[5].text == "é" and first[7].text == "x")
  assert(first[1].hl == 1 and first[2].hl == 1)
  local style = frame.styles[1]
  assert(style.fg == "#abcdef" and style.bg == "#111122" and style.sp == "#001234")
  assert(style.bold and style.italic and style.undercurl and vim.tbl_contains(style.groups, "Probe"))
  assert(lines[2][1].text == "╭" and lines[3][2].text == "浮" and lines[3][4].text == "窓")
  assert(vim.tbl_contains(frame.styles[lines[2][1].hl].groups, "FloatBorder"))
  assert(lines[12][1].text == "s")
  for _, row in ipairs(lines) do
    assert(#row == 42)
    for _, cell in ipairs(row) do assert(frame.styles[cell.hl]) end
  end

  local empty = fixture("empty", "")
  local default = capture({ scene = empty })
  assert(default.colorscheme == "default" and #default.lines == 20 and #default.lines[1] == 72)
  fails("unreadable scene", { scene = dir .. "/missing.lua" })
  fails("testtheme", { scene = empty, colorscheme = "testtheme" })
  fails("broken scene", { scene = fixture("broken", 'error("broken scene")') })
  capture({ scene = fixture("switch", 'vim.cmd.colorscheme("habamax")') })
  fails("timed out", { scene = fixture("slow", "vim.wait(3000)"), timeout = 100 })
  fails("incomplete Neovim frame", { scene = fixture("quit", 'vim.cmd("qa!")') })
end

local ok, err = xpcall(test, debug.traceback)
vim.fn.delete(dir, "rf")
if not ok then error(err) end
print("capture: ok")
