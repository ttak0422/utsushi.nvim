local svg = require("utsushi.svg")

-- Only public labels, visible cells and highlights belong in a published gallery.
-- In particular, do not serialize runtime paths or scene source code.
return function(spec, items, attribution)
  local path = spec.template or assert(vim.api.nvim_get_runtime_file("lua/utsushi/gallery.html", false)[1])
  local html = table.concat(vim.fn.readfile(path), "\n")
  assert(html:find("{{figures}}", 1, true), "missing {{figures}} in " .. path)
  local figures, meta = {}, {}
  for i, item in ipairs(items) do
    local f = item.frame
    local map = {}
    for y, line in ipairs(f.lines) do
      map[y] = {}
      for x, cell in ipairs(line) do map[y][x] = cell.hl end
    end
    meta[i] = {
      scene = item.scene, theme = item.theme, file = item.stem .. ".svg",
      cursor = f.cursor, styles = f.styles, map = map,
    }
    figures[i] = '<div class="shot"' .. (i == 1 and '' or ' hidden') .. '>' .. item.svg .. '</div>'
  end
  local data = {
    frames = meta,
    themes = vim.tbl_map(function(t) return t.name or t.colorscheme end, spec.themes),
    scenes = vim.tbl_map(function(s) return s.name or s.id or vim.fn.fnamemodify(s.path, ":t:r") end, spec.scenes),
    cw = svg.cw, ch = svg.ch, px = svg.px, py = svg.py,
  }
  return (html:gsub("{{(%w+)}}", {
    title = svg.escape(spec.title or "Neovim"),
    credit = attribution or "",
    figures = table.concat(figures, "\n"),
    data = (vim.json.encode(data, { sort_keys = true }):gsub("<", "\\u003c")),
  }))
end
