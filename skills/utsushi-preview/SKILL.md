---
name: utsushi-preview
description: Show Neovim colorschemes and plugin screens in an interactive chat preview, compare variants, or generate README screenshots and matching Markdown. For attaching images to a PR, use the PR screenshot workflow.
---

# Utsushi preview

Resolve this skill's directory through any symlink. The Utsushi checkout is two levels above it. Use its executable directly. Set `skill_dir` to the directory containing this file.

```sh
root=$(cd -P "$skill_dir" && cd -P ../.. && pwd -P)
cli="$root/bin/utsushi"
```

Run from the target project's root. Keep shell and editor settings untouched. Use an existing Neovim 0.12+ installation. For PNG export, find Chrome or Chromium locally and set `UTSUSHI_CHROME` for that command only if automatic detection fails.

## Choose the scene

Review unfamiliar manifests, plugins, and scenes before executing their Lua. Prefer a trusted project manifest such as `screenshots.lua`. Otherwise inspect `colors/` and the project's docs, then write a temporary Lua manifest with the real names and backgrounds. Use the requested order. Keep local dependencies in the capture process through `rtp`. If no scene is specified, the bundled editor sample is sufficient.

```lua
return {
  title = "My Theme",
  rtp = { vim.fn.getcwd() },
  themes = {
    { name = "Night", colorscheme = "mytheme-night", background = "dark" },
    { name = "Dawn", colorscheme = "mytheme-dawn", background = "light" },
  },
}
```

For Utsushi's own Kanagawa example, work from the Utsushi checkout. Locate a local Kanagawa installation containing `colors/kanagawa-wave.vim` and `lua/kanagawa/`. Supply its root as `KANAGAWA_RTP` only for the commands using `examples/kanagawa.lua`. Use `assets/kanagawa` for README images and `out/kanagawa` for a requested gallery rebuild. If the plugin is missing, report that dependency. Never substitute a different theme under the same name.

## Produce only the requested outputs

- **Chat preview** — Run `"$cli" build "$manifest" --out "$output"` with a fresh temporary directory. Check the exit status. In T3 Code pass the absolute path to `index.html` to `html_preview`, check the controls and console, then pass the same path and measured `contentHeight` to `html_render`. In clients without inline HTML, link the file. No web server or PNG export is needed.
- **README** — Run `"$cli" readme "$manifest" --out assets/utsushi` from the project root, using the project's existing asset directory when applicable. On success, return the generated paths and the exact Markdown from stdout. Only edit the README when asked, preserving unrelated content. Avoid committing temporary configuration or generated previews.
- **Customization** — Keep the default preview unbranded. For a requested custom design, copy `lua/utsushi/gallery.html` into the project, preserve `{{title}}`, `{{figures}}`, `{{data}}`, and `{{credit}}`, and set `template` in the project manifest.
