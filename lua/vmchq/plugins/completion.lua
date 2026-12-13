local cmp = require("blink.cmp")

-- Kind icons come from the shared icon set.
local kind_icons = {}
for _, kind in pairs(vim.lsp.protocol.CompletionItemKind) do
	if type(kind) == "string" then
		kind_icons[kind] = MiniIcons.get("lsp", kind)
	end
end

cmp.setup({
	completion = {
		accept = {
			auto_brackets = { enabled = true },
		},
		documentation = {
			auto_show = true,
			auto_show_delay_ms = 200,
		},
		ghost_text = { enabled = true },
		menu = {
			draw = { treesitter = { "lsp" } },
		},
	},
	cmdline = {
		enabled = true,
		keymap = { preset = "cmdline" },
		completion = {
			list = { selection = { preselect = false } },
			menu = {
				auto_show = function()
					return vim.fn.getcmdtype() == ":"
				end,
			},
		},
	},
	keymap = { preset = "enter" },
	appearance = { kind_icons = kind_icons },
})

-- Give every language server from 5.1 blink.cmp's completion capabilities.
vim.lsp.config("*", {
	capabilities = cmp.get_lsp_capabilities(),
})
