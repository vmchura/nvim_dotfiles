vim.api.nvim_create_user_command("ToggleFormatter", function()
	local bufnr = vim.api.nvim_get_current_buf()
	local disabled = not vim.b[bufnr].disable_autoformat
	vim.b[bufnr].disable_autoformat = disabled
	vim.notify(
		("Format on save %s for this buffer"):format(disabled and "disabled" or "enabled"),
		vim.log.levels.INFO
	)
end, { desc = "Toggle format on save for the current buffer" })
