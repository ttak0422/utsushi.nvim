local read_frame = require("utsushi.grid")

-- Run trusted scene code in a fresh editor. Keep the pipe open until the scene
-- returns: a queued :qa! request would interrupt a scene inside vim.wait().
local run = [[
  local opts = ...
  local ok, err = xpcall(function()
    local paths = opts.rtp
    table.insert(paths, vim.env.VIMRUNTIME)
    table.insert(paths, vim.fn.fnamemodify(vim.v.progpath, ":h:h") .. "/lib/nvim")
    vim.opt.runtimepath = paths
    vim.opt.packpath = paths
    vim.o.termguicolors = true
    vim.o.cmdheight = 0
    vim.o.laststatus = 2
    if opts.background then vim.o.background = opts.background end
    vim.cmd.colorscheme(opts.colorscheme)
    dofile(opts.scene)
    vim.cmd("redraw!")
    -- :redraw! alone can leave grid_cursor_goto at the initial position.
    vim.api.nvim__redraw({ cursor = true, flush = true })
  end, debug.traceback)
  vim.schedule(function() vim.cmd("noautocmd qa!") end)
  if not ok then error(err) end
  return true
]]

local function positive(value, name)
  assert(type(value) == "number" and value > 0 and value % 1 == 0, name .. " must be a positive integer")
  return value
end

return function(opts)
  local cols = positive(opts.cols or 72, "cols")
  local rows = positive(opts.rows or 20, "rows")
  local timeout = positive(opts.timeout or 5000, "timeout")
  local scene = {
    scene = assert(opts.scene, "scene path required"),
    colorscheme = opts.colorscheme or "default",
    background = opts.background,
    rtp = opts.rtp or {},
  }
  assert(type(scene.scene) == "string" and vim.fn.filereadable(scene.scene) == 1,
    "unreadable scene: " .. tostring(scene.scene))
  assert(vim.islist(scene.rtp), "rtp must be a list of runtime paths")

  local ui = { rgb = true, ext_linegrid = true, ext_hlstate = true }
  local request = vim.mpack.encode({ 0, 1, "nvim_ui_attach", { cols, rows, ui } })
    .. vim.mpack.encode({ 0, 2, "nvim_exec_lua", { run, { scene } } })
  local child = vim.system({
    vim.v.progpath, "--embed", "--headless", "-u", "NONE", "-i", "NONE", "-n",
  }, { stdin = true })
  child:write(request)
  local result = child:wait(timeout)
  local context = ("%s (%s)"):format(scene.scene, scene.colorscheme)
  assert(result.code ~= 124, ("capture timed out after %d ms: %s"):format(timeout, context))
  assert(result.code == 0 and result.signal == 0,
    ("capture failed for %s (exit %s, signal %s): %s"):format(context, result.code, result.signal, result.stderr))
  return read_frame(result.stdout, scene.colorscheme, cols, rows)
end
