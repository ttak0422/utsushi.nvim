---
name: neovim-pr-screenshots
description: Prepare and attach Neovim screenshots when drafting, opening, or updating a PR with visible changes to a plugin, theme, or editor configuration.
---

# Neovim PR screenshots

Start from the directory containing this file (in Claude Code, `${CLAUDE_SKILL_DIR}`). Resolve symlinks, go up two levels to the Utsushi checkout, and set `cli` to the absolute path of its `bin/utsushi` executable. Invoke it directly without changing shell or editor settings. The CLI runs trusted Lua. Review unfamiliar manifests, scenes, and plugins before running them. Use synthetic buffers without private paths, diagnostics, or tokens.

1. Choose a reproducible scene exercising the changed UI. If none exists, use a small Lua file that invokes the actual changed plugin with test data. Use the same scene, size, theme, Neovim version and fonts for base and head. Set `rtp` to the checkout being captured. No user init or plugin startup file runs automatically. For asynchronous UI, use `vim.wait` in the scene to let the UI finish loading.
2. Run from the directory the manifest expects. Use a fresh output directory per revision. Do not replace the current checkout to obtain a base. Use a trusted existing checkout or previously captured matching baseline. If only head is available, label it as such.
3. For each revision run `"$cli" build path/to/gallery.lua --png --out "$output"`. On success, use the PNG paths in `artifacts.json`. Leave any checks on the captured content to the project.
4. Select the fewest images that demonstrate the change. In an authorized PR workflow, use the project's approved attachment or hosting method, verify that reviewer-accessible URLs resolve to the correct images, and place the images beside a short description of the visible change. On updates, replace the previous screenshot section once. Keep the rest of the PR body intact. If an upload is ambiguous, inspect existing attachments before retrying.
5. Keep local paths, file URLs, and unverified remote URLs out of the PR. An artifact download page is a link, not an inline image URL. If publishing is unavailable or unauthorized, give the user local image paths and the draft section separately, and state that it has not been posted. Do not create a hosting branch or commit generated files just to obtain a URL.

Start with this manifest and replace the scene path with the UI you want to show.

```lua
return {
  cols = 80, rows = 24, rtp = { vim.fn.getcwd() },
  themes = { { colorscheme = "default" } },
  scenes = { { path = "screenshots/picker.lua" } },
}
```

This produces `picker--default.png`, `.svg`, `.json`, and `index.html`. Chrome or Chromium is required for PNG. When it is unavailable, rerun without `--png` in a fresh directory to provide SVG and HTML.

Adapt the labels to the PR language and use the published image URLs.

```markdown
| Before | After |
| --- | --- |
| ![Picker before](BASE_IMAGE_URL) | ![Picker after](HEAD_IMAGE_URL) |
```
