local function find_chrome()
  local override = vim.env.UTSUSHI_CHROME
  local candidates = override and { override } or {
    "google-chrome",
    "google-chrome-stable",
    "chromium",
    "chromium-browser",
    "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
    "/Applications/Chromium.app/Contents/MacOS/Chromium",
  }
  for _, path in ipairs(candidates) do
    if vim.fn.executable(path) == 1 then
      return path
    end
  end
  error("PNG output requires Chrome or Chromium. Set UTSUSHI_CHROME to its executable path.")
end

-- The IHDR chunk stores width and height as big-endian 32-bit integers.
local function dimension(bytes, offset)
  local a, b, c, d = bytes:byte(offset, offset + 3)
  return ((a * 256 + b) * 256 + c) * 256 + d
end

local function render(dir, svg, width, height)
  local source, target = dir .. "/frame.svg", dir .. "/frame.png"
  assert(vim.fn.writefile(vim.split(svg, "\n", { plain = true }), source, "b") == 0, "Cannot write SVG")
  local result = vim.system({
    find_chrome(),
    "--headless",
    "--user-data-dir=" .. dir .. "/profile",
    "--no-first-run",
    "--no-default-browser-check",
    "--disable-background-networking",
    "--disable-sync",
    "--use-mock-keychain",
    "--hide-scrollbars",
    "--force-color-profile=srgb",
    "--force-device-scale-factor=2",
    ("--window-size=%d,%d"):format(width, height),
    "--screenshot=" .. target,
    vim.uri_from_fname(source),
  }, { timeout = 15000 }):wait()
  local file = result.code == 0 and io.open(target, "rb")
  if not file then
    error(("Chrome did not produce a PNG (exit %d). %s"):format(result.code, vim.trim(result.stderr)))
  end
  local bytes = file:read("*a")
  file:close()
  assert(bytes and #bytes >= 24 and bytes:sub(1, 8) == "\137PNG\r\n\26\n", "Invalid PNG from Chrome")
  local w, h = dimension(bytes, 17), dimension(bytes, 21)
  assert(w == width * 2 and h == height * 2,
    ("Chrome produced %dx%d pixels, expected %dx%d"):format(w, h, width * 2, height * 2))
  return bytes
end

return function(svg, width, height)
  assert(width > 0 and height > 0 and width % 1 == 0 and height % 1 == 0,
    "SVG dimensions must be positive integers")
  local dir = vim.fn.tempname()
  assert(vim.fn.mkdir(dir, "", tonumber("700", 8)) == 1, "Cannot create temporary Chrome directory")
  local ok, bytes = pcall(render, dir, svg, width, height)
  local deleted = vim.fn.delete(dir, "rf")
  if not ok then
    error(bytes, 0)
  end
  assert(deleted == 0, "Cannot remove temporary Chrome directory " .. dir)
  return bytes
end
