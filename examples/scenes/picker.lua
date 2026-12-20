dofile("examples/scenes/editor.lua")
local api = vim.api
local buf = api.nvim_create_buf(false, true)
local files = {
  "lua/coast/tide.lua", "lua/coast/ocean.lua", "lua/coast/ports.lua",
  "lua/coast/init.lua", "tests/coast_spec.lua", "doc/coast.txt",
}
local lines = { "  ›  coast", "  " .. string.rep("─", 38) }
for _, path in ipairs(files) do lines[#lines + 1] = "     " .. path end
api.nvim_buf_set_lines(buf, 0, -1, false, lines)
local win = api.nvim_open_win(buf, true, {
  relative = "editor", col = 12, row = 3, width = 42, height = #lines,
  border = "rounded", title = " Find files ", title_pos = "center", style = "minimal",
  footer = " 1 / 6 ", footer_pos = "right",
})
local ns = api.nvim_create_namespace("picker")
api.nvim_buf_set_extmark(buf, ns, 0, 0, { end_col = 5, hl_group = "Special" })
api.nvim_buf_set_extmark(buf, ns, 1, 0, { end_col = #lines[2], hl_group = "FloatBorder" })
for i, path in ipairs(files) do
  local col = assert(path:find("coast", 1, true)) + 4
  api.nvim_buf_set_extmark(buf, ns, i + 1, col, { end_col = col + 5, hl_group = "Special" })
end
vim.wo[win].cursorline = true
api.nvim_win_set_cursor(win, { 3, 5 })
