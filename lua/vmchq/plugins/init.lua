vim.pack.add({
	"https://github.com/rachartier/tiny-cmdline.nvim",
	"https://github.com/craftzdog/solarized-osaka.nvim",
	"https://github.com/nvim-mini/mini.icons",
	"https://github.com/nvim-lualine/lualine.nvim",
	"https://github.com/b0o/incline.nvim",
	"https://github.com/folke/snacks.nvim",
	"https://github.com/stevearc/oil.nvim",
	"https://github.com/nvim-treesitter/nvim-treesitter",
	"https://github.com/folke/todo-comments.nvim",
	"https://github.com/brenoprata10/nvim-highlight-colors",
	"https://github.com/mason-org/mason.nvim",
	"https://github.com/WhoIsSethDaniel/mason-tool-installer.nvim",
	"https://github.com/neovim/nvim-lspconfig",
	{ src = "https://github.com/Saghen/blink.cmp", version = vim.version.range("^1") },
	"https://github.com/nvim-mini/mini.pairs",
	"https://github.com/stevearc/conform.nvim",
	{ src = "https://github.com/jake-stewart/multicursor.nvim", version = "1.0" },
	{ src = "https://github.com/craftzdog/mini.diff", version = "feat/grouping" },
	"https://github.com/Vigemus/iron.nvim",
	{ src = "https://github.com/R-nvim/R.nvim", version = vim.version.range("^1") },
})

require("vmchq.plugins.colorscheme")
require("vmchq.plugins.icons")
require("vmchq.plugins.treesitter")
require("vmchq.plugins.highlights")
require("vmchq.plugins.lsp")
require("vmchq.plugins.completion")
require("vmchq.plugins.pairs")
require("vmchq.plugins.formatting")
require("vmchq.plugins.iron")
require("vmchq.plugins.r")
require("vmchq.plugins.multicursor")
require("vmchq.plugins.git")
require("vmchq.plugins.oil")
require("vmchq.plugins.ui")

require("vmchq.plugins.keymaps")
