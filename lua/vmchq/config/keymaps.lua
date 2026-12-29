local map = vim.keymap.set

map({ "n", "x" }, "x", '"+x')
map({ "n", "x" }, "<leader>x", '"_x')

map({ "n", "x" }, "<leader>d", '"_d')
map({ "n", "x" }, "<leader>c", '"_c')
map("x", "<leader>p", '"_dP')

map("n", "dw", '"_dw')

map("n", "+", "<C-a>")
map("n", "-", "<C-x>")
map("n", "<C-a>", "ggVG")

map("n", "te", "<cmd>tabnew<CR>")
map("n", "<Tab>", "<cmd>tabnext<CR>")
map("n", "<S-Tab>", "<cmd>tabprevious<CR>")

map("n", "ss", "<cmd>split<CR>")
map("n", "sv", "<cmd>vsplit<CR>")
map("n", "sh", "<C-w>h")
map("n", "sj", "<C-w>j")
map("n", "sk", "<C-w>k")
map("n", "sl", "<C-w>l")

map("n", "<C-m>", "<C-i>")

map("n", "<leader>o", "o<Esc>^Da")
map("n", "<leader>O", "O<Esc>^Da")

map("n", "<leader>bd", function()
	for _, buf in ipairs(vim.api.nvim_list_bufs()) do
		if
			vim.api.nvim_buf_is_loaded(buf)
			and vim.bo[buf].buftype == ""
			and not vim.bo[buf].modified
			and #vim.fn.win_findbuf(buf) == 0
		then
			vim.api.nvim_buf_delete(buf, {})
		end
	end
end)

vim.api.nvim_create_autocmd("FileType", {
	callback = function(ev)
		local ft = vim.bo[ev.buf].filetype
		if ft ~= "yaml" and ft ~= "markdown" then
			return
		end
		map(
			"x",
			"<M-a>",
			":<C-u>lua require('vmchq.utils.editor').uppercase_selection()<CR>",
			{ buffer = ev.buf, desc = "Uppercase selection and replace non-alphanumeric with _" }
		)
		map("x", "ya", ":CopyTrimmed<CR>", { buffer = ev.buf, desc = "Copy selection trimmed, without a leading dash" })
		map(
			"x",
			"<M-y>",
			":CopyTrimmed<CR>",
			{ buffer = ev.buf, desc = "Copy selection trimmed, without a leading dash" }
		)
	end,
})
