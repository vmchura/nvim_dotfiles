require("mini.icons").setup({
	lsp = {
		error = { glyph = vim.fn.nr2char(0xf057), hl = "MiniIconsRed" },
		warn = { glyph = vim.fn.nr2char(0xf071), hl = "MiniIconsYellow" },
		info = { glyph = vim.fn.nr2char(0xf05a), hl = "MiniIconsBlue" },
		hint = { glyph = vim.fn.nr2char(0xf0eb), hl = "MiniIconsCyan" },
	},
})
require("mini.icons").mock_nvim_web_devicons()
