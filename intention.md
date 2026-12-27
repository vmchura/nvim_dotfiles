# 0 Prerequisites

## Neovim

Neovim 0.12 or newer.
The config relies on built-ins that landed in 0.12: vim.pack, vim.lsp.enable, and the ui2 message UI.

## CLI tools

Tool Why
git vim.pack clones plugins with it
tree-sitter CLI + C compiler nvim-treesitter's main branch builds parsers locally
curl and tar Parser and blink.cmp binary downloads
Node.js + npm Mason installs most language servers through npm
ripgrep and fd Back the text search and the file finder
lazygit and git-delta The git UI and its diff renderer

## Font

A Nerd Font. I use PlemolJP Console NF.
Icons appear in the tabline, statusline, completion menu, and file explorer, so a plain font shows boxes.

## Git

    The config folder is a git repository.
    .gitignore lists nvim-pack-lock.json.

# 1 Foundation

## 1.1 Layout

- ~/.config/nvim: the config root folder
  - init.lua: enables vim.loader for faster startup, then requires these files directly, in order:
    - vmchq.utils, assigned to the global Vmchq
    - vmchq.config.options, .keymaps, .autocmds, .commands, .workarounds
    - vmchq.plugins
  - lua/vmchq/: my config lives here
    - utils/: shared helpers
      - init.lua: returns a table of helper modules, empty for now.
        - Later steps add modules like utils/editor.lua, exposed as editor.
      - config/: plain Neovim settings, one file per name above
      - plugins/
        - init.lua: installs every plugin in one vim.pack.add call, then requires each group file
        - Each plugin group gets its own file next to it (e.g. ui.lua), which configures its plugins with require("<plugin>").setup({ ... }).
        - keymaps.lua: every keymap that uses a plugin, required last so all plugins are set up first. Group files hold no keymaps.
- Lua files are indented with tabs, formatted by stylua with its defaults.

## 1.2 Leader and basics

- Leader and local leader are Space.
- Clipboard is unnamedplus, so yank and paste go through the system clipboard.
- Indent is 2 spaces:
  - tabstop, shiftwidth, and softtabstop are all 2
  - expandtab and smartindent are on
- - counts as part of a word, so foo-bar is one word.
  * Fits CSS classes and kebab-case names.

## 1.3 Look of the buffer

- Hybrid line numbers: number + relativenumber on, so the cursor line shows its real number.
- cursorline on. No wrap, scrolloff 10, sidescrolloff 8.
- signcolumn always on.
  - Text doesn't jump when git or diagnostic marks appear.
- cmdheight 0 and one global statusline (laststatus 3).
  - Maximizes vertical space.
- Rounded borders on every float (winborder).
- Popup menu: at most 10 rows, slightly see-through (pumheight 10, pumblend 10).
- Matching brackets flash briefly (showmatch on, matchtime 2).
- title on, so the terminal tab shows the file name.
- Diagonal ╱ fill in empty diff areas.

## 1.4 Search, files, undo

- ignorecase + smartcase on: case-insensitive until a capital letter is typed.
- path adds **, so :find searches subfolders.
- : completion:
  - wildmode is longest:full,full
  - wildignore skips _/node_modules/_, *.o, *.obj, *.pyc, *.class, *.jar
- swapfile and writebackup off.
- Persistent undo (undofile on) lives in ~/.cache/nvim/undodir.
  - Undo survives closing the file. Swap files only get in the way.
- Snappier timing: updatetime 300, timeoutlen 500, ttimeoutlen 50.
  - Faster CursorHold events. ttimeoutlen 50 (the Neovim default) leaves enough
    time to reassemble split terminal responses (e.g. WSL/Windows Terminal);
    0 can turn their bytes into key presses.

## 1.5 Splits and folds

- New splits open below and to the right.
- Folds come from Treesitter, with foldlevel 99.
  - Everything starts unfolded, and folds can still be closed by syntax.

## 1.6 Messages

Neovim 0.12's experimental ui2 handles messages. It's turned on at the end of config/options.lua.

- Short messages: corner popup up to 30% of the screen tall, gone after 5 seconds.
- Long output (errors, :ls, :verbose, shell commands, progress): a scrollable pager up to half the screen.
- Search count, search pattern, completion, : completion list, and confirm prompts stay in the command line.
- Output of a command I type goes to the command line too, whatever its kind.
  - It expands over the bottom of the screen until the next key.
  - Enter moves it into the pager.

tiny-cmdline.nvim shows the : command line as a floating box, centered left to right, 20% from the top. It's set up in plugins/ui.lua.

- With cmdheight 0, the command line needs somewhere to appear, and near the top is where the eyes already are.

## 1.7 Autocmds

- Yanked text flashes briefly.
- Only the active window shows the cursorline.

## 1.8 Core keymaps

| Keys                                       | Action                                                              | Notes                                                                            |
| ------------------------------------------ | ------------------------------------------------------------------- | -------------------------------------------------------------------------------- |
| x                                          | Cuts into the system clipboard                                      |
| <leader>x, <leader>d, <leader>c, <leader>p | Delete, change, and paste without touching the yank register        | The yanked text stays safe while editing around it.                              |
| dw                                         | Deletes the word backwards without copying                          |
| + / -                                      | Increment and decrement numbers                                     |
| <C-a>                                      | Selects all                                                         |
| te                                         | Opens a new tab                                                     |
| Tab / Shift-Tab                            | Cycle tabs                                                          |
| ss / sv                                    | Split                                                               | Short, home-row window control.                                                  |
| sh sj sk sl                                | Move between windows                                                | Short, home-row window control.                                                  |
| <C-m>                                      | Jumps forward in the jump list                                      | <C-i> is the same key as Tab in the terminal, and Tab is taken by tab switching. |
| <leader>o / <leader>O                      | Open a line below or above without continuing a comment (o<Esc>^Da) |

## 1.9 Close hidden buffers

- <leader>bd closes every hidden buffer, except unsaved ones.

# 2. Look & feel

## 2.1 Colorscheme

- solarized-osaka, vivid style, transparent background.
  - The terminal's blur shows through, and the palette matches the Ghostty theme.

## 2.2 Icons

- mini.icons, also mocking nvim-web-devicons.
  - One icon source for every plugin.

## 2.3 Tabline

A custom tabline in utils/tabline.lua, with no plugin.

- Shown only when there are 2 or more tabs.
- Each tab shows the active window's file name with its icon, padded with 3 spaces, between slanted separators.
  - Both edges slant outward going down, so each tab is a trapezoid, wider at the bottom:

- Colors from the solarized-osaka palette:
  - Active tab: bold base4 text on yellow
  - Inactive tab: base0 on base02
  - The icon takes the tab's text color.
  - The separators take the tab's color on a transparent background, and so does the empty area after the last tab.
- Names longer than 20 characters are cut to 17 plus ….
- Unsaved tabs show [+] before the icon.
- Terminals show [Terminal] and empty buffers [No Name], with no icon.

## 2.4 Statusline

lualine, one global bar, theme auto.

Section | Content
a | Mode
b | Git branch
c | Project root name (only when it differs from cwd), filetype icon, pretty path
x | Macro recording register, diagnostics, git diff counts
y | Progress
z | line:column

- The project root is found by searching upward for .git, lua, package.json, Makefile, Cargo.toml, go.mod, or pyproject.toml.
- Refreshes on cursor move and macro start/stop.
  - The recording indicator replaces the hidden command line.
- The result would look like:

## 2.5 Window labels

- incline.nvim shows a filename tag with an icon in the top-right corner of each window, plus [+] when unsaved.
  - With a single global statusline, each split still needs to say which file it holds.
- The tag hides when the cursor reaches its line.

## 2.6 Snacks

snacks.nvim provides the notifier, indent guides, statuscolumn, and word highlighting.
Later steps turn on more of it, like the picker and the lazygit integration.

- Words: the word under the cursor is highlighted everywhere. ]] / [[ jump between occurrences.
  - It needs a language server, so it works after step 5.1. So skip it for now
- Smooth scroll is off.
  - Scrolling should feel instant.

# 3. Navigating

## 3.1 Picker

The snacks.nvim picker.

| Keys | Action                                                                                                                                     | Notes |
| ---- | ------------------------------------------------------------------------------------------------------------------------------------------ | ----- |
| ;D   | Finds files, including hidden ones Dotfiles like .github/ and .env.example are part of real projects.                                      |       |
| ;d   | Finds files, excluding hidden ones, do not consier gitignore files, but Dotfiles like .github/ and .env.example are part of real projects. |       |
| ;f   | Live-greps, including hidden files                                                                                                         |       |
| ;;   | Reopens the last picker                                                                                                                    |       |
| \\   | Lists open buffers Jumps to a window that already shows the buffer.                                                                        |       |
| ;e   | Lists diagnostics                                                                                                                          |       |
| ;n   | Shows notification history                                                                                                                 |       |
| ;h   | Lists git hunks                                                                                                                            |       |

## 3.2 File explorer

oil.nvim replaces netrw and shows hidden files.

- The directory is a buffer, so renaming, moving, and deleting files is plain text editing followed by :w.
- Columns: icon, permissions, size, modified time.
- Renaming a file asks the LSP to update imports and saves those edits automatically.
- In the tabline (2.3), an oil tab shows its directory (~/foo) with no icon.
  - Paths longer than 20 characters are cut from the left to … plus the last 17.

Keys | Action | Notes
sf | Opens oil as a centered float with a live preview | At most 200 columns wide, with rounded corners.

- | Goes to the parent directory
  q | Closes oil

# 4. Syntax

## 4.1 Treesitter

nvim-treesitter, main branch.

- Ensures 34 parsers:
  - bash, cmake, css, diff, fish, gitignore, html, http, java, javascript, jsdoc, json, lua, luadoc, luap, markdown, markdown_inline, php, printf, python, query, regex, rust, scss, sql, toml, tsx, typescript, vim, vimdoc, xml, yaml, scala, R
- A FileType autocmd starts highlighting and Treesitter indent whenever a parser exists.
- :TSUpdate runs on the PackChanged event.
  - Parsers stay in sync with the plugin version.

## 4.2 Small highlights

- todo-comments.nvim highlights TODO, FIXME, and the like, with its defaults except:
  - keywords are highlighted in comments and in Markdown text (not only comments);
  - the trailing colon is optional (a keyword at the end of a line still needs it).
- nvim-highlight-colors paints hex, rgb, hsl, ANSI, and CSS variable colors as backgrounds. Tailwind is off.
  - Neovim's LSP document colors are turned off, so colors aren't painted twice.
- NOTE, CAUTION and ERROR are keywords too, with the schema's colors: NOTE blue (info), CAUTION yellow (warning), ERROR red (error).

# 5. Code smarts

## 5.1 Language servers

Mason + mason-tool-installer install on start (`run_on_start = true`), and never auto-update (`auto_update = false`):

- Mason tools: lua-language-server, css-lsp, basedpyright, ruff, sqls.
- Formatters: ruff, prettier, prettierd, stylua, shfmt.
- Outside Mason:
  - rust-analyzer: `rustup component add rust-analyzer` (Arch, both local and WSL).
  - metals: `cs install metals` (coursier + JDK 21, already installed).
  - R: lives in the `rstudio` Docker container (rocker/verse). The image installs the `languageserver` package, and the LSP runs through a docker wrapper, like the old R.nvim scripts.
    - The container must be running, only projects under the shared workspace are covered, and host/container paths must line up (the image's `HOST_WORKSPACE` symlink).

nvim-lspconfig supplies defaults.

- Servers are turned on with `vim.lsp.enable`: lua_ls, cssls, basedpyright, ruff, sqls, r_language_server, rust_analyzer, metals.
- Python: basedpyright for type checking, ruff for lint, imports, and formatting.
- Every server that supports `workspace.fileOperations` gets file-rename support: the client advertises `didRename` / `willRename`, so metals, rust-analyzer, and basedpyright update imports on rename; oil applies the edits.
- `sqls` reads a `config.yml` with one connection per database: MariaDB uses the `mysql` driver, PostgreSQL uses `postgresql`; schema-aware completion only when a connection is configured.
  - Each project is rooted at its own `config.yml`.
- Prerequisites this step relies on: docker (rstudio container running), rustup, coursier + JDK, Go, Node/npm.

## 5.2 Diagnostics look

- Underlined, not updated while typing, sorted by severity.
- Inline text: ● message, with the source only when there are several.
- Gutter icons come from the shared icon set.

For example, typing val x: Int = 'a' in a scala file:

- The error is underlined, with ● Type 'Char' is not assignable… inline and an icon in the gutter.
- The line also has a "never read" hint, but the gutter shows the error icon, since they are sorted by severity.
- metals flags the unused x too, so each message shows its source.

## 5.3 Per-server settings

Per-server settings live in after/lsp/<name>.lua.
Neovim 0.12 merges these automatically, so there's no setup boilerplate.

- lua_ls: knows the Neovim runtime, shows param-type hints, silences a few noisy checks.
- cssls: ignores empty rules.
- others: to be decided

## 5.4 Completion

blink.cmp, version ^1, enter preset: Enter accepts.

- Every language server from 5.1 also gets blink.cmp's completion capabilities.
- R, Rmd and qmd: R.nvim's pipe helper temporarily replaces and then deletes
  `<CR>`/`<C-j>`, which would remove blink.cmp's mappings and make Enter
  insert a newline. The config restores those mappings, so Enter still
  accepts the first completion (backport of R-nvim/R.nvim#623).
- Auto-brackets after functions. Docs pop up after 200 ms.
- Menu items are colorized by Treesitter, with kind icons from the shared icon set.
- Ghost text is on.
- In the command line, the menu opens by itself for : commands only, with nothing preselected.

## 5.5 Pairs

mini.pairs with defaults, in insert and command mode.

## 5.6 Formatting

conform.nvim formats on save with a 1000 ms timeout, falling back to the LSP. `<leader>l` also formats the buffer (or the selection) on demand.

| Filetypes                                        | Formatter                                  |
| ------------------------------------------------ | ------------------------------------------ |
| json, css, scss, less, html, markdown, mdx, yaml | prettierd, then prettier (first available) |
| lua                                              | stylua                                     |
| sh                                               | shfmt                                      |
| fish                                             | fish_indent                                |
| python                                           | ruff_organize_imports, then ruff_format    |
| rust                                             | rustfmt                                    |
| scala                                            | scalafmt                                   |
| sql                                              | sqlfluff                                   |
| xml                                              | xmlformatter                               |
| tex                                              | latexindent                                |
| r                                                | air, then styler                           |
| quarto, rmd                                      | styler                                     |

- sql: sqlfluff defaults to the `postgres` dialect; a MariaDB project sets `dialect = mariadb` (or `mysql`) in its `.sqlfluff`. Exit codes 0 and 1 are accepted because sqlfluff exits 1 when some violations are unfixable (it still prints the fixed SQL); conform then applies the fixes that were possible.
- r: air runs on the host; styler runs inside the rstudio container through scripts/r-docker/bin/R, because conform's builtin styler expects a host R. .Rmd/.qmd use styler because air cannot format their R chunks.
- python: ruff_organize_imports runs first (ruff check --fix --select=I001), then ruff_format. It sorts imports on save and <leader>l, using the ruff already installed by Mason and the project's own ruff config (pyproject.toml/ruff.toml); no project dependency or extra command is needed.
- Mason also installs air and sqlfluff. scalafmt, xmlformat and latexindent come from the system (see README).
- :ToggleFormatter turns format-on-save off or back on for the current buffer, with a notification.
  - The command lives in config/commands.lua.

## 5.7 LSP keymaps

| Keys                | Action                                    | Notes                                    |
| ------------------- | ----------------------------------------- | ---------------------------------------- |
| gd                  | Goes to the definition                    | Through the picker, like gD, gy, and gr. |
| gD                  | Goes to the declaration                   |                                          |
| gy                  | Goes to the type definition               |                                          |
| gr                  | Lists references                          |                                          |
| ;c                  | Lists incoming calls                      |                                          |
| K                   | Shows hover docs                          |                                          |
| gK / <C-k> (insert) | Show signature help                       |                                          |
| <C-j>               | Jumps to the next diagnostic with a float |                                          |
| <leader>ca          | Shows code actions                        |
| <leader>cr          | Renames the symbol                        |
| <leader>cR          | Renames the file with import updates      |
| <leader>l           | Formats now                               |
| <leader>cl          | Shows LSP info                            |

## 5.8 Multicursor

Use https://github.com/jake-stewart/multicursor.nvim
Setup with defaults (branch 1.0), with this configuration:

- Add or skip a cursor on the line above/below: up/down, leader+up/down (normal and visual).
- Add or skip a cursor on the next/previous match of the word or selection: leader n/s/N/S.
- Ctrl+left click adds or removes a cursor, Ctrl+left drag adds them, Ctrl+left release finishes.
- Ctrl+q enables or disables cursors.
- While there are multiple cursors:
  - left/right selects the previous/next cursor as the main one.
  - leader x deletes the main cursor.
  - Esc enables cursors, or clears them when they are already enabled.
- Appearance: MultiCursorCursor is reverse; MultiCursorVisual links Visual, MultiCursorSign links SignColumn, MultiCursorMatchPreview links Search, and the disabled variants mirror them.

# 6. Git

## 6.1 Diff overlay

mini.diff from my fork (craftzdog/mini.diff, branch feat/grouping).

The fork groups changes into whole hunks, the way git diff shows them.

| Keys       | Action              |
| ---------- | ------------------- |
| <leader>gd | Toggles the overlay |
| ]] / [[    | Jump between hunks  |

## 6.4 Lazygit

,gg opens lazygit in a float through snacks.nvim, with the theme synced and the active border in the WarningMsg color.

Pressing e on a file closes lazygit and opens the file in the window it was launched from, through $NVIM and nvim --server --remote.

- ,gg remembers the current window.
- q quits lazygit, focuses that window with --remote-send, then opens the file, so the cursor ends up in the file.
- Not a new tab and not a nested Neovim. Outside Neovim, it just runs nvim <file>.
- The edit command is written in fish syntax.

Lazygit's own config lives in ~/.config/lazygit/config.yml, outside the Neovim config. snacks.nvim loads it together with the synced theme. It holds:

- Diffs render with delta --dark --paging=never --syntax-theme="Solarized (dark)".
- Mouse events are off and auto-fetch is off.

# 8 SQL (MariaDB and Postgresql), Python and R live execution

## 8.1 SQL (MariaDB and PostgreSQL)

To be defined later.

## 8.2 Python (uv)

iron.nvim sends code from `.py` files to a persistent Python REPL. Cells are
`# %%` comments.

Setup uses iron.nvim's defaults, overriding only the Python REPL definition:

- The REPL opens in a 40-row split at the bottom (iron's default).
- Scope is iron's default `path_based`: one REPL per project directory, shared
  by every `.py` buffer.
- The REPL is started with the simplest uv command: `uv run python`.
  - It runs in Neovim's cwd, so open Neovim (or `:cd`) at the project root;
    uv then uses the project virtualenv and syncs it on start.
  - `PYTHON_BASIC_REPL=1` is set, needed for bracketed paste on Python 3.13+.
  - Sending uses iron's `bracketed_paste_python` format.
  - `block_dividers = { "# %%", "#%%" }`.
- No extra keymaps beyond the ones below; iron's commands (`:IronRepl`,
  `:IronRestart`, `:IronHide`, `:IronFocus`, `:IronSend`) stay available.

The REPL is not tied to a buffer: switching or closing `.py` buffers keeps it
(and its variables) alive. It ends only with `:IronRestart`, killing the REPL,
or quitting Neovim.

Normal mode only:

| Keys             | Action                                                                                                                                                                                                     |
| ---------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| <leader>i        | Inserts a `# %%` divider on a new line below the cursor; the cursor stays on its line. Does nothing if the next line already starts with `# %%` (or `#%%`). Only in Python and R buffers.                  |
| <leader><CR><CR> | Sends the whole `# %%` block under the cursor to the REPL; the cursor does not move and the REPL starts if needed. Both Enters must be pressed within `timeoutlen` (500 ms). Only in Python and R buffers. |
| <M-j> / <M-k>    | Moves to the start of the next / previous `# %%` chunk; does nothing at the first/last chunk. Only in Python and R buffers.                                                                                |

## 8.3 R

R.nvim runs R inside the `rstudio` container through `scripts/r-docker/bin/R`
(and `Rscript`). The host `r-workspace` is mounted at the same absolute path in
the container, so paths in buffers and in R are identical.

Setup uses R.nvim's defaults, overriding:

- `R_app`/`R_cmd` = `scripts/r-docker/bin/R`, `R_args = { "--quiet", "--no-save" }`.
- `tmpdir` = `<workspace>/.rnvim/tmp`, `compldir` = `<workspace>/.rnvim`; the
  workspace is `$RNVIM_WORKSPACE` or `~/019.RStudioDocker/r-workspace`.
- `pipe_version = "magrittr"`.
- `quarto_preview_args = ", browse = FALSE, port = 4200, host = '0.0.0.0'"`.
- The R console opens in R.nvim's default bottom split; one console per Neovim
  session, started with `<Space>rf` (see below).
- nvimcom is built and installed inside the container on the first R start
  (`<Space>rf`), into
  `<workspace>/.R/library` (shared with the host, so it survives container
  rebuilds).
- Plots are shown inside Neovim, one image per tab. `scripts/r-docker/rplot_helpers.R`
  is copied to `.rnvim/tmp` and sourced after R starts; it replaces R's default
  graphics device with a private `pdf(NULL)` and, whenever the current plot
  changes after a top-level expression, renders it with `ragg` to a PNG in
  `.rnvim/tmp` and sends the path plus a new-page flag to `vmchq.rplot` over
  nvimcom. Neovim displays the PNG with `vim.ui.img` (Neovim 0.13, Kitty
  graphics protocol, e.g. WezTerm) in a dedicated tab named `R plot N`, sized
  to the tab and centered. A new plot page opens and focuses a new tab; updates
  to the current plot replace its image. Only the current tab's image is
  drawn, so images stay out of each other's way; the tabline/`gt` navigate
  between them. `q`/`<Esc>` in the plot buffer closes that tab. The R console
  stays in its bottom split; no external terminal or `terminalgraphics` package
  is used. The repo's WezTerm config enables `enable_kitty_graphics`. The image
  is hidden while a visible float overlaps it. `ragg` is in rocker/verse. Only
  the last plot of a sourced multi-plot chunk is shown (R.nvim sources chunks
  of `max_paste_lines` or more).

Normal mode only:

| Keys              | Action                                                                                                                                                                                           |
| ----------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| <leader>i         | `r`: inserts a `# %%` divider below the cursor (same as Python). `quarto`/`rmd`: inserts an R chunk (` ```{r} `, a blank line, ` ``` `) below the cursor and moves the cursor to the blank line. |
| <leader><CR><CR>  | `r`: sends the `# %%` block under the cursor. `quarto`/`rmd`: sends the current R chunk. Both Enters must be pressed within `timeoutlen` (500 ms).                                               |
| <M-Down> / <M-Up> | Moves to the start of the next / previous chunk. `r`: `# %%` chunk. `quarto`/`rmd`: code chunk (its fence line). Does nothing at the first/last chunk.                                           |

### Starting, restarting and stopping

R.nvim's defaults are kept (the localleader is Space):

- Start: `<Space>rf` (RStart). If R is already running it reopens the console
  window instead of starting another one.
- Restart: R.nvim has no dedicated restart command; `<Space>rq` then
  `<Space>rf`.
- Quit: `<Space>rq` quits R without saving the workspace; `<Space>rw` saves the
  workspace and quits. Quitting Neovim also quits R (R.nvim's `auto_quit`
  default in the built-in terminal).
- Interrupt: `:RStop` sends SIGINT (same as Ctrl-C in the console); if R is
  stuck, `:RKill`.
- Clear the console: `<Space>rr`.

Quarto preview/render/stop keep R.nvim's defaults: `<Space>qp`, `<Space>qr`,
`<Space>qs` (the localleader is Space).

# 9. Agentic coding

## 9.1 Copy paths for agents

| Keys       | Action                                                       | Notes                                     |
| ---------- | ------------------------------------------------------------ | ----------------------------------------- |
| <leader>yf | Copies the current file's path relative to cwd with #L<line> | e.g. lua/craftzdog/config/options.lua#L12 |
| <leader>yp | Copies the absolute path the same way                        |

- Both show the copied text in a notification.
  - Pasting the path into an agent's prompt points it at the exact line.

## 9.2 Helper keymaps

| Keys                | Action                                                                                | Notes                                                                                                                 |
| ------------------- | ------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------- |
| <leader>cc (visual) | Copies the selection as a Markdown code block with filename="…" and line=… attributes | The same format Inkdrop uses for code-block attributes. Short language names (tsx, jsx, ts, js, rust, scala, python). |
