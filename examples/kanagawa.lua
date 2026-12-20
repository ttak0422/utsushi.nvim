local gallery = dofile("examples/builtin.lua")
gallery.title = "Kanagawa"
gallery.source = { name = "rebelot/kanagawa.nvim", url = "https://github.com/rebelot/kanagawa.nvim" }
gallery.rtp = { assert(vim.env.KANAGAWA_RTP, "Set KANAGAWA_RTP to the kanagawa.nvim directory") }
gallery.cols, gallery.rows = 72, 21
gallery.scenes[1] = {
  id = "editor", name = "Editor", path = "examples/scenes/utsushi.lua",
}
gallery.themes = {
  { name = "Wave", colorscheme = "kanagawa-wave" },
  { name = "Dragon", colorscheme = "kanagawa-dragon" },
  { name = "Lotus", colorscheme = "kanagawa-lotus", background = "light" },
}
return gallery
