---@class utils.editor
local M = {}

-- Root detection markers
local root_patterns = { ".git", "lua", "package.json", "Makefile", "Cargo.toml", "go.mod", "pyproject.toml" }

--- Get the current working directory
---@return string
local function get_cwd()
	return vim.uv.cwd() or vim.fn.getcwd()
end

--- Normalize a path (resolve symlinks, strip the trailing slash)
---@param path string
---@return string
local function normalize(path)
	if path:sub(1, 1) == "~" then
		path = vim.fn.expand(path)
	end
	path = vim.uv.fs_realpath(path) or path
	return path:gsub("/$", "")
end

--- Find the project root directory
---@return string
local function get_root()
	local path = vim.api.nvim_buf_get_name(0)
	if path == "" then
		path = get_cwd()
	end
	path = vim.fs.dirname(path)

	local root = vim.fs.find(root_patterns, { path = path, upward = true })[1]
	if root then
		return normalize(vim.fs.dirname(root))
	end

	return normalize(get_cwd())
end

--- Copy the current file's path relative to cwd, with the line number.
function M.yank_relative_path_with_line()
	local path = vim.fn.expand("%:.") .. "#L" .. vim.fn.line(".")
	vim.fn.setreg("+", path)
	vim.notify("Yanked: " .. path, vim.log.levels.INFO)
end

--- Copy the current file's absolute path, with the line number.
function M.yank_absolute_path_with_line()
	local path = vim.fn.expand("%:p") .. "#L" .. vim.fn.line(".")
	vim.fn.setreg("+", path)
	vim.notify("Yanked: " .. path, vim.log.levels.INFO)
end

--- Copy the selected lines as a Markdown code block with filename and line attributes.
function M.copy_as_codeblock()
	local start_line = vim.fn.line("'<")
	local end_line = vim.fn.line("'>")
	local lines = vim.api.nvim_buf_get_lines(0, start_line - 1, end_line, false)

	local filepath = vim.api.nvim_buf_get_name(0)
	if filepath == "" then
		vim.notify("Buffer has no file name", vim.log.levels.WARN)
		return
	end

	local root = get_root()
	local relative = filepath:sub(#root + 2)
	local ft_to_lang = {
		typescriptreact = "tsx",
		javascriptreact = "jsx",
		typescript = "ts",
		javascript = "js",
	}
	local lang = ft_to_lang[vim.bo.filetype] or vim.bo.filetype

	local result = {}
	table.insert(result, "```" .. lang .. ' filename="' .. relative .. '" line=' .. start_line)
	for _, line in ipairs(lines) do
		table.insert(result, line)
	end
	table.insert(result, "```")

	local text = table.concat(result, "\n")
	vim.fn.setreg("+", text)
	vim.notify("Copied " .. #lines .. " lines as codeblock", vim.log.levels.INFO)
end

--- Uppercase text and replace every non-alphanumeric character with "_",
--- except ":" and "-".
---@param text string
---@return string
local function uppercase_identifier(text)
	return (text:upper():gsub("[^%w:%-]", "_"))
end

--- Uppercase the visual selection and replace non-alphanumeric characters
--- with "_", except ":" and "-".
function M.uppercase_selection()
	local start_pos = vim.fn.getpos("'<")
	local end_pos = vim.fn.getpos("'>")
	local start_line, start_col = start_pos[2], start_pos[3] - 1
	local end_line, end_col = end_pos[2], end_pos[3] - 1
	if start_line == 0 or end_line == 0 then
		return
	end

	local lines = vim.api.nvim_buf_get_lines(0, start_line - 1, end_line, false)
	local mode = vim.fn.visualmode()
	if mode == "V" then
		for i, line in ipairs(lines) do
			lines[i] = uppercase_identifier(line)
		end
	elseif mode == "\22" then
		local from, to = math.min(start_col, end_col), math.max(start_col, end_col)
		for i, line in ipairs(lines) do
			local line_to = math.min(to, #line - 1)
			if line_to >= from then
				lines[i] = line:sub(1, from)
					.. uppercase_identifier(line:sub(from + 1, line_to + 1))
					.. line:sub(line_to + 2)
			end
		end
	else
		for i, line in ipairs(lines) do
			local from = (i == 1) and start_col or 0
			local to = (i == #lines) and end_col or (#line - 1)
			lines[i] = line:sub(1, from) .. uppercase_identifier(line:sub(from + 1, to + 1)) .. line:sub(to + 2)
		end
	end
	vim.api.nvim_buf_set_lines(0, start_line - 1, end_line, false, lines)
end

--- Copy the given lines to the clipboard, trimming each line and removing a
--- leading "-".
---@param start_line integer
---@param end_line integer
function M.copy_trimmed_lines(start_line, end_line)
	local lines = vim.api.nvim_buf_get_lines(0, start_line - 1, end_line, false)
	local result = {}
	for _, line in ipairs(lines) do
		line = vim.trim(line)
		if line:sub(1, 1) == "-" then
			line = vim.trim(line:sub(2))
		end
		result[#result + 1] = line
	end
	vim.fn.setreg("+", table.concat(result, "\n"))
	vim.notify("Copied " .. #lines .. " trimmed lines", vim.log.levels.INFO)
end

return M
