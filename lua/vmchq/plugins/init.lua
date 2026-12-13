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
})

require("vmchq.plugins.colorscheme")
require("vmchq.plugins.icons")
require("vmchq.plugins.treesitter")
require("vmchq.plugins.highlights")
require("vmchq.plugins.oil")
require("vmchq.plugins.ui")

require("vmchq.plugins.keymaps")
