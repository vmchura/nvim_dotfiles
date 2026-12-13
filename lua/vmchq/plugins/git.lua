require("mini.diff").setup({
	view = {
		overlay_style = "hunk",
	},
	-- The hunk jumps are set as buffer-local mappings in keymaps.lua.
	mappings = {
		goto_first = "",
		goto_prev = "",
		goto_next = "",
		goto_last = "",
	},
})
