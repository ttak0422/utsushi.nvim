-- All content is a fixture. No local files or language servers are needed.
local api = vim.api
vim.o.number = true
vim.o.numberwidth = 4
vim.o.signcolumn = "yes:1"
vim.o.statuscolumn = "%s%=%l %#Normal# "
vim.o.cursorline = true
vim.opt.fillchars:append({ eob = " " })
vim.o.showmode = false
vim.o.statusline = "  %#ModeMsg#NORMAL%*   tide.lua  %=%#Type#Lua%*    %l:%c   "
vim.bo.filetype = "lua"
api.nvim_buf_set_lines(0, 0, -1, false, {
  'local ocean = require("coast.ocean")',
  '',
  '-- 潮見表 · Tides along the Shōnan coast',
  'local function forecast(port, hour)',
  '  local level = ocean.height(port, hour)',
  '  if level > 1.5 then',
  '    return "high", level',
  '  end',
  '  return "low", level',
  'end',
  '',
  'local port = "江ノ島"',
  'for hour = 6, 18, 3 do',
  '  local tide, height = forecast(port, hour)',
  '  print(("%02d:00  %s  %.2fm"):format(hour, tide, height))',
  'end',
})
vim.treesitter.start(0, "lua")
api.nvim_win_set_cursor(0, { 5, 22 })
