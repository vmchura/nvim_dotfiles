local common = require("iron.fts.common")
local view = require("iron.view")

require("iron.core").setup({
	config = {
		-- iron's default bottom split
		repl_open_cmd = view.split.botright(40),
		repl_definition = {
			python = {
				command = { "uv", "run", "python" },
				format = common.bracketed_paste_python,
				block_dividers = { "# %%", "#%%" },
				env = { PYTHON_BASIC_REPL = "1" },
			},
		},
	},
})
