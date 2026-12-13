require("tiny-cmdline").setup({
	position = { x = "50%", y = "20%" },
})

require("vmchq.utils.tabline").setup()
vim.o.showtabline = 1
vim.o.tabline = "%!v:lua.Vmchq.tabline.render()"
