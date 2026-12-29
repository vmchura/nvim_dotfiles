vim.api.nvim_create_user_command("ToggleFormatter", function()
	local bufnr = vim.api.nvim_get_current_buf()
	local disabled = not vim.b[bufnr].disable_autoformat
	vim.b[bufnr].disable_autoformat = disabled
	vim.notify(
		("Format on save %s for this buffer"):format(disabled and "disabled" or "enabled"),
		vim.log.levels.INFO
	)
end, { desc = "Toggle format on save for the current buffer" })

vim.api.nvim_create_user_command("CopyTrimmed", function(args)
	local ft = vim.bo.filetype
	if ft ~= "yaml" and ft ~= "markdown" then
		vim.notify("CopyTrimmed only works in YAML and Markdown files", vim.log.levels.WARN)
		return
	end
	require("vmchq.utils.editor").copy_trimmed_lines(args.line1, args.line2)
end, { range = true, desc = "Copy selected lines trimmed, without a leading dash" })
