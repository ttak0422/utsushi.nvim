-- A run never crosses an attribute boundary or a variable-width glyph.
-- The column count comes from linegrid, independent of the browser's wcwidth.
local M = { cw = 10, ch = 22, px = 12, py = 10 }

function M.escape(s)
  return (s:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"):gsub('"', "&quot;"))
end

-- Join the most common float borders even when the fallback font has gaps.
local edges = {
  ["─"] = "M0 11H10", ["│"] = "M5 0V22",
  ["╭"] = "M5 22V16Q5 11 10 11", ["╮"] = "M0 11Q5 11 5 16V22",
  ["╰"] = "M5 0V6Q5 11 10 11", ["╯"] = "M0 11Q5 11 5 6V0",
  ["┌"] = "M5 22V11H10", ["┐"] = "M0 11H5V22",
  ["└"] = "M5 0V11H10", ["┘"] = "M0 11H5V0",
}

local function draw_run(out, text, style, x, y, width, cursor)
  local fg = cursor and style.bg or style.fg
  if edges[text] then
    out[#out + 1] = ('<path transform="translate(%d %d)" d="%s" fill="none" stroke="%s"/>')
      :format(x, y, edges[text], fg)
  elseif text:find("%S") then
    local font = (style.bold and ' font-weight="bold"' or "") .. (style.italic and ' font-style="italic"' or "")
    out[#out + 1] = ('<text x="%d" y="%d" fill="%s" textLength="%d" lengthAdjust="spacingAndGlyphs"%s>%s</text>')
      :format(x, y + 17, fg, width, font, (M.escape(text):gsub(" ", "&#160;")))
  end
  local function rule(offset, d, dash)
    out[#out + 1] = ('<path transform="translate(%d %d)" d="M0 0%s" fill="none" stroke="%s"%s/>')
      :format(x, y + offset, d, style.sp or fg, dash and ' stroke-dasharray="' .. dash .. '"' or "")
  end
  if style.undercurl then
    rule(20, ("l2.5 -1.5 2.5 1.5 2.5 -1.5 2.5 1.5"):rep(width / 10))
  elseif style.underdouble then
    rule(19, "h" .. width)
    rule(21, "h" .. width)
  elseif style.underline or style.underdotted or style.underdashed then
    rule(20, "h" .. width, style.underdotted and "1 2" or style.underdashed and "4 2")
  end
  if style.strikethrough then rule(11, "h" .. width) end
end

local function last_column(line, col, cursor)
  if line[col + 1] and line[col + 1].text == "" then return col + 1 end
  local cell = line[col]
  if col == cursor or #cell.text ~= 1 then return col end
  local last = col
  while last < #line and last + 1 ~= cursor do
    local next_cell = line[last + 1]
    if next_cell.hl ~= cell.hl or #next_cell.text ~= 1 then break end
    last = last + 1
  end
  return last
end

function M.render(frame)
  local width, height = frame.cols * M.cw + M.px * 2, frame.rows * M.ch + M.py * 2
  local rects, ink = {}, {}
  for row, line in ipairs(frame.lines) do
    local y = M.py + (row - 1) * M.ch
    local cursor = frame.cursor.row == row and frame.cursor.col
    local col, start, prev = 1, 0, nil
    local function fill_to(right)
      local top = row == 1 and 0 or y
      local bottom = row == frame.rows and height or y + M.ch
      rects[#rects + 1] = ('<rect x="%d" y="%d" width="%d" height="%d" fill="%s"/>')
        :format(start, top, right - start, bottom - top, prev)
      start = right
    end
    while col <= #line do
      local last = last_column(line, col, cursor)
      local x = M.px + (col - 1) * M.cw
      local style = frame.styles[line[col].hl]
      if prev and prev ~= style.bg then fill_to(x) end
      prev = style.bg
      local size = (last - col + 1) * M.cw
      if col == cursor then
        ink[#ink + 1] = ('<rect x="%d" y="%d" width="%d" height="%d" fill="%s"/>')
          :format(x, y, size, M.ch, style.fg)
      end
      local text = {}
      for i = col, last do text[#text + 1] = line[i].text end
      draw_run(ink, table.concat(text), style, x, y, size, col == cursor)
      col = last + 1
    end
    fill_to(width)
  end
  local svg = ('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d" role="img">')
    :format(width, height, width, height)
    .. '<title>Neovim · ' .. M.escape(frame.colorscheme) .. '</title>'
    .. '<g shape-rendering="crispEdges">' .. table.concat(rects) .. '</g>'
    .. [[<g font-family="JetBrains Mono, SFMono-Regular, Menlo, Consolas, monospace" font-size="16.5" style="white-space:pre;font-variant-ligatures:none" xml:space="preserve">]]
    .. table.concat(ink) .. '</g></svg>'
  return svg, width, height
end

return M
