return {
  title = "Neovim",
  cols = 68,
  rows = 17,
  themes = {
    { name = "Default", colorscheme = "default" },
    { name = "Habamax", colorscheme = "habamax" },
    { name = "Quiet", colorscheme = "quiet", background = "light" },
  },
  scenes = {
    { name = "Editor", path = "examples/scenes/editor.lua" },
    { name = "Diagnostics", path = "examples/scenes/diagnostics.lua" },
    { name = "Picker", path = "examples/scenes/picker.lua" },
  },
}
