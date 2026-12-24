require("todo-comments").setup({
	keywords = {
		-- Original defaults for TODO/FIXME/...; NOTE is blue (info) instead of
		-- the default hint color.
		NOTE = { color = "info" },
		-- CAUTION uses the WARN icon/color (yellow) and ERROR the FIX one (red).
		WARN = { alt = { "WARNING", "XXX", "CAUTION" } },
		FIX = { alt = { "FIXME", "BUG", "FIXIT", "ISSUE", "ERROR" } },
	},
	highlight = {
		-- Highlight keywords outside comments too (needed for Markdown).
		comments_only = false,
		-- The colon is optional, but require one following character: the
		-- plugin's "wide" background highlight asks for end_col + 1, which
		-- is out of range when the keyword ends the line.
		pattern = [[.*<(KEYWORDS)>.]]
	},
})

-- todo-comments does not redraw a buffer opened after startup until it is
-- edited (it only updates once per window). Refresh on buffer enter.
vim.api.nvim_create_autocmd("BufWinEnter", {
	callback = function()
		vim.schedule(function()
			require("todo-comments.highlight").update()
		end)
	end,
})

-- nvim-highlight-colors paints colors, so turn off Neovim's LSP document colors.
vim.lsp.document_color.enable(false)

require("nvim-highlight-colors").setup({
	render = "background",
	enable_hex = true,
	enable_short_hex = true,
	enable_rgb = true,
	enable_hsl = true,
	enable_hsl_without_function = true,
	enable_ansi = true,
	enable_var_usage = true,
	enable_tailwind = false,
})
