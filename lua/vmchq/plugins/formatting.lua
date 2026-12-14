require("conform").setup({
	format_on_save = function(bufnr)
		if vim.b[bufnr].disable_autoformat then
			return
		end
		return { timeout_ms = 1000, lsp_format = "fallback" }
	end,
	formatters_by_ft = {
		json = { "prettierd", "prettier" },
		css = { "prettierd", "prettier" },
		scss = { "prettierd", "prettier" },
		less = { "prettierd", "prettier" },
		html = { "prettierd", "prettier" },
		markdown = { "prettierd", "prettier" },
		mdx = { "prettierd", "prettier" },
		yaml = { "prettierd", "prettier" },
		lua = { "stylua" },
		sh = { "shfmt" },
		fish = { "fish_indent" },
		python = { "ruff_organize_imports", "ruff_format" },
		rust = { "rustfmt" },
		scala = { "scalafmt" },
		sql = { "sqlfluff" },
		xml = { "xmlformatter" },
		tex = { "latexindent" },
		r = { "air", "r_styler" },
		quarto = { "r_styler" },
		rmd = { "r_styler" },
	},
	formatters = {
		sqlfluff = {
			options = { dialect = "postgres" },
			-- sqlfluff exits 1 when some violations cannot be auto-fixed, while
			-- still printing the fixed SQL; accept it so conform applies that.
			exit_codes = { 0, 1 },
		},
		-- Same as conform's builtin "styler", but run through the docker
		-- wrapper: the builtin resolves `R` on the host PATH.
		r_styler = {
			command = vim.fn.stdpath("config") .. "/scripts/r-docker/bin/R",
			args = { "-s", "-e", "styler::style_file(commandArgs(TRUE))", "--args", "$FILENAME" },
			stdin = false,
		},
	},
})
