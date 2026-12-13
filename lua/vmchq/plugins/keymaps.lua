local map = vim.keymap.set

map("n", ";D", function()
	Snacks.picker.files({ hidden = true })
end, { desc = "Find files (including hidden)" })

map("n", ";d", function()
	Snacks.picker.files({ hidden = false })
end, { desc = "Find files (no hidden files)" })

map("n", ";f", function()
	Snacks.picker.grep({ hidden = true })
end, { desc = "Live grep (including hidden)" })

map("n", ";;", function()
	Snacks.picker.resume()
end, { desc = "Resume picker" })

map("n", "\\\\", function()
	Snacks.picker.buffers({
		confirm = function(picker, item)
			picker:close()
			if not item then
				return
			end
			-- Jump to a window that already shows the buffer.
			vim.schedule(function()
				for _, tab in ipairs(vim.api.nvim_list_tabpages()) do
					for _, win in ipairs(vim.api.nvim_tabpage_list_wins(tab)) do
						if vim.api.nvim_win_get_buf(win) == item.buf then
							vim.api.nvim_set_current_tabpage(tab)
							vim.api.nvim_set_current_win(win)
							return
						end
					end
				end
				vim.api.nvim_set_current_buf(item.buf)
			end)
		end,
	})
end, { desc = "List buffers" })

map("n", ";e", function()
	Snacks.picker.diagnostics()
end, { desc = "Diagnostics" })

map("n", ";n", function()
	Snacks.picker.notifications()
end, { desc = "Notifications" })

map("n", ";h", function()
	Snacks.picker.git_diff()
end, { desc = "Git diff hunks" })

map("n", "sf", function()
	require("oil").open_float(nil, { preview = {} })
end, { desc = "Open file explorer in a float" })

map({ "n", "x" }, "<leader>l", function()
	require("conform").format({ async = true, lsp_format = "fallback" })
end, { desc = "Format buffer" })
