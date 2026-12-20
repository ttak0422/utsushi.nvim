local svg = require("utsushi.svg")
local M = {
  capture = require("utsushi.capture"),
  svg = svg.render,
}

function M.png(frame)
  return require("utsushi.png")(M.svg(frame))
end

function M.text(frame)
  local lines = {}
  for i, line in ipairs(frame.lines) do
    local chars = {}
    for col, cell in ipairs(line) do chars[col] = cell.text end
    lines[i] = table.concat(chars)
  end
  return table.concat(lines, "\n")
end

local function entry_name(name)
  assert(name:match("^[%w_][%w_.-]*$"), "invalid output name: " .. name .. " (set id explicitly)")
  return name
end

-- Replace individual files only after all captures and renders succeeded.
local function write_file(path, bytes)
  local fd, tmp = vim.uv.fs_mkstemp(path .. ".XXXXXX")
  assert(fd, tmp)
  local written, err = vim.uv.fs_write(fd, bytes, 0)
  local closed, close_err = vim.uv.fs_close(fd)
  if written == #bytes and closed then
    local ok, move_err = vim.uv.fs_rename(tmp, path)
    if ok then return end
    err = move_err
  end
  vim.uv.fs_unlink(tmp)
  error(err or close_err or ("incomplete write to " .. path))
end

local function capture_scene(spec, scene, theme)
  return M.capture({
    scene = scene.path, colorscheme = theme.colorscheme, background = theme.background,
    cols = spec.cols, rows = spec.rows, timeout = spec.timeout, rtp = spec.rtp,
  })
end

local function with_default_scene(spec)
  if spec.scenes and spec.scenes[1] then return spec end
  local path = assert(vim.api.nvim_get_runtime_file("examples/scenes/editor.lua", false)[1])
  return vim.tbl_extend("force", { cols = 68, rows = 17 }, spec, {
    scenes = { { name = "Editor", path = path } },
  })
end

local function credit(source)
  if not source then return "" end
  assert(type(source.name) == "string" and source.name:find("%S"), "source.name is required")
  assert(type(source.url) == "string" and source.url:match("^https://[^/%s]+%S*$"), "source.url must use HTTPS")
  return ('Colorscheme from <a href="%s">%s</a>'):format(svg.escape(source.url), svg.escape(source.name))
end

-- Render only the cover scene for README authors. Leave their Markdown untouched.
function M.readme(spec, opts)
  local out = opts and opts.out or "assets/utsushi"
  local attribution = credit(spec.source)
  spec = with_default_scene(spec)
  local scene = spec.scenes[1]
  local readme = require("utsushi.readme")
  local images, variants = {}, {}
  assert(vim.islist(spec.themes) and #spec.themes > 0, "themes required")
  for _, theme in ipairs(spec.themes) do
    local name = entry_name(theme.id or theme.colorscheme) .. ".png"
    assert(not images[name], "duplicate output: " .. name)
    local frame = capture_scene(spec, scene, theme)
    local label = theme.name or theme.colorscheme
    local image, w, h = M.svg(frame)
    if spec.framed == true then
      image, w, h = readme.frame(frame, spec.title, label, image, w, h)
    end
    images[name] = require("utsushi.png")(image, w, h)
    variants[#variants + 1] = { name = label, file = name, background = theme.background }
  end
  local markup = readme.markdown(spec.title, variants, out)
  vim.fn.mkdir(out, "p")
  for name, bytes in pairs(images) do write_file(out .. "/" .. name, bytes) end
  return attribution == "" and markup or attribution .. "\n\n" .. markup
end

function M.build(spec, opts)
  opts = opts or {}
  local out = opts.out or "out"
  local attribution = credit(spec.source)
  assert(vim.islist(spec.themes) and #spec.themes > 0, "themes required")
  assert(spec.scenes == nil or (vim.islist(spec.scenes) and #spec.scenes > 0), "scenes required")
  spec = with_default_scene(spec)
  local files, items, artifacts = {}, {}, {}
  for i, scene in ipairs(spec.scenes) do
    local id = entry_name(scene.id or vim.fn.fnamemodify(scene.path, ":t:r"))
    for j, theme in ipairs(spec.themes) do
      local stem = id .. "--" .. entry_name(theme.id or theme.colorscheme)
      assert(not files[stem .. ".json"], "duplicate output: " .. stem)
      local frame = capture_scene(spec, scene, theme)
      local image, w, h = M.svg(frame)
      files[stem .. ".json"] = vim.json.encode(frame, { sort_keys = true }) .. "\n"
      files[stem .. ".svg"] = image
      if opts.png then files[stem .. ".png"] = require("utsushi.png")(image, w, h) end
      items[#items + 1] = { scene = i, theme = j, stem = stem, frame = frame, svg = image }
      artifacts[#artifacts + 1] = {
        scene = id, colorscheme = frame.colorscheme, json = stem .. ".json",
        svg = stem .. ".svg", png = opts.png and stem .. ".png" or nil,
      }
    end
  end

  local page = require("utsushi.gallery")(spec, items, attribution)
  vim.fn.mkdir(out, "p")
  for name, bytes in pairs(files) do write_file(out .. "/" .. name, bytes) end
  write_file(out .. "/index.html", page)
  write_file(out .. "/artifacts.json", vim.json.encode(artifacts, { sort_keys = true }) .. "\n")
  return #items, artifacts
end

return M
