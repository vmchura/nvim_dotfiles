local lazygit_utils = require("vmchq.utils.lazygit")
local lualine_utils = require("vmchq.utils.lualine")

require("tiny-cmdline").setup({
	position = { x = "50%", y = "20%" },
})

require("vmchq.utils.tabline").setup()
vim.o.showtabline = 1
vim.o.tabline = "%!v:lua.Vmchq.tabline.render()"

require("lualine").setup({
	options = {
		theme = "auto",
		globalstatus = true,
		refresh = {
			events = {
				"WinEnter",
				"BufEnter",
				"BufWritePost",
				"SessionLoadPost",
				"FileChangedShellPost",
				"VimResized",
				"Filetype",
				"CursorMoved",
				"CursorMovedI",
				"ModeChanged",
				"RecordingEnter",
				"RecordingLeave",
			},
		},
	},
	sections = {
		lualine_a = { "mode" },
		lualine_b = { "branch" },
		lualine_c = {
			lualine_utils.root_dir(),
			{ "filetype", icon_only = true, separator = "", padding = { left = 1, right = 0 } },
			lualine_utils.pretty_path({
				length = 0,
				relative = "cwd",
				modified_hl = "MatchParen",
				directory_hl = "",
				filename_hl = "Bold",
			}),
		},
		lualine_x = {
			lualine_utils.macro_recording(),
			{ "diagnostics" },
			{ "diff" },
		},
		lualine_y = {
			{ "progress", separator = " ", padding = { left = 1, right = 1 } },
		},
		lualine_z = {
			{ "location", padding = { left = 1, right = 1 } },
		},
	},
})

require("incline").setup({
	window = {
		margin = { vertical = 0, horizontal = 1 },
		zindex = 10,
	},
	hide = {
		cursorline = "smart",
	},
	render = function(props)
		local filename = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(props.buf), ":t")
		local icon, hl = MiniIcons.get("file", filename)

		if vim.bo[props.buf].modified then
			filename = "[+] " .. filename
		end

		return { { icon, group = hl }, { " " }, { filename } }
	end,
})

require("snacks").setup({
	picker = { enabled = true },
	indent = { enabled = true },
	scroll = { enabled = false },
	notifier = { enabled = true },
	statuscolumn = { enabled = true },
	lazygit = {
		enabled = true,
		configure = true, -- auto-sets the nvim-remote preset and syncs the theme
		config = {
			os = {
				edit = lazygit_utils.edit_command(),
				editAtLine = lazygit_utils.edit_command({ at_line = true }),
			},
		},
		theme = {
			activeBorderColor = { fg = "WarningMsg", bold = true },
		},
	},
})
