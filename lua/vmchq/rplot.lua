-- Show R plots inside Neovim.
--
-- R side: scripts/r-docker/rplot_helpers.R renders the current plot to a PNG
-- and calls this module through nvimcom. The PNG lives in R.nvim's tmpdir,
-- which is shared by the host and the rstudio container. Neovim reads it and
-- draws it with the 0.13 `vim.ui.img` API (Kitty graphics protocol, so WezTerm
-- works, both on native Arch and from WSL).

local M = {}

local state = {
	win = nil,
	buf = nil,
	img = nil, -- id returned by vim.ui.img.set
	path = nil,
	data = nil,
	pixel_width = 0,
	pixel_height = 0,
	cols = 0,
	rows = 0,
}

-- Terminal cells are about twice as tall as they are wide.
local CELL_ASPECT = 2.0

local group = vim.api.nvim_create_augroup("VmchqRPlot", { clear = true })
local autocmds_installed = false
local supports_checked = false
local supports_images = false
local warned = false
local pending_path = nil
local show_scheduled = false
local refresh_scheduled = false
local need_relayout = false

local function image_api()
	local ok, img = pcall(function() return vim.ui.img end)
	if ok and type(img) == "table" and type(img.set) == "function" then
		return img
	end
	return nil
end

local function has_image_support()
	if supports_checked then
		return supports_images
	end
	supports_checked = true
	local img = image_api()
	if not img then
		return false
	end
	if type(img._supported) == "function" then
		local ok, supported = pcall(img._supported)
		supports_images = ok and supported == true
	else
		supports_images = true
	end
	return supports_images
end

local function warn_unsupported()
	if warned then
		return
	end
	warned = true
	vim.notify(
		"R plots need Neovim 0.13 (vim.ui.img) and a terminal with Kitty graphics support, e.g. WezTerm.",
		vim.log.levels.WARN
	)
end

local function read_png(path)
	local file, err = io.open(path, "rb")
	if not file then
		return nil, err
	end
	local data = file:read("*a")
	file:close()
	if not data or #data < 24 or data:sub(1, 8) ~= "\137PNG\r\n\26\n" then
		return nil, "not a PNG file"
	end

	local function be32(offset)
		local a, b, c, d = data:byte(offset, offset + 3)
		if not a then
			return nil
		end
		return ((a * 256 + b) * 256 + c) * 256 + d
	end

	local width, height = be32(17), be32(21)
	if not width or not height or width == 0 or height == 0 then
		return nil, "invalid PNG dimensions"
	end
	return data, width, height
end

local function fit_size(pixel_width, pixel_height)
	local max_cols = math.max(20, math.min(80, vim.o.columns - 8))
	local max_rows = math.max(8, math.min(30, vim.o.lines - 8))
	local aspect = pixel_width / pixel_height
	local cols = max_cols
	local rows = math.floor(cols / aspect / CELL_ASPECT + 0.5)
	if rows > max_rows then
		rows = max_rows
		cols = math.floor(rows * aspect * CELL_ASPECT + 0.5)
	end
	cols = math.max(12, math.min(cols, vim.o.columns - 6))
	rows = math.max(4, math.min(rows, vim.o.lines - 6))
	return cols, rows
end

local function centered(cols, rows)
	local row = math.max(0, math.floor((vim.o.lines - rows) / 2) - 1)
	local col = math.max(0, math.floor((vim.o.columns - cols) / 2))
	return row, col
end

local function delete_image()
	local img = image_api()
	if img and state.img then
		pcall(img.del, state.img)
	end
	state.img = nil
end

function M.close()
	delete_image()
	if state.win and vim.api.nvim_win_is_valid(state.win) then
		pcall(vim.api.nvim_win_close, state.win, true)
	end
	state.win = nil
	state.buf = nil
end

local function set_window_geometry(cols, rows)
	local win = state.win
	if not (win and vim.api.nvim_win_is_valid(win)) then
		return
	end
	local row, col = centered(cols, rows)
	local cfg = vim.api.nvim_win_get_config(win)
	if cfg.width == cols and cfg.height == rows and cfg.row == row and cfg.col == col then
		state.cols, state.rows = cols, rows
		return
	end
	pcall(vim.api.nvim_win_set_config, win, {
		relative = "editor",
		width = cols,
		height = rows,
		row = row,
		col = col,
	})
	state.cols, state.rows = cols, rows
end

local function open_window(cols, rows)
	local buf = vim.api.nvim_create_buf(false, true)
	vim.bo[buf].bufhidden = "wipe"
	vim.bo[buf].filetype = "rplot"
	local row, col = centered(cols, rows)
	local win = vim.api.nvim_open_win(buf, false, {
		relative = "editor",
		width = cols,
		height = rows,
		row = row,
		col = col,
		style = "minimal",
		border = "rounded",
		title = " R plot ",
		title_pos = "center",
	})
	vim.keymap.set("n", "q", M.close, { buffer = buf, desc = "Close R plot" })
	vim.keymap.set("n", "<Esc>", M.close, { buffer = buf, desc = "Close R plot" })
	state.win = win
	state.buf = buf
	state.cols, state.rows = cols, rows
end

-- Screen rectangle of a floating window, borders included.
local function float_rect(win)
	local cfg = vim.api.nvim_win_get_config(win)
	local pos = vim.api.nvim_win_get_position(win)
	local width = vim.api.nvim_win_get_width(win)
	local height = vim.api.nvim_win_get_height(win)
	if cfg.border and cfg.border ~= "none" and cfg.border ~= "" then
		width = width + 2
		height = height + 2
	end
	return pos[1] + 1, pos[2] + 1, width, height
end

-- Images are drawn above all text, including other floating windows. Hide the
-- plot image while another float (picker, hover, notification) overlaps it.
local function another_float_overlaps(win, row, col)
	local bottom = row + state.rows - 1
	local right = col + state.cols - 1
	for _, other in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
		if other ~= win then
			local cfg = vim.api.nvim_win_get_config(other)
			if cfg.relative and cfg.relative ~= "" then
				local r, c, w, h = float_rect(other)
				if r <= bottom and r + h - 1 >= row and c <= right and c + w - 1 >= col then
					return true
				end
			end
		end
	end
	return false
end

local function place_image()
	local img = image_api()
	if not img or not state.data then
		return
	end
	if not (state.win and vim.api.nvim_win_is_valid(state.win)) then
		return
	end
	if vim.api.nvim_win_get_tabpage(state.win) ~= vim.api.nvim_get_current_tabpage() then
		delete_image()
		return
	end
	local pos = vim.fn.screenpos(state.win, 1, 1)
	if pos.row == 0 or pos.col == 0 then
		return
	end
	if another_float_overlaps(state.win, pos.row, pos.col) then
		delete_image()
		return
	end
	local opts = { row = pos.row, col = pos.col, width = state.cols, height = state.rows }
	if state.img then
		if pcall(img.set, state.img, opts) then
			return
		end
		state.img = nil
	end
	local ok, id = pcall(img.set, state.data, opts)
	if ok then
		state.img = id
	end
end

function M.refresh()
	local win = state.win
	if not (win and vim.api.nvim_win_is_valid(win)) then
		delete_image()
		state.win = nil
		state.buf = nil
		return
	end
	place_image()
end

local function relayout()
	if not (state.win and vim.api.nvim_win_is_valid(state.win) and state.data) then
		return
	end
	local cols, rows = fit_size(state.pixel_width, state.pixel_height)
	set_window_geometry(cols, rows)
end

local function schedule(relayout_first)
	if relayout_first then
		need_relayout = true
	end
	if refresh_scheduled then
		return
	end
	refresh_scheduled = true
	vim.schedule(function()
		refresh_scheduled = false
		if need_relayout then
			need_relayout = false
			relayout()
		end
		M.refresh()
	end)
end

local function install_autocmds()
	if autocmds_installed then
		return
	end
	autocmds_installed = true
	vim.api.nvim_create_autocmd("VimResized", {
		group = group,
		callback = function() schedule(true) end,
	})
	vim.api.nvim_create_autocmd({
		"WinResized",
		"WinNew",
		"WinClosed",
		"WinEnter",
		"WinLeave",
		"TabEnter",
		"TabLeave",
		"CmdlineEnter",
		"CmdlineLeave",
	}, {
		group = group,
		callback = function() schedule(false) end,
	})
end

local function show_now(path)
	local data, width, height = read_png(path)
	if not data then
		vim.notify("R plot: " .. tostring(width), vim.log.levels.ERROR)
		return
	end
	-- R.nvim removes this on VimLeave, so one PNG per Neovim session does not
	-- accumulate in its tmpdir.
	pcall(function()
		require("r.edit").add_for_deletion(path)
	end)
	if not has_image_support() then
		warn_unsupported()
		return
	end

	delete_image()
	state.path = path
	state.data = data
	state.pixel_width = width
	state.pixel_height = height

	-- If the plot window lives in another tab, reopen it in this one.
	if
		state.win
		and vim.api.nvim_win_is_valid(state.win)
		and vim.api.nvim_win_get_tabpage(state.win) ~= vim.api.nvim_get_current_tabpage()
	then
		M.close()
	end

	install_autocmds()
	local cols, rows = fit_size(width, height)
	if state.win and vim.api.nvim_win_is_valid(state.win) then
		set_window_geometry(cols, rows)
	else
		open_window(cols, rows)
	end
	schedule(false)
end

function M.show(path)
	pending_path = path
	if show_scheduled then
		return
	end
	show_scheduled = true
	vim.schedule(function()
		show_scheduled = false
		local p = pending_path
		pending_path = nil
		if p then
			show_now(p)
		end
	end)
end

return M
