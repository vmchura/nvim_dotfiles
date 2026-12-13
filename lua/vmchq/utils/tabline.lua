local M = {}

local SOLID_LEFT_ARROW = "\238\130\186" -- nf-ple-lower_right_triangle (U+e0ba)
local SOLID_RIGHT_ARROW = "\238\130\184" -- nf-ple-lower_left_triangle (U+e0b8)
local MAX_NAME_LENGTH = 20
local TRUNCATE_TO = 17

--- Highlight groups for the tabline.
function M.setup()
	local colors = require("solarized-osaka.colors").setup()

	-- Active tab: yellow background, white text
	vim.api.nvim_set_hl(0, "TabLineActive", {
		fg = colors.base4,
		bg = colors.yellow,
		bold = true,
	})

	-- Inactive tab: base02 background, base0 text
	vim.api.nvim_set_hl(0, "TabLineInactive", {
		fg = colors.base0,
		bg = colors.base02,
	})

	-- Separator for active tab (yellow foreground, transparent background)
	vim.api.nvim_set_hl(0, "TabLineSepActive", {
		fg = colors.yellow,
		bg = "NONE",
	})

	-- Separator for inactive tab (base02 foreground, transparent background)
	vim.api.nvim_set_hl(0, "TabLineSepInactive", {
		fg = colors.base02,
		bg = "NONE",
	})

	-- Fill area (transparent)
	vim.api.nvim_set_hl(0, "TabLineFill", {
		bg = "NONE",
	})
end

--- Get the icon for a file name, with a fallback.
---@param filename string
---@return string icon
local function get_icon(filename)
	if MiniIcons and MiniIcons.get then
		return MiniIcons.get("file", filename)
	end
	return ""
end

--- Get the display name and icon for a buffer.
---@param bufnr number
---@return string name, string icon
local function get_buf_info(bufnr)
	local bufname = vim.api.nvim_buf_get_name(bufnr)
	local buftype = vim.bo[bufnr].buftype
	local filetype = vim.bo[bufnr].filetype

	if buftype == "terminal" then
		return "[Terminal]", ""
	end

	if filetype == "oil" then
		local dir = bufname:gsub("^oil://", "")
		dir = vim.fn.fnamemodify(dir, ":~")
		if #dir > MAX_NAME_LENGTH then
			dir = "…" .. dir:sub(-TRUNCATE_TO)
		end
		return dir, ""
	end

	if bufname == "" then
		return "[No Name]", ""
	end

	local filename = vim.fn.fnamemodify(bufname, ":t")
	local icon = get_icon(filename)

	if #filename > MAX_NAME_LENGTH then
		filename = filename:sub(1, TRUNCATE_TO) .. "…"
	end

	return filename, icon
end

--- Render a single tab.
---@param tabnr number
---@param is_active boolean
---@return string
local function render_tab(tabnr, is_active)
	local buflist = vim.fn.tabpagebuflist(tabnr)
	local winnr = vim.fn.tabpagewinnr(tabnr)
	local bufnr = buflist[winnr]

	if not bufnr then
		return ""
	end

	local filename, icon = get_buf_info(bufnr)
	local modified = vim.bo[bufnr].modified

	local title = "   " .. icon .. " " .. filename
	if modified then
		title = "   [+] " .. icon .. " " .. filename
	end
	title = title .. "   "

	local tab_hl = is_active and "%#TabLineActive#" or "%#TabLineInactive#"
	local sep_hl = is_active and "%#TabLineSepActive#" or "%#TabLineSepInactive#"

	return string.format(
		"%%%dT%s%s%s%s%s%s%%T",
		tabnr,
		sep_hl,
		SOLID_LEFT_ARROW,
		tab_hl,
		title,
		sep_hl,
		SOLID_RIGHT_ARROW
	)
end

--- Render the complete tabline.
---@return string
function M.render()
	local ok, result = pcall(function()
		local parts = {}
		local current_tab = vim.fn.tabpagenr()
		local tab_count = vim.fn.tabpagenr("$")

		for tabnr = 1, tab_count do
			local is_active = tabnr == current_tab
			parts[#parts + 1] = render_tab(tabnr, is_active)
		end

		return table.concat(parts) .. "%#TabLineFill#"
	end)

	if not ok then
		return "%#TabLineFill#"
	end
	return result
end

return M
