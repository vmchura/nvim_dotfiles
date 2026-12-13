---@class utils.lualine
local M = {}

-- Root detection markers
local root_patterns = { ".git", "lua", "package.json", "Makefile", "Cargo.toml", "go.mod", "pyproject.toml" }

--- Get the current working directory.
---@return string
local function get_cwd()
	return vim.uv.cwd() or vim.fn.getcwd()
end

--- Normalize a path (resolve symlinks, strip the trailing slash).
---@param path string
---@return string
local function normalize(path)
	if path:sub(1, 1) == "~" then
		path = vim.fn.expand(path)
	end
	path = vim.uv.fs_realpath(path) or path
	return path:gsub("/$", "")
end

--- Find the project root by searching upward for the root markers.
---@return string
local function get_root()
	local bufname = vim.api.nvim_buf_get_name(0)
	local start = bufname ~= "" and vim.fs.dirname(bufname) or get_cwd()

	local marker = vim.fs.find(root_patterns, { path = start, upward = true })[1]
	if marker then
		return normalize(vim.fs.dirname(marker))
	end

	return normalize(get_cwd())
end

--- Build a lualine component showing the file path, with the directory part
--- dimmer than the file name.
---@param opts? {relative: "cwd"|"root", modified_hl: string?, directory_hl: string?, filename_hl: string?, length: number?}
function M.pretty_path(opts)
	opts = vim.tbl_extend("force", {
		relative = "cwd",
		modified_hl = "MatchParen",
		directory_hl = "",
		filename_hl = "Bold",
		length = 3,
	}, opts or {})

	return function(self)
		local path = vim.fn.expand("%:p")
		if path == "" then
			return ""
		end

		path = normalize(path)

		local root = opts.relative == "root" and get_root() or normalize(get_cwd())
		if path:find(root, 1, true) == 1 then
			path = path:sub(#root + 2)
		end

		local sep = package.config:sub(1, 1)
		local parts = vim.split(path, "[\\/]")

		if opts.length > 0 and #parts > opts.length then
			local truncated = { parts[1], "…" }
			for i = #parts - opts.length + 2, #parts do
				table.insert(truncated, parts[i])
			end
			parts = truncated
		end

		local filename = parts[#parts]
		local dir = ""
		if #parts > 1 then
			dir = table.concat(vim.list_slice(parts, 1, #parts - 1), sep) .. sep
		end

		local hl_group = "lualine_c_normal"
		if self and self.options and self.options.section then
			hl_group = "lualine_" .. self.options.section .. "_normal"
		end

		local dir_part = dir
		if dir ~= "" and opts.directory_hl ~= "" then
			dir_part = "%#" .. opts.directory_hl .. "#" .. dir .. "%#" .. hl_group .. "#"
		end

		local file_hl = vim.bo.modified and opts.modified_hl or opts.filename_hl
		local file_part = file_hl ~= ""
				and ("%#" .. file_hl .. "#" .. filename .. "%#" .. hl_group .. "#")
			or filename

		return dir_part .. file_part
	end
end

--- Build a lualine component showing the project root name, only when it
--- differs from the cwd.
function M.root_dir()
	return {
		function()
			return vim.fs.basename(get_root())
		end,
		cond = function()
			return get_root() ~= normalize(get_cwd())
		end,
	}
end

--- Build a lualine component showing the register a macro is recorded into.
function M.macro_recording()
	return {
		function()
			return "@" .. vim.fn.reg_recording()
		end,
		cond = function()
			return vim.fn.reg_recording() ~= ""
		end,
	}
end

return M
