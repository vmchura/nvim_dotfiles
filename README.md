# Neovim config — manual setup (Arch Linux, local and WSL)

Most language servers and formatters are installed by **Mason** automatically on
the first Neovim start (and never auto-update). This file covers the parts Mason
cannot manage, plus one-time Arch prerequisites. Do the same steps inside WSL.

---

## 1. Base packages (Arch)

```sh
sudo pacman -S --needed git curl tar unzip \
    go nodejs npm python-pip \
    rustup docker docker-compose jdk-openjdk
```

| Package | Needed for |
| --- | --- |
| `go` | Mason builds `sqls` from source |
| `nodejs` + `npm` | `css-lsp`, `prettier`, `prettierd` (Mason, via npm) |
| `python-pip` | Mason installs `basedpyright` from PyPI |
| `rustup` | `rust-analyzer` |
| `docker` + `docker-compose` | R language server / later R execution |
| `jdk-openjdk` | Metals |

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

## 4. R language server (inside the RStudio container)

The R language server runs **inside the `rstudio` container**, not on the host.
Neovim calls `scripts/r-docker/bin/R`, which wraps `docker exec`.

**a. The image must contain the `languageserver` R package.** Add it to the
`install2.r` list in the RStudio `Dockerfile`, then rebuild:

```sh
docker compose build
docker compose up -d
```

One-off alternative (lost when the image is rebuilt):

```sh
docker exec -it rstudio R -e 'install.packages("languageserver", repos="https://cloud.r-project.org")'
```

**b. The container must be named `rstudio`** (`container_name: rstudio` in
`docker-compose.yml`). If you renamed it, start Neovim with
`RSTUDIO_CONTAINER=<name>`.

**c. Paths must line up.** Compose passes `HOST_WORKSPACE: ${PWD}/r-workspace`
and the Dockerfile creates that host path as a symlink to
`/home/rstudio/workspace`. So the container sees the same absolute paths as the
host. Keep R projects under the shared workspace; opening R files outside it
still shows the buffer, but project-wide features will not resolve.

**d. Test the wrapper:**

```sh
docker compose up -d
./scripts/r-docker/bin/R --no-echo -e 'cat("R ok\n")'
```

If the container is down, the R LSP command fails with a message from the
wrapper; that is expected.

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

---

## 6. What Mason installs automatically

On the first start Neovim runs `mason-tool-installer` with
`run_on_start = true` and `auto_update = false`:

| Servers | Formatters |
| --- | --- |
| `lua-language-server`, `css-lsp`, `basedpyright`, `ruff`, `sqls` | `ruff`, `prettier`, `prettierd`, `stylua`, `shfmt` |

Mason prepends its bin directory to `PATH`, so its copies take precedence over
system-installed ones. Useful commands:

| Command | Use |
| --- | --- |
| `:Mason` | install/remove tools manually |
| `:MasonToolsInstall` | re-check that every listed tool is installed |
| `:MasonToolsUpdate` | manually update installed tools |
| `:MasonToolsClean` | remove tools that are not listed |

---

## 7. WSL / Windows notes

- Run these steps inside the WSL Arch environment (the Neovim config lives
  there), including rustup, coursier and docker.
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

## 8. Sanity checks

```sh
nvim --headless +qa                                   # config starts without errors
./scripts/r-docker/bin/R --no-echo -e 'cat("R ok\n")' # R wrapper reaches the container
rust-analyzer --version && metals --version           # external servers
```

Inside Neovim:

- `:checkhealth lsp` — clients that started and their capabilities.
- `:Mason` — installed tools.
- Open a `.lua`, `.py`, `.rs`, `.scala`, `.sql` (project with `config.yml`) or
  `.R` file (under the shared workspace) and check that a client attaches.

The `rstudio` container has to be running for R; the R language server does not
fall back to a host `R` installation by design.
