local function hex(rgb)
  return ("#%06x"):format(rgb)
end

local function style(def, defaults)
  local attr, names = def[2], {}
  for _, info in ipairs(def[4]) do
    for _, key in ipairs({ "ui_name", "hi_name" }) do
      local name = info[key]
      if name and not vim.tbl_contains(names, name) then names[#names + 1] = name end
    end
  end
  if #names == 0 then names[1] = "Normal" end
  local fg, bg = attr.foreground or defaults[1], attr.background or defaults[2]
  if attr.reverse then fg, bg = bg, fg end
  return {
    fg = hex(fg), bg = hex(bg), sp = attr.special and hex(attr.special),
    groups = names, bold = attr.bold, italic = attr.italic, strikethrough = attr.strikethrough,
    underline = attr.underline, undercurl = attr.undercurl, underdouble = attr.underdouble,
    underdotted = attr.underdotted, underdashed = attr.underdashed,
  }
end

-- Neovim sends an already composited grid with zero-based, end-exclusive
-- coordinates. Keep the empty cell following a wide glyph.
local function write_line(lines, event)
  local row, col, hl = lines[event[2] + 1], event[3], nil
  for _, cell in ipairs(event[4]) do
    hl = cell[2] or hl
    for _ = 1, cell[3] or 1 do
      col = col + 1
      row[col] = { text = cell[1], hl = hl }
    end
  end
end

local function scroll(lines, e)
  local top, bottom, left, right, dy, dx = e[2], e[3], e[4], e[5], e[6], e[7]
  local moved = {}
  for y = top + 1, bottom do
    moved[y] = {}
    for x = left + 1, right do
      if y + dy > top and y + dy <= bottom and x + dx > left and x + dx <= right then
        moved[y][x] = lines[y + dy][x + dx]
      end
    end
  end
  for y = top + 1, bottom do
    for x = left + 1, right do lines[y][x] = moved[y][x] end
  end
end

return function(data, scheme, cols, rows)
  local lines, styles, ids = {}, {}, {}
  local defs = { [0] = { 0, {}, {}, {} } }
  local defaults, cursor, attached, flushed, done

  local function apply(name, e)
    if name == "flush" then
      flushed = attached
    elseif name == "default_colors_set" then
      defaults = e
    elseif name == "hl_attr_define" then
      defs[e[1]] = e
    elseif name == "grid_resize" or name == "grid_clear" then
      if name == "grid_resize" then
        assert(e[2] == cols and e[3] == rows, "unexpected UI size, check cols and rows")
      end
      for y = 1, rows do
        lines[y] = {}
        if name == "grid_clear" then
          for x = 1, cols do lines[y][x] = { text = " ", hl = 0 } end
        end
      end
    elseif name == "grid_cursor_goto" then
      cursor = { row = e[2] + 1, col = e[3] + 1 }
    elseif name == "grid_line" then
      write_line(lines, e)
    elseif name == "grid_scroll" then
      scroll(lines, e)
    else
      return
    end
    if name ~= "flush" then flushed = false end
  end

  local unpacker, offset = vim.mpack.Unpacker(), 1
  while offset <= #data do
    local msg
    msg, offset = unpacker(data, offset)
    assert(msg, "truncated Neovim response")
    if msg[1] == 2 and msg[2] == "redraw" then
      for _, batch in ipairs(msg[3]) do
        for i = 2, #batch do apply(batch[1], batch[i]) end
      end
    elseif msg[1] == 1 then
      if msg[3] ~= vim.NIL then error("Neovim: " .. msg[3][2]) end
      if msg[2] == 1 then attached = true end
      if msg[2] == 2 then
        done = msg[4] == true
        break -- Ignore any further events from shutdown.
      end
    end
  end
  assert(done and flushed and cursor and defaults, "incomplete Neovim frame (missing response or flush)")
  for y = 1, rows do
    for x = 1, cols do
      local cell = assert(lines[y] and lines[y][x], "incomplete Neovim grid")
      local hl = cell.hl
      if not ids[hl] then
        styles[#styles + 1] = style(assert(defs[hl], "undefined Neovim highlight"), defaults)
        ids[hl] = #styles
      end
      cell.hl = ids[hl]
    end
  end
  return {
    cols = cols, rows = rows, colorscheme = scheme, cursor = cursor, lines = lines, styles = styles,
  }
end
