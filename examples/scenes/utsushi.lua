-- Use the checked-out source so the README follows the code it documents.
vim.cmd.edit("lua/utsushi/init.lua")
vim.wo.number = true
vim.wo.numberwidth = 4
vim.wo.cursorline = true
vim.wo.statuscolumn = "%=%l %#Normal# "
vim.wo.statusline = "  %#ModeMsg#NORMAL%*   %f  %=%#Type#Lua%*    %l:%c   "
vim.treesitter.start(0, "lua")
vim.fn.search([[\VM.svg(frame)]], "W")
