dofile("examples/scenes/editor.lua")
local api = vim.api
local ns = api.nvim_create_namespace("tides")
api.nvim_buf_set_text(0, 4, 22, 4, 28, { "hight" })
vim.diagnostic.config({ virtual_text = { prefix = "●", spacing = 3 }, signs = true })
vim.diagnostic.set(ns, 0, {
  { lnum = 4, col = 22, end_col = 27, severity = vim.diagnostic.severity.ERROR,
    message = "Unknown field", source = "Lua" },
})
api.nvim_win_set_cursor(0, { 5, 22 })
local buf = api.nvim_create_buf(false, true)
api.nvim_buf_set_lines(buf, 0, -1, false, {
  "  Did you mean height?",
  "",
  "  height(port, hour) → number",
})
local win = api.nvim_open_win(buf, false, {
  relative = "editor", col = 31, row = 5, width = 34, height = 3,
  border = "rounded", title = " Quick fix ", style = "minimal", focusable = false,
})
vim.wo[win].winhighlight = "FloatTitle:DiagnosticWarn"
for _, mark in ipairs({ { 0, 15, 21, "Function" }, { 2, 2, 8, "Function" }, { 2, 25, 31, "Type" } }) do
  api.nvim_buf_set_extmark(buf, ns, mark[1], mark[2], { end_col = mark[3], hl_group = mark[4] })
end
