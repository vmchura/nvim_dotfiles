# Neovim config — manual setup (Arch Linux, local and WSL)

Requires **Neovim 0.12+** (the config uses `vim.pack`, `vim.lsp.enable`, and the
ui2 message UI) and a **Nerd Font** in the terminal for the icons. Plugins are
installed by `vim.pack` on the first start. Most language servers and formatters
are installed by **Mason** automatically on the first Neovim start (and never
auto-update); treesitter parsers are installed by **nvim-treesitter** (step 9).
This file covers the parts Mason cannot manage, plus one-time Arch
prerequisites. Do the same steps inside WSL.

---

## 1. Base packages (Arch)

```sh
sudo pacman -S --needed git curl tar unzip \
    go nodejs npm python-pip uv \
    rustup docker docker-compose jdk-openjdk \
    base-devel tree-sitter-cli ripgrep fd fish
```

| Package | Needed for |
| --- | --- |
| `go` | Mason builds `sqls` from source |
| `nodejs` + `npm` | `css-lsp`, `prettier`, `prettierd` (Mason, via npm) |
| `python-pip` | Mason installs `basedpyright` from PyPI |
| `rustup` | `rust-analyzer` |
| `docker` + `docker-compose` | R language server / later R execution |
| `jdk-openjdk` | Metals |
| `uv` | Python REPL (iron.nvim runs `uv run python`) |
| `base-devel` | compiler needed by nvim-treesitter to build parsers |
| `tree-sitter-cli` | nvim-treesitter build tool (>= 0.26.1) |
| `ripgrep` + `fd` | Snacks grep and file finder |
| `fish` | `fish_indent` formatter |

If pacman reports a package as not found, or a download returns 404, the sync
database is stale: run `sudo pacman -Syu` before installing.

**Coursier** is not in the official repos. Install it once from
<https://get-coursier.io/docs/cli-installation> and make sure
`~/.local/share/coursier/bin` is on `PATH`:

```sh
export PATH="$HOME/.local/share/coursier/bin:$PATH"   # add to ~/.zshrc / ~/.bashrc
```

Docker needs to work without sudo (log out/in afterwards):

```sh
sudo systemctl enable --now docker
sudo usermod -aG docker "$USER"
```

---

## 2. rust-analyzer (rustup)

```sh
rustup default stable
rustup component add rust-analyzer
rust-analyzer --version
```

---

## 3. Metals (Scala)

```sh
cs install metals
metals --version
```

Metals needs a JDK; `jdk-openjdk` (21+) from step 1 is enough.

---

## 4. R (inside the RStudio container)

R, its language server and R.nvim's console all run **inside the `rstudio`
container**. Neovim calls `scripts/r-docker/bin/R` (and `Rscript` for
background jobs), which wrap `docker exec` and keep the host and container
paths identical.

**a. The image must contain the `languageserver` and `styler` R packages.**
Add both to the `install2.r` list in the RStudio `Dockerfile`, then rebuild:

```sh
docker compose build
docker compose up -d
```

One-off alternative (lost when the image is rebuilt):

```sh
docker exec -it rstudio R -e 'install.packages(c("languageserver", "styler"), repos="https://cloud.r-project.org")'
```

`nvimcom` (needed by the R console) is built and installed by R.nvim on the
first R start (`<Space>rf`); the image needs `gcc`, `make` and `tar` for that
(rocker/verse has them). It goes into the shared library below, not into the
image.

**b. The container must be named `rstudio`** (`container_name: rstudio` in
`docker-compose.yml`). If you renamed it, start Neovim with
`R_DOCKER_CONTAINER=<name>` (see `scripts/r-docker/README.md` for the other
overrides).

**c. Paths must line up.** Compose passes `HOST_WORKSPACE: ${PWD}/r-workspace`
and the Dockerfile creates that host path as a symlink to
`/home/rstudio/workspace`. So the container sees the same absolute paths as the
host. Keep R projects under the shared workspace; files outside it still open,
but R paths (chunks, temp files, `setwd()`) will not resolve inside the
container.

**d. Create the shared directories once** (they persist on the host bind
mount):

```sh
mkdir -p ~/019.RStudioDocker/r-workspace/.R/library
mkdir -p ~/019.RStudioDocker/r-workspace/.rnvim/tmp
```

`tmpdir`/`compldir` are configured under `.rnvim`; `nvimcom` goes into
`.R/library`.

**e. Test the wrapper:**

```sh
docker compose up -d
./scripts/r-docker/bin/R --no-echo -e 'cat("R ok\n")'
```

If the container is down the wrapper prints a clear message and exits 125.

**f. The R console** is started in a bottom split with `<Space>rf` (R.nvim's
default; it reopens the window if R is already running). `<leader>i` creates a
cell/chunk and `<leader><CR><CR>` sends it: `# %%` blocks in `.R` files, R chunks
in `.qmd`/`.Rmd`. Quit R with `<Space>rq` (no save) or `<Space>rw` (save the
workspace); restart is `<Space>rq` then `<Space>rf`. `:RStop` interrupts a
running command and `:RKill` force-kills R. Quarto preview and render stay on
R.nvim's defaults (`<Space>qp`, `<Space>qr`). See `intention.md` (8.3) and
`scripts/r-docker/README.md` for the wrapper internals.

**g. Plots** are shown inside Neovim, each in its own tab. On R start
`after_R_start` copies `scripts/r-docker/rplot_helpers.R` into `.rnvim/tmp`.
That helper replaces R's default graphics device with a private `pdf(NULL)`,
and after every top-level expression that changed the current plot it renders
the plot to a PNG in `.rnvim/tmp` with `ragg` and sends the path and whether a
new plot page started to `require("vmchq.rplot")` over nvimcom. Neovim draws
the PNG with the 0.13 `vim.ui.img` API (Kitty graphics protocol): no external
terminal pane and no `terminalgraphics` package are needed, and the R console
stays in its bottom split. A new plot opens and focuses a new tab named
`R plot N`; updates to the same plot replace its image. The image is sized to
the tab (centered when the aspect ratio leaves room), and only the image of
the current tab is drawn. Keep as many plot tabs as you like; use the
tabline/`gt` to move between them. With the plot tab focused, `q` or `<Esc>`
closes that tab and returns to the previous one. The image is hidden while a
visible floating window (picker, hover, notification) overlaps it.
`<Space>rg` and plain `plot()` both go through the helper. This works with the
same config on native Arch and in WSL: the PNG lives in the shared workspace,
and the host Neovim reads it. Base and ggplot2 plots are supported.
`wezterm/wezterm.lua` sets `enable_kitty_graphics = true` for WezTerm builds
that still need it.
`ragg` is already present in rocker/verse. Rendering happens after each
top-level expression, so sourcing a file with several plots displays the last
one. If the image is not rocker/verse, install `ragg` in the container
(`install.packages("ragg")`).

---

## 5. SQL (sqls)

`sqls` attaches only to projects that have a `config.yml` at the root (that file
is the LSP root marker). Neovim starts it as `sqls -config config.yml`, with the
process cwd set to the project root.

Example `config.yml` — MariaDB and PostgreSQL connections side by side:

```yaml
lowercaseKeywords: false
connections:
  - alias: mariadb
    driver: mysql
    dataSourceName: user:password@tcp(127.0.0.1:3306)/mydb?parseTime=true

  - alias: postgres
    driver: postgresql
    dataSourceName: postgres://user:password@localhost:5432/mydb?sslmode=disable
```

`schema-aware` completion needs one of those connections to be reachable.
The `mysql` driver covers MariaDB, `postgresql` covers PostgreSQL.

This config always starts `sqls` with `-config config.yml`, so the file has to
live at the project root. (`~/.config/sqls/config.yml` is sqls' built-in
fallback, but it is bypassed by that flag; change the `sqls` command in
`lua/vmchq/plugins/lsp.lua` if you prefer the global file.)

### SQL formatting dialect (conform + sqlfluff)

`.sql` files are formatted by sqlfluff, and the dialect is automatic in most
cases:

1. **Project config exists** — conform looks upward from the file for
   `setup.cfg`, `tox.ini`, `pep8.ini`, `.sqlfluff` or `pyproject.toml`. If one
   is found, sqlfluff runs from that directory and reads the dialect from it.
2. **No project config** — conform passes `--dialect postgres`, so a plain
   PostgreSQL project needs no setup at all.

For MariaDB, add a `.sqlfluff` at the project root:

```ini
[sqlfluff]
dialect = mariadb   # use "mysql" when you target MySQL compatibility
```

If the project uses `pyproject.toml`, put it there instead:

```toml
[tool.sqlfluff.core]
dialect = "postgres"   # or "mariadb" / "mysql"
```

Careful: any of those config files is detected even when it has no sqlfluff
section (a Python `pyproject.toml`, for example). In that case sqlfluff
complains that no dialect is set, so add the `[tool.sqlfluff.core]` block shown
above.

Mixed flavours in one repository: give each directory its own `.sqlfluff` and
conform picks the nearest one above the formatted file:

```
sql/mariadb/.sqlfluff    ->  dialect = mariadb
sql/postgres/.sqlfluff   ->  dialect = postgres
```

A per-file comment such as `-- sqlfluff:dialect:mysql` is not reliable for the
dialect ([sqlfluff#6657](https://github.com/sqlfluff/sqlfluff/issues/6657)); keep
the dialect in config files.

This dialect only affects formatting. The sqls `config.yml` above is about LSP
connections and is independent of it.

---

## 6. Formatting tools installed manually

| Tool | Install |
| --- | --- |
| `scalafmt` (Scala) | `cs install scalafmt` (coursier), or the AUR package |
| `xmlformat` (XML) | `sudo pacman -S --needed python-xmlformatter` |
| `latexindent` (TeX) | `sudo pacman -S --needed texlive-binextra` |
| `fish_indent` (Fish) | ships with `fish` |
| `rustfmt` (Rust) | ships with `rustup` |
| `styler` (R chunks in .Rmd/.qmd) | R package inside the `rstudio` container (step 4a) |

`air` (R), `sqlfluff` (SQL), `prettierd`, `stylua`, `shfmt` and `ruff` are
installed by Mason automatically.

Python formatting runs `ruff_organize_imports` (fixes unsorted imports, rule
I001) before `ruff_format`, using the Mason `ruff` and the project's own ruff
config (`pyproject.toml` / `ruff.toml`). No `uv` dependency or manual
`ruff check --fix` is needed.

SQL formatting with sqlfluff accepts exit codes 0 and 1: sqlfluff exits 1 when
some violations are unfixable, but still prints the fixed SQL, so conform
applies the fixes that were possible.

---

## 7. Lazygit

```sh
sudo pacman -S --needed lazygit git-delta
mkdir -p ~/.config/lazygit
cp lazygit/config.yml ~/.config/lazygit/config.yml
```

`lazygit/config.yml` in this repository is the canonical copy; keep
`~/.config/lazygit/config.yml` identical to it. It makes lazygit render diffs
through `delta --dark --paging=never --syntax-theme="Solarized (dark)"` and
disables mouse events and auto-fetch.

snacks.nvim reads that file together with a generated theme file (WarningMsg
active border, synced colors), so do not put `gui.theme` in it yourself.
`lazygit` and `delta` are the only tools here that Mason does not manage.

---

## 8. Python live execution (uv)

`uv` (step 1) is all that is needed. Start Neovim from the project root so
`uv run python` finds the project's virtualenv; iron.nvim keeps one Python REPL
per project directory.

* `<leader>i` inserts a `# %%` cell divider below the cursor.
* `<leader><CR><CR>` sends the `# %%` block under the cursor to the REPL (press
  both Enters within 500 ms).
* `:IronRestart`, `:IronHide`, `:IronFocus`, `:IronSend` are also available.

---

## 9. Treesitter parsers

Parsers and their queries are installed by **nvim-treesitter**, not Mason, on
the first Neovim start. The installation needs `tree-sitter-cli` (>= 0.26.1),
a C compiler and `curl`/`tar` on `PATH`; step 1 installs the Arch packages. The
config loads the treesitter setup before Mason adds its bin directory to
`PATH`, so the system `tree-sitter-cli` package is the one that must be
installed for that first start.

A previous lazy.nvim setup leaves generated parser/query state in
`~/.local/share/nvim/site`: the directories under `queries` are links into the
old `~/.local/share/nvim/lazy/nvim-treesitter` checkout. nvim-treesitter skips
a language when its parser already exists, even if its query links are stale.
When moving from lazy.nvim to this vim.pack config, remove that generated state
once so the current plugins can rebuild it:

```sh
rm -rf ~/.local/share/nvim/site/parser \
       ~/.local/share/nvim/site/parser-info \
       ~/.local/share/nvim/site/queries
```

Then start Neovim once. A fresh machine that never used lazy.nvim does not need
this cleanup. The old `~/.local/share/nvim/lazy` directory can also be removed
if no other config uses it.

To repair one language without deleting all parsers:

```vim
:TSUninstall python
:TSInstall python
```

Use `:checkhealth nvim-treesitter` to check the CLI and installed languages.

---

## 10. What Mason installs automatically

On the first start Neovim runs `mason-tool-installer` with
`run_on_start = true` and `auto_update = false`:

| Servers | Formatters |
| --- | --- |
| `lua-language-server`, `css-lsp`, `basedpyright`, `ruff`, `sqls` | `ruff`, `air`, `sqlfluff`, `prettier`, `prettierd`, `stylua`, `shfmt` |

Mason prepends its bin directory to `PATH`, so its copies take precedence over
system-installed ones. Useful commands:

| Command | Use |
| --- | --- |
| `:Mason` | install/remove tools manually |
| `:MasonToolsInstall` | re-check that every listed tool is installed |
| `:MasonToolsUpdate` | manually update installed tools |
| `:MasonToolsClean` | remove tools that are not listed |

---

## 11. WSL / Windows notes

- Run these steps inside the WSL Arch environment (the Neovim config lives
  there), including rustup, coursier and docker.
- Make sure a UTF-8 locale is generated. WSL often exports
  `LANG=en_US.UTF-8` even when that locale is absent; `locale` then reports
  errors for `LC_CTYPE`, `LC_MESSAGES` and `LC_ALL`:

  ```sh
  sudo sed -i 's/^#en_US\.UTF-8 UTF-8/en_US.UTF-8 UTF-8/' /etc/locale.gen
  sudo locale-gen
  ```

  `C.UTF-8` also works.
- Either run Docker inside WSL (`sudo systemctl enable --now docker`) or use
  Docker Desktop with WSL integration enabled. The container name stays
  `rstudio` in both cases.
- Keep `r-workspace` on the WSL filesystem (e.g. `~/019.RStudioDocker/r-workspace`),
  not on `/mnt/c`: performance is much better and bind-mount ownership is
  predictable.
- `HOST_WORKSPACE` is computed by compose as `${PWD}/r-workspace`, so build and
  start the stack from the same directory Neovim opens files from. The symlink
  inside the image is what makes host and container paths identical.
- On Windows/WSL, `DISABLE_AUTH=true` is already set in the compose file, so R
  files just work as long as the paths line up.

---

## 12. Sanity checks

```sh
nvim --headless +qa                                   # config starts without errors
./scripts/r-docker/bin/R --no-echo -e 'cat("R ok\n")' # R wrapper reaches the container
rust-analyzer --version && metals --version           # external servers
```

Inside Neovim:

- `:checkhealth lsp` — clients that started and their capabilities.
- `:checkhealth nvim-treesitter` — tree-sitter CLI and parsers.
- `:lua print(vim.inspect(vim.api.nvim_get_runtime_file("queries/python/highlights.scm", true)))`
  — should resolve under `site/pack/core/opt/nvim-treesitter`, not `lazy/`.
- `:Mason` — installed tools.
- Open a `.lua`, `.py`, `.rs`, `.scala`, `.sql` (project with `config.yml`) or
  `.R` file (under the shared workspace) and check that a client attaches and
  that treesitter highlighting works. Python keywords should be colored; if
  only identifiers are colored, the Python query links are stale (step 9).

The `rstudio` container has to be running for R; the R language server does not
fall back to a host `R` installation by design.
