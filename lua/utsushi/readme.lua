local escape = require("utsushi.svg").escape
local M = {}

-- Sample the actual foreground colors used in the scene, keeping their semantic order.
local function palette(frame)
  local groups = {}
  for _, style in ipairs(frame.styles) do
    for _, group in ipairs(style.groups) do groups[group] = groups[group] or style end
  end
  local normal = groups.Normal or frame.styles[1]
  local colors, seen = {}, { [normal.fg] = true }
  for _, group in ipairs({ "@keyword.return", "Number", "Operator", "String", "Type", "Special", "Function", "Keyword" }) do
    local color = groups[group] and groups[group].fg
    if color and not seen[color] then
      colors[#colors + 1], seen[color] = color, true
    end
  end
  return normal, colors
end

function M.frame(frame, title, name, image, w, h)
  local normal, colors = palette(frame)
  local label = title and title ~= name and title .. "  ·  " .. name or name
  local width, height = w + 56, h + 98
  local dots = {}
  local max_dots = math.min(#colors, math.max(0, math.floor((w - vim.fn.strdisplaywidth(label) * 16 - 28) / 24)))
  for i = 1, max_dots do
    dots[i] = ('<circle cx="%d" cy="36" r="8" fill="%s"/>'):format(width - 36 - (max_dots - i) * 24, colors[i])
  end
  local size = math.min(27, w / math.max(1, vim.fn.strdisplaywidth(label)))
  local outer = ([[
<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d">
  <defs>
    <linearGradient id="wash" x2="1" y2="1">
      <stop stop-color="%s" stop-opacity=".22"/>
      <stop offset="1" stop-color="%s" stop-opacity=".08"/>
    </linearGradient>
    <clipPath id="rounded"><rect width="%d" height="%d" rx="10"/></clipPath>
    <filter id="shadow" x="-10%%" y="-20%%" width="120%%" height="140%%">
      <feDropShadow dx="0" dy="6" stdDeviation="9" flood-opacity=".23"/>
    </filter>
  </defs>
  <rect width="100%%" height="100%%" fill="%s"/>
  <rect width="100%%" height="100%%" fill="url(#wash)"/>
  <text x="28" y="45" font-family="Iowan Old Style, Georgia, serif" font-size="%g" fill="%s">%s</text>
  %s
  <g transform="translate(28 70)">
    <rect width="%d" height="%d" rx="10" fill="%s" filter="url(#shadow)"/>
    <g clip-path="url(#rounded)">%s</g>
  </g>
</svg>]]):format(width, height, colors[#colors] or normal.fg, normal.fg,
    w, h, normal.bg, size, normal.fg, escape(label), table.concat(dots), w, h, normal.bg, image)
  return outer, width, height
end

function M.markdown(title, variants, out)
  local prefix = vim.fs.relpath(vim.fn.getcwd(), vim.fs.abspath(out))
  assert(prefix, "For README-relative image links, choose an output directory inside the project")
  local path = "./" .. (prefix == "." and "" or prefix .. "/")
  path = path:gsub("[^%w/_.~-]", function(char) return ("%%%02X"):format(char:byte()) end)
  local dark, light
  for _, v in ipairs(variants) do
    if v.background == "light" then light = light or v else dark = dark or v end
  end
  local function img(v, alt)
    return ('<img src="%s" alt="%s" width="100%%">'):format(path .. v.file, escape(alt))
  end
  local alt = (title or "Neovim") .. " colorscheme in Neovim"
  local lines = {}
  if dark and light then
    lines = {
      "<picture>",
      ('  <source media="(prefers-color-scheme: dark)" srcset="%s">'):format(path .. dark.file),
      ('  <source media="(prefers-color-scheme: light)" srcset="%s">'):format(path .. light.file),
      "  " .. img(variants[1], alt),
      "</picture>",
    }
  else
    lines[1] = img(variants[1], alt .. " · " .. variants[1].name)
  end
  if #variants > 1 then
    for _, v in ipairs(variants) do
      if dark and light or v ~= variants[1] then
        lines[#lines + 1] = ("\n<details>\n<summary>%s</summary>\n\n%s\n\n</details>")
          :format(escape(v.name), img(v, alt .. " · " .. v.name))
      end
    end
  end
  return table.concat(lines, "\n") .. "\n"
end

return M
