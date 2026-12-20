# utsushi.nvim

Turn your Neovim colorscheme into screenshots for your README. Utsushi renders the same code in every variant and gives you a 2× PNG for each one, plus the markup to display them on GitHub.

Colorscheme from <a href="https://github.com/rebelot/kanagawa.nvim">rebelot/kanagawa.nvim</a>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="./assets/kanagawa/kanagawa-wave.png">
  <source media="(prefers-color-scheme: light)" srcset="./assets/kanagawa/kanagawa-lotus.png">
  <img src="./assets/kanagawa/kanagawa-wave.png" alt="Kanagawa colorscheme in Neovim" width="100%">
</picture>

<details>
<summary>Wave</summary>

<img src="./assets/kanagawa/kanagawa-wave.png" alt="Kanagawa colorscheme in Neovim · Wave" width="100%">

</details>

<details>
<summary>Dragon</summary>

<img src="./assets/kanagawa/kanagawa-dragon.png" alt="Kanagawa colorscheme in Neovim · Dragon" width="100%">

</details>

<details>
<summary>Lotus</summary>

<img src="./assets/kanagawa/kanagawa-lotus.png" alt="Kanagawa colorscheme in Neovim · Lotus" width="100%">

</details>

## Ask your agent

Give your agent access to this checkout and your colorscheme project. Ask it to use the [utsushi-preview skill](skills/utsushi-preview/SKILL.md).

> Generate README screenshots for every variant of my colorscheme and give me the Markdown.

> Show me an interactive preview so I can switch between variants.

In Claude Code, use `/utsushi-preview`. In Codex, use `$utsushi-preview`. Both work from this checkout. If your colorscheme project is in a sibling directory, you can start Claude Code there with [`claude --add-dir ../utsushi.nvim`](https://code.claude.com/docs/en/skills#skills-from-additional-directories).

The agent finds the themes, uses a project manifest or creates a temporary one, and runs Utsushi directly. No shell setup or changes to your Neovim configuration are needed. Previews require Neovim 0.12 or later. PNG export also needs Chrome or Chromium.

## README screenshots

The agent saves one PNG per variant in `assets/utsushi/` and returns a snippet for your root README. You can also ask the agent to insert the snippet. Utsushi itself leaves the README untouched.

- The first dark and light variants become the [responsive cover image](https://docs.github.com/en/get-started/writing-on-github/getting-started-with-writing-and-formatting-on-github/quickstart-for-writing-on-github#adding-an-image-to-suit-your-visitors). Readers can expand individual variants to compare them. Set `background = "light"` explicitly for light themes.
- By default, each PNG shows just the editor, exactly as it appears in the gallery. Set `framed = true` to add a title, palette, and frame. Use `--out assets/colors` to choose another directory.
- To credit a theme, add `source = { name = "owner/repo", url = "https://github.com/owner/repo" }` to the manifest. The link appears in the generated markup and gallery. It is optional.

## Compare variants in chat or a browser

Open the generated `index.html` directly or view it in chat if your client supports interactive HTML. The file contains every screen and needs no server or external assets. Click a character to inspect its highlight groups and colors. Switch themes to compare the same cell. Arrow keys move the selection and Esc returns to the cursor.

To share an interactive demo, publish the HTML on [GitHub Pages](https://docs.github.com/en/pages/getting-started-with-github-pages/what-is-github-pages) and link to it from your README. [GitHub Flavored Markdown](https://github.github.com/gfm/#disallowed-raw-html-extension-) filters out scripts and iframes.

For a custom layout, copy the [HTML template](lua/utsushi/gallery.html) into your project and set `template = "docs/gallery.html"`. Keep `{{figures}}` for the screenshots, `{{data}}` for the controls, `{{title}}` for the page title, and `{{credit}}` for the optional source link.

## Reproduce the Kanagawa example

> Use the Kanagawa example to rebuild the README screenshots and gallery.

The [editor scene](examples/scenes/utsushi.lua) opens Utsushi’s own [lua/utsushi/init.lua](lua/utsushi/init.lua) for all three README screenshots. The [Kanagawa gallery](examples/kanagawa.lua) also includes [diagnostics](examples/scenes/diagnostics.lua) and a [file picker](examples/scenes/picker.lua) with fixed sample data. To try the gallery with built-in colorschemes, run `./bin/utsushi build examples/builtin.lua --out out/builtin`.

## Capture your own scene

For repeatable captures, ask the agent to save a `screenshots.lua` manifest in your project. With no `scenes` entry, Utsushi uses the bundled Lua example at 68 columns by 17 rows. It uses Neovim's Lua Tree-sitter parser. To display your own code or plugin UI, add these fields to the manifest.

```lua
cols = 80,
rows = 24,
scenes = {
  { name = "Editor", path = "screenshots/editor.lua" },
  { name = "Picker", path = "screenshots/picker.lua" },
},
```

Each scene is a Lua script that runs after the colorscheme loads. `readme` captures the first scene for each variant. `build` produces a gallery, an SVG and a JSON frame for every combination, and optional PNGs with `--png`. The file list is in `artifacts.json`.

Here is how the [README scene](examples/scenes/utsushi.lua) opens Utsushi's source and places the cursor on the call to `M.svg`. In your own scene, choose a file and a search string from your project.

```lua
vim.cmd.edit("lua/utsushi/init.lua")
vim.wo.number = true
vim.wo.cursorline = true
vim.treesitter.start(0, "lua")
vim.fn.search([[\VM.svg(frame)]], "W")
```

Paths are relative to the working directory. Each capture starts a fresh Neovim process without your user configuration. List any dependencies in `rtp` and initialize plugins in the scene. Adding a directory to `rtp` does not source its `plugin/` files. For asynchronous UI, use `vim.wait` in the scene to let the UI finish loading. The default capture timeout is 5,000 ms.

Only run trusted manifests, scenes, and plugins. They execute Lua with access to your files and network.

## PR screenshots

Ask your agent to use the [PR screenshot skill](skills/neovim-pr-screenshots/SKILL.md) to prepare before and after images for a pull request. In Claude Code, run `/neovim-pr-screenshots`. Utsushi saves the images locally.

## Lua API

When Utsushi is loaded as a Neovim plugin, you can also call its synchronous Lua API.

```lua
local u = require("utsushi")
local spec = dofile("screenshots.lua")
local markdown = u.readme(spec, { out = "assets/utsushi" })
local count, artifacts = u.build(spec, { out = "out/preview" })
```

Use `u.capture` to get a frame, then `u.text`, `u.svg`, or `u.png` to render it. Any checks on the captured content belong in your project.

## Rendering notes

Utsushi uses Neovim's [UI protocol](https://neovim.io/doc/user/api-ui-events/) to capture the composed grid, including floating windows, virtual text, and the status line. It uses the experimental `nvim__redraw` API to flush cursor updates.

The renderer draws a block cursor. Glyphs depend on installed fonts. Terminal transparency, window decorations, and custom GUI widgets are outside the captured grid.

## Development

The test suite has been run on macOS with Neovim 0.12.2, 0.12.7, and 0.13.0.

```sh
nvim --clean -l tests/capture.lua
nvim --clean -l tests/build.lua
./tests/cli.sh
```

## License

[MIT](LICENSE) © 2026 ttak0422
