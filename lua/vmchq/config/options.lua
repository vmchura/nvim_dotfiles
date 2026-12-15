vim.g.mapleader = " "
vim.g.maplocalleader = " "

vim.o.clipboard = "unnamedplus"

vim.o.tabstop = 2
vim.o.shiftwidth = 2
vim.o.softtabstop = 2
vim.o.expandtab = true
vim.o.smartindent = true

vim.g.filetype_recommended_style = 0

vim.opt.iskeyword:append("-")

vim.o.number = true
vim.o.relativenumber = true
vim.o.cursorline = true
vim.o.wrap = false
vim.o.scrolloff = 10
vim.o.sidescrolloff = 8
vim.o.signcolumn = "yes"
vim.o.cmdheight = 0
vim.o.laststatus = 3
vim.o.winborder = "rounded"
vim.o.pumheight = 10
vim.o.pumblend = 10
vim.o.showmatch = true
vim.o.matchtime = 2
vim.o.title = true
vim.opt.fillchars:append("diff:╱")

vim.o.ignorecase = true
vim.o.smartcase = true

vim.opt.path:append("**")

vim.o.wildmode = "longest:full,full"
vim.opt.wildignore:append({ "*/node_modules/*", "*.o", "*.obj", "*.pyc", "*.class", "*.jar" })

vim.o.swapfile = false
vim.o.writebackup = false

vim.o.undofile = true
vim.o.undodir = vim.fn.stdpath("cache") .. "/undodir"

vim.o.updatetime = 300
vim.o.timeoutlen = 500
-- Keep this above 0: WSL/Windows Terminal can split terminal responses, and a
-- 0 timeout turns their bytes into typed key presses.
vim.o.ttimeoutlen = 50

vim.o.splitbelow = true
vim.o.splitright = true

vim.o.foldmethod = "expr"
vim.wo.foldexpr = vim.treesitter.foldexpr
vim.o.foldlevel = 99

vim.o.messagesopt = "hit-enter,history:500,timeout:5000,pager:<CR>"

require("vim._core.ui2").enable({
	msg = {
		targets = {
			default = "msg",
			empty = "cmd",
			confirm = "cmd",
			completion = "cmd",
			search_cmd = "cmd",
			search_count = "cmd",
			typed_cmd = "cmd",
			wildlist = "cmd",
			emsg = "pager",
			echoerr = "pager",
			lua_error = "pager",
			rpc_error = "pager",
			list_cmd = "pager",
			verbose = "pager",
			shell_cmd = "pager",
			shell_err = "pager",
			shell_out = "pager",
			progress = "pager",
		},
		msg = { height = 0.3 },
		pager = { height = 0.5 },
	},
})
