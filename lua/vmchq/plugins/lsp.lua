require("mason").setup()

require("mason-tool-installer").setup({
	ensure_installed = {
		"lua-language-server",
		"css-lsp",
		"basedpyright",
		"ruff",
		"sqls",
		"air",
		"sqlfluff",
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

-- Diagnostics look: underlined, not updated in insert mode, sorted by severity,
-- inline "● message" (source only when several sources are present), and
-- gutter icons from the shared icon set.
vim.diagnostic.config({
	underline = true,
	update_in_insert = false,
	severity_sort = true,
	virtual_text = {
		spacing = 4,
		source = "if_many",
		-- Neovim renders one prefix per diagnostic but shows only the last
		-- message on a line, so keep a single bullet on that message.
		prefix = function(_, i, total)
			return i == total and "●" or ""
		end,
	},
	signs = {
		text = {
			[vim.diagnostic.severity.ERROR] = MiniIcons.get("lsp", "error"),
			[vim.diagnostic.severity.WARN] = MiniIcons.get("lsp", "warn"),
			[vim.diagnostic.severity.INFO] = MiniIcons.get("lsp", "info"),
			[vim.diagnostic.severity.HINT] = MiniIcons.get("lsp", "hint"),
		},
	},
})

-- lua_ls's param-type hints are inlay hints; Neovim has them off by default.
vim.api.nvim_create_autocmd("LspAttach", {
	callback = function(ev)
		local client = vim.lsp.get_client_by_id(ev.data.client_id)
		if client and client.name == "lua_ls" and client.server_capabilities.inlayHintProvider then
			vim.lsp.inlay_hint.enable(true, { bufnr = ev.buf })
		end
	end,
})
