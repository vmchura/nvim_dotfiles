# R.nvim ⇄ Docker wrapper

`bin/R` and `bin/Rscript` are fake R executables for
[R.nvim](https://github.com/R-nvim/R.nvim). R.nvim runs R by invoking plain
host commands (`R` for the console, `R`/`R CMD` for background jobs such as
the `nvimcom` installer). There is no R on this host — R lives inside the
`rstudio` container (see `~/019.RStudioDocker/docker-compose.yml`). These
scripts sit on the host PATH, look like R to R.nvim, and teleport every
invocation into the container with `docker exec`.

## Where these files go

**Source of truth: this repository** (`~/.config/nvim/scripts/r-docker/bin/`).
R.nvim must be able to find executables named `R` and `Rscript` there.
Pick one:

1. **(recommended) Point R.nvim at these wrappers with absolute paths** —
   no copying, edits to this repo take effect immediately. In
   `require("r").setup{}`:

   ```lua
   local rwrapper = vim.fn.stdpath("config") .. "/scripts/r-docker/bin/R"
   require("r").setup({
       R_app = rwrapper,
       R_cmd = rwrapper,
       ...
   })
   ```

   Note: prefer this over `R_path`, whose handling currently emits a
   spurious `"" is not a directory` warning on recent Neovim. If you do use
   `R_path = ".../scripts/r-docker/bin"` instead, `R_app`/`R_cmd` can stay
   `"R"` and the wrapper dir is added to `PATH` (useful if other tools must
   find `Rscript`).

2. **Install (symlink) into the nvim data dir** — if you prefer the wrappers
   to live outside the config repo:

   ```sh
   mkdir -p ~/.local/share/nvim/r-docker
   ln -s ~/.config/nvim/scripts/r-docker/bin ~/.local/share/nvim/r-docker/bin
   ```

   then point `R_app`/`R_cmd` (or `R_path`) at
   `vim.fn.expand("~/.local/share/nvim/r-docker/bin")`. Symlink, not copy —
   updates flow from the repo.

Conform's R formatting (`styler`) also calls `R` — configure it with the
absolute wrapper path too (see `lua/plugins/conform.lua`, formatter
`r_styler`).

Whatever you choose: **do not** put them in a directory that already contains
a real R, and keep the scripts executable (`chmod +x bin/R bin/Rscript`).

## One-time setup

1. Container must be up: `cd ~/019.RStudioDocker && docker compose up -d`.
2. The host↔container path unification must be in place: the image contains a
   symlink `<host path of r-workspace> -> /home/rstudio/workspace` (built via
   the `HOST_WORKSPACE` build arg in `docker-compose.yml`), so path _strings_
   R.nvim embeds in R code resolve inside the container.
3. Directories shared between nvim and R (created once, they persist on the
   host bind mount):

   ```sh
   mkdir -p ~/019.RStudioDocker/r-workspace/.R/library
   mkdir -p ~/019.RStudioDocker/r-workspace/.rnvim/tmp
   ```

   In `require("r").setup{}` set `tmpdir` and `compldir` inside
   `~/019.RStudioDocker/r-workspace/.rnvim/...` (NOT `~/.cache/R.nvim` — that
   path does not exist in the container). Everything R.nvim shares with R —
   buffer files, tmp files, cache, `R_LIBS_USER` — must live under
   `r-workspace`, the only subtree visible on both sides. Files opened in nvim
   must live there too — paths outside it do not exist in the container (the
   wrapper falls back to the workspace root as cwd, but cannot translate
   path strings embedded in R code).

## How it works

| Piece                                                                                                                                        | Why                                                                                                                                                                                                                                                |
| -------------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `docker exec --user 1000:1000 -e HOME=/home/rstudio`                                                                                         | same uid as the host user → files written into `r-workspace` are yours; rocker conventions (`/home/rstudio`) apply                                                                                                                                 |
| `-w "$PWD"` → `cd "$PWD" \|\| cd <workspace>`                                                                                                | R starts in nvim's cwd when it exists inside the container (shared `r-workspace` subtree); otherwise falls back to the workspace root instead of failing                                                                                           |
| `-e RNVIM_TMPDIR / RNVIM_COMPLDIR / RNVIM_ID / RNVIM_SECRET / RNVIM_PORT / R_DEFAULT_PACKAGES` (no `=`, forwarded from R.nvim's environment) | session files, auth token, rnvimserver TCP port, and auto-loading of `nvimcom` at R startup                                                                                                                                                        |
| `-e R_LIBS=R_LIBS_USER=…/.R/library`                                                                                                        | `nvimcom` (and any `install.packages()`) goes to this library on the bind mount → survives container rebuilds; `R_LIBS` also prepends it to `.libPaths()` so R.nvim's installer writes there, not into root-owned `site-library`                       |
| `-e RNVIM_REMOTE_R=1 -e SSH_CONNECTION="<gateway> 0 <gateway> 22"`                                                                           | TCP fix: nvimcom normally connects to `127.0.0.1`; with these set it connects to the _first field of SSH_CONNECTION_ = the host's gateway IP for the container's compose network (computed at runtime), where `rnvimserver` listens (`INADDR_ANY`) |
| `-i` always, `-t` only when stdin/stdout are a terminal                                                                                      | stdin reaches R (piped `Rscript -`, formatters); interactive console → R sees a tty and gives a REPL; background jobs (`R --slave -f before_rns.R`) → non-interactive R and clean stdout for R.nvim's parser                                       |
| container-not-running check, exit 125                                                                                                        | clear error instead of a cryptic R.nvim failure                                                                                                                                                                                                    |

### Environment overrides

| Variable             | Default                              | Meaning                                                                          |
| -------------------- | ------------------------------------ | -------------------------------------------------------------------------------- |
| `R_DOCKER_CONTAINER` | `rstudio`                            | target container name                                                            |
| `R_DOCKER_USER`      | `1000:1000`                          | user[:group] inside the container                                                |
| `R_DOCKER_HOME`      | `/home/rstudio`                      | `HOME` inside the container                                                      |
| `R_DOCKER_LIBS`      | `/home/rstudio/workspace/.R/library` | library where `nvimcom` is installed                                             |
| `R_DOCKER_WORKDIR`   | `/home/rstudio/workspace`            | fallback working directory when the caller's cwd is not visible in the container |

## Test manually

```sh
bin/R --version
bin/R --quiet -e 'cat(getwd(), file.exists("/home/vmchura/019.RStudioDocker/r-workspace"), "\n")'
echo 'cat("hello from", R.version.string, "\n")' | bin/Rscript -
```

Expected: R 4.6.x, nvim's cwd, `TRUE`, and the greeting.

## Troubleshooting

- **`container 'rstudio' is not running`** → `cd ~/019.RStudioDocker && docker compose up -d`.
- **nvimcom connects but R.nvim says "The package nvimcom wasn't loaded yet"**
  → check `:RDebugInfo`; usually `nvimcom` failed to build (gcc/make missing
  in image — both are present) or `R_LIBS_USER` directory does not exist.
- **Object browser / completion dead, R console works** → the container→host
  TCP connection failed. Verify `docker inspect rstudio` gateway matches what
  the wrapper computes, and that no host firewall blocks container→host
  traffic on the `RNVIM_PORT` port.
- **`cannot open file '/home/vmchura/...'` inside R** → the `HOST_WORKSPACE`
  symlink is missing in the image (rebuild with the build arg set).

## R.nvim

`lua/vmchq/plugins/r.lua` points `R_app`/`R_cmd` at `bin/R`, sets `tmpdir` /
`compldir` under `r-workspace/.rnvim`, and `R_args = { "--quiet", "--no-save" }`.
The R console is started with `:R`; keymaps live in
`lua/vmchq/plugins/keymaps.lua` and are documented in the main `README.md`
(section 4) and in `intention.md` (8.3).

## Plots

`rplot_helpers.R` is the R-side half of the in-Neovim plot viewer. It is not
a wrapper: `after_R_start` copies it into the shared `.rnvim/tmp` and sources
it after R starts. It replaces R's default graphics device with a private
`pdf(NULL)`; a task callback then renders the current plot with `ragg` to a
PNG in `.rnvim/tmp` whenever it changes, and notifies `lua/vmchq/rplot.lua`
through nvimcom. Each new plot page gets a fresh PNG
(`plot_<RNVIM_ID>_<R pid>_<n>.png`); updates overwrite that plot's PNG. Neovim
displays the PNG with the 0.13 `vim.ui.img` API (Kitty graphics protocol,
supported by WezTerm), one image per tab, instead of the R console. The file
must live under the shared workspace for the host Neovim to read it. `ragg`
must be installed in the container; rocker/verse already has it.
