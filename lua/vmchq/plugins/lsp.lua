require("mason").setup()

require("mason-tool-installer").setup({
	ensure_installed = {
		"lua-language-server",
		"css-lsp",
		"basedpyright",
		"ruff",
		"sqls",
		"prettier",
		"prettierd",
		"stylua",
		"shfmt",
	},
	auto_update = false,
	run_on_start = true,
})

-- R runs inside the rstudio Docker container.
local r_wrapper = vim.fn.stdpath("config") .. "/scripts/r-docker/bin/R"
vim.lsp.config("r_language_server", {
	cmd = { r_wrapper, "--no-echo", "-e", "languageserver::run()" },
})

-- sqls reads the project's config.yml. The client's cwd is the project root
-- (the directory containing the config.yml that marks the root), so the
-- relative path points at that file.
vim.lsp.config("sqls", {
	cmd = { "sqls", "-config", "config.yml" },
})

-- Let servers that support file operations update imports on rename.
-- Oil applies the resulting edits.
vim.lsp.config("*", {
	capabilities = {
		workspace = { fileOperations = { didRename = true, willRename = true } },
	},
})

vim.lsp.enable({
	"lua_ls",
	"cssls",
	"basedpyright",
	"ruff",
	"sqls",
	"r_language_server",
	"rust_analyzer",
	"metals",
})
