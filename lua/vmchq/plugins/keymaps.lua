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

-- LSP
map("n", "gd", function()
	Snacks.picker.lsp_definitions({ jump = { reuse_win = false } })
end, { desc = "Go to definition" })
map("n", "gD", function()
	Snacks.picker.lsp_declarations()
end, { desc = "Go to declaration" })
map("n", "gy", function()
	Snacks.picker.lsp_type_definitions()
end, { desc = "Go to type definition" })
map("n", "gr", function()
	Snacks.picker.lsp_references()
end, { desc = "List references" })
map("n", ";c", function()
	Snacks.picker.lsp_incoming_calls()
end, { desc = "List incoming calls" })

map("n", "K", vim.lsp.buf.hover, { desc = "Hover docs" })
map("n", "gK", vim.lsp.buf.signature_help, { desc = "Signature help" })
map("i", "<C-k>", vim.lsp.buf.signature_help, { desc = "Signature help" })

map("n", "<C-j>", function()
	vim.diagnostic.jump({ count = 1, float = true })
end, { desc = "Jump to the next diagnostic" })

map({ "n", "x" }, "<leader>ca", vim.lsp.buf.code_action, { desc = "Code actions" })
map("n", "<leader>cr", vim.lsp.buf.rename, { desc = "Rename symbol" })
map("n", "<leader>cR", function()
	Snacks.rename.rename_file()
end, { desc = "Rename file" })
map("n", "<leader>cl", function()
	Snacks.picker.lsp_config()
end, { desc = "LSP info" })

-- Agentic code helpers
map("n", "<leader>yf", function()
	require("vmchq.utils.editor").yank_relative_path_with_line()
end, { desc = "Yank relative path with line number" })

map("n", "<leader>yp", function()
	require("vmchq.utils.editor").yank_absolute_path_with_line()
end, { desc = "Yank absolute path with line number" })

map(
	"x",
	"<leader>cc",
	":<C-u>lua require('vmchq.utils.editor').copy_as_codeblock()<CR>",
	{ desc = "Copy selection as code block" }
)

-- Multicursor
local mc = require("multicursor-nvim")

map({ "n", "x" }, "<up>", function()
	mc.lineAddCursor(-1)
end, { desc = "Add cursor above" })
map({ "n", "x" }, "<down>", function()
	mc.lineAddCursor(1)
end, { desc = "Add cursor below" })
map({ "n", "x" }, "<leader><up>", function()
	mc.lineSkipCursor(-1)
end, { desc = "Skip cursor above" })
map({ "n", "x" }, "<leader><down>", function()
	mc.lineSkipCursor(1)
end, { desc = "Skip cursor below" })

map({ "n", "x" }, "<leader>n", function()
	mc.matchAddCursor(1)
end, { desc = "Add cursor on next match" })
map({ "n", "x" }, "<leader>s", function()
	mc.matchSkipCursor(1)
end, { desc = "Skip cursor on next match" })
map({ "n", "x" }, "<leader>N", function()
	mc.matchAddCursor(-1)
end, { desc = "Add cursor on previous match" })
map({ "n", "x" }, "<leader>S", function()
	mc.matchSkipCursor(-1)
end, { desc = "Skip cursor on previous match" })

map("n", "<c-leftmouse>", mc.handleMouse)
map("n", "<c-leftdrag>", mc.handleMouseDrag)
map("n", "<c-leftrelease>", mc.handleMouseRelease)

map({ "n", "x" }, "<c-q>", mc.toggleCursor, { desc = "Toggle cursors" })

mc.addKeymapLayer(function(layerSet)
	layerSet({ "n", "x" }, "<left>", mc.prevCursor)
	layerSet({ "n", "x" }, "<right>", mc.nextCursor)
	layerSet({ "n", "x" }, "<leader>x", mc.deleteCursor)
	layerSet("n", "<esc>", function()
		if not mc.cursorsEnabled() then
			mc.enableCursors()
		else
			mc.clearCursors()
		end
	end)
end)

-- Diff overlay (mini.diff)
map("n", "<leader>gd", function()
	local mini_diff = require("mini.diff")
	if mini_diff.get_buf_data(0) ~= nil then
		mini_diff.toggle_overlay()
	end
end, { desc = "Toggle diff overlay" })

vim.api.nvim_create_autocmd("User", {
	pattern = "MiniDiffUpdated",
	callback = function(ev)
		if vim.b[ev.buf].diff_keymaps then
			return
		end
		vim.b[ev.buf].diff_keymaps = true
		map("n", "]]", function()
			require("mini.diff").goto_hunk("next")
		end, { buffer = ev.buf, desc = "Next hunk" })
		map("n", "[[", function()
			require("mini.diff").goto_hunk("prev")
		end, { buffer = ev.buf, desc = "Previous hunk" })
	end,
})

map("n", ",gg", function()
	require("vmchq.utils.lazygit").open()
end, { desc = "Open lazygit" })

-- Live execution: Python (iron.nvim) and R (R.nvim)
map("n", "<leader>i", function()
	local ft = vim.bo.filetype
	if ft == "quarto" or ft == "rmd" then
		local line = vim.api.nvim_win_get_cursor(0)[1]
		vim.api.nvim_buf_set_lines(0, line, line, false, { "```{r}", "", "```" })
		vim.api.nvim_win_set_cursor(0, { line + 2, 0 })
		return
	end
	if ft ~= "python" and ft ~= "r" then
		return
	end
	local line = vim.api.nvim_win_get_cursor(0)[1]
	local next_line = vim.api.nvim_buf_get_lines(0, line, line + 1, false)[1]
	if next_line and next_line:match("^# ?%%") then
		return
	end
	vim.api.nvim_buf_set_lines(0, line, line, false, { "# %%" })
end, { desc = "Insert a # %% divider / R chunk below" })

local function send_r_block()
	-- Lua lists from nvim_buf_get_lines are 1-based, like the cursor line.
	local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
	local cursor = vim.api.nvim_win_get_cursor(0)[1]
	local function divider(line)
		return line:match("^%s*# ?%%") ~= nil
	end
	local first = cursor
	while first > 1 and not divider(lines[first]) do
		first = first - 1
	end
	if divider(lines[first]) then
		first = first + 1
	end
	local last = cursor
	while last < #lines and not divider(lines[last + 1]) do
		last = last + 1
	end
	if first > last then
		return
	end
	require("r.send").source_lines(vim.api.nvim_buf_get_lines(0, first - 1, last, false))
end

-- `# %%` cells for R and Python, and R.nvim's code chunks for Rmd/Quarto.
local function chunk_list()
	local ft = vim.bo.filetype
	if ft == "r" or ft == "python" then
		local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
		local starts = {}
		local first_divider
		for i, line in ipairs(lines) do
			if line:match("^%s*# ?%%") then
				first_divider = first_divider or i
				starts[#starts + 1] = i
			end
		end
		-- The lines before the first divider are a chunk when they contain code.
		local leading
		for i = 1, (first_divider or #lines + 1) - 1 do
			if lines[i]:match("%S") then
				leading = i
				break
			end
		end
		if leading then
			table.insert(starts, 1, leading)
		end
		local chunks = {}
		for i, start_row in ipairs(starts) do
			chunks[i] = { start_row = start_row, end_row = (starts[i + 1] or #lines + 1) - 1 }
		end
		return chunks
	end
	if ft == "quarto" or ft == "rmd" then
		local chunk = require("r.chunk")
		return chunk.filter_supported_langs(chunk.get_code_chunks(0) or {})
	end
	return {}
end

local function goto_chunk(direction)
	local chunks = chunk_list()
	local row = vim.api.nvim_win_get_cursor(0)[1]
	local current
	for i, chunk in ipairs(chunks) do
		if row >= chunk.start_row and row <= chunk.end_row then
			current = i
			break
		end
	end
	local target
	if current then
		target = chunks[current + direction]
	elseif direction > 0 then
		for _, chunk in ipairs(chunks) do
			if chunk.start_row > row then
				target = chunk
				break
			end
		end
	else
		for i = #chunks, 1, -1 do
			if chunks[i].end_row < row then
				target = chunks[i]
				break
			end
		end
	end
	if target then
		vim.api.nvim_win_set_cursor(0, { target.start_row, 0 })
	end
end

map("n", "<M-j>", function()
	goto_chunk(1)
end, { desc = "Go to next chunk" })

map("n", "<M-k>", function()
	goto_chunk(-1)
end, { desc = "Go to previous chunk" })

map("n", "<leader><CR><CR>", function()
	local ft = vim.bo.filetype
	if ft == "python" then
		require("iron.core").send_code_block(false)
	elseif ft == "r" then
		send_r_block()
	elseif ft == "quarto" or ft == "rmd" then
		require("r.rmd").send_current_chunk(false)
	end
end, { desc = "Send the # %% block / R chunk to the REPL" })
