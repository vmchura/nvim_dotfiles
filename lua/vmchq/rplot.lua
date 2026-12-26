-- Show R plots in dedicated Neovim tabs, one image per tab.
--
-- R side: scripts/r-docker/rplot_helpers.R renders the current plot to a PNG
-- and calls this module through nvimcom. New plots open a new tab; updates to
-- the latest plot replace its image. Only the image of the current tab is
-- displayed, so the tabline stays usable with many images.
--
-- Neovim >= 0.13 draws the image with vim.ui.img (Kitty graphics protocol, so
-- WezTerm works, on native Arch and from WSL).

local M = {}

-- Terminal cells are about twice as tall as they are wide.
local CELL_ASPECT = 2.0

local state = {
	entries = {}, -- tabpage -> entry
	latest = nil, -- entry for the most recent new plot
	show_queue = {},
	show_scheduled = false,
	supports_checked = false,
	supports_images = false,
	warned = false,
	refresh_scheduled = false,
	autocmds_installed = false,
}

local group = vim.api.nvim_create_augroup("VmchqRPlot", { clear = true })

local function image_api()
	local ok, img = pcall(function()
		return vim.ui.img
	end)
	if ok and type(img) == "table" and type(img.set) == "function" then
		return img
	end
	return nil
end

local function has_image_support()
	if state.supports_checked then
		return state.supports_images
	end
	state.supports_checked = true
	local img = image_api()
	if not img then
		return false
	end
	if type(img._supported) == "function" then
		local ok, supported = pcall(img._supported)
		state.supports_images = ok and supported == true
	else
		state.supports_images = true
	end
	return state.supports_images
end

local function warn_unsupported()
	if state.warned then
		return
	end
	state.warned = true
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

local function hide_entry(entry)
	if not entry.img then
		return
	end
	local img = image_api()
	if img then
		pcall(img.del, entry.img)
	end
	entry.img = nil
end

local function hide_all_images()
	for _, entry in pairs(state.entries) do
		hide_entry(entry)
	end
end

local function window_area(entry)
	if not (entry.win and vim.api.nvim_win_is_valid(entry.win)) then
		return 0, 0
	end
	local info = vim.fn.getwininfo(entry.win)[1]
	if not info then
		return 0, 0
	end
	local width = vim.api.nvim_win_get_width(entry.win) - (info.textoff or 0)
	local height = info.height or 0
	return math.max(1, width), math.max(1, height)
end

local function fit_size(pixel_width, pixel_height, max_cols, max_rows)
	if max_cols < 1 or max_rows < 1 then
		return 0, 0
	end
	local aspect = pixel_width / pixel_height
	local cols = max_cols
	local rows = math.floor(cols / aspect / CELL_ASPECT + 0.5)
	if rows > max_rows then
		rows = max_rows
		cols = math.floor(rows * aspect * CELL_ASPECT + 0.5)
	end
	cols = math.max(1, math.min(cols, max_cols))
	rows = math.max(1, math.min(rows, max_rows))
	return cols, rows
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
-- plot image while a visible float (picker, hover, notification, cmdline)
-- overlaps it. Hidden UI2 floats are ignored.
local function another_float_overlaps(row, col, cols, rows)
	local bottom = row + rows - 1
	local right = col + cols - 1
	for _, other in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
		local cfg = vim.api.nvim_win_get_config(other)
		if cfg.relative and cfg.relative ~= "" and not cfg.hide then
			local r, c, w, h = float_rect(other)
			if r <= bottom and r + h - 1 >= row and c <= right and c + w - 1 >= col then
				return true
			end
		end
	end
	return false
end

local function place_entry(entry)
	local img = image_api()
	if not img or not entry.data then
		return
	end
	if not (entry.tab and vim.api.nvim_tabpage_is_valid(entry.tab)) then
		return
	end
	if vim.api.nvim_get_current_tabpage() ~= entry.tab then
		hide_entry(entry)
		return
	end
	if not (entry.win and vim.api.nvim_win_is_valid(entry.win)) then
		return
	end
	local pos = vim.fn.screenpos(entry.win, 1, 1)
	if pos.row == 0 or pos.col == 0 then
		hide_entry(entry)
		return
	end
	local area_cols, area_rows = window_area(entry)
	local cols, rows = fit_size(entry.pixel_width, entry.pixel_height, area_cols, area_rows)
	if cols == 0 or rows == 0 then
		hide_entry(entry)
		return
	end
	local row = pos.row + math.floor((area_rows - rows) / 2)
	local col = pos.col + math.floor((area_cols - cols) / 2)
	if another_float_overlaps(row, col, cols, rows) then
		hide_entry(entry)
		return
	end
	local opts = { row = row, col = col, width = cols, height = rows }
	entry.cols, entry.rows = cols, rows
	if entry.img then
		if pcall(img.set, entry.img, opts) then
			return
		end
		entry.img = nil
	end
	local ok, id = pcall(img.set, entry.data, opts)
	if ok then
		entry.img = id
	end
end

function M.refresh()
	local current_tab = vim.api.nvim_get_current_tabpage()
	local remove = {}
	for tab, entry in pairs(state.entries) do
		if
			not vim.api.nvim_tabpage_is_valid(tab)
			or not (entry.win and vim.api.nvim_win_is_valid(entry.win))
			or vim.api.nvim_win_get_tabpage(entry.win) ~= tab
			or vim.api.nvim_win_get_buf(entry.win) ~= entry.buf
		then
			hide_entry(entry)
			remove[#remove + 1] = tab
		elseif tab ~= current_tab then
			hide_entry(entry)
		else
			place_entry(entry)
		end
	end
	for _, tab in ipairs(remove) do
		local entry = state.entries[tab]
		state.entries[tab] = nil
		if state.latest == entry then
			state.latest = nil
		end
	end
end

local function schedule_refresh()
	if state.refresh_scheduled then
		return
	end
	state.refresh_scheduled = true
	vim.schedule(function()
		state.refresh_scheduled = false
		M.refresh()
	end)
end

function M.close()
	local tab = vim.api.nvim_get_current_tabpage()
	local entry = state.entries[tab]
	if not entry then
		return
	end
	hide_entry(entry)
	if entry.win and vim.api.nvim_win_is_valid(entry.win) then
		pcall(vim.api.nvim_win_close, entry.win, true)
	end
	state.entries[tab] = nil
	if state.latest == entry then
		state.latest = nil
	end
	schedule_refresh()
end

local function install_autocmds()
	if state.autocmds_installed then
		return
	end
	state.autocmds_installed = true
	vim.api.nvim_create_autocmd("TabLeave", {
		group = group,
		callback = function()
			hide_all_images()
		end,
	})
	vim.api.nvim_create_autocmd({
		"VimResized",
		"WinResized",
		"WinNew",
		"WinClosed",
		"WinEnter",
		"WinLeave",
		"TabEnter",
		"TabClosed",
		"CmdlineEnter",
		"CmdlineLeave",
	}, {
		group = group,
		callback = function()
			schedule_refresh()
		end,
	})
end

local function next_plot_number()
	vim.g.vmchq_rplot_counter = (vim.g.vmchq_rplot_counter or 0) + 1
	return vim.g.vmchq_rplot_counter
end

local function configure_window(win)
	local wo = vim.wo[win]
	wo.number = false
	wo.relativenumber = false
	wo.signcolumn = "no"
	wo.foldcolumn = "0"
	wo.statuscolumn = ""
	wo.list = false
	wo.wrap = false
	wo.cursorline = false
	wo.cursorcolumn = false
	wo.spell = false
	wo.winbar = ""
	wo.foldenable = false
	wo.colorcolumn = ""
	wo.fillchars = "eob: "
end

local function create_tab_entry(path, data, pixel_width, pixel_height)
	local prev_buf = vim.api.nvim_get_current_buf()
	local buf = vim.api.nvim_create_buf(false, true)
	vim.cmd("tabnew")
	local win = vim.api.nvim_get_current_win()
	local old_buf = vim.api.nvim_win_get_buf(win)
	vim.api.nvim_win_set_buf(win, buf)
	if
		old_buf ~= prev_buf
		and old_buf ~= buf
		and vim.api.nvim_buf_is_valid(old_buf)
		and vim.api.nvim_buf_get_name(old_buf) == ""
		and vim.bo[old_buf].buftype == ""
	then
		pcall(vim.api.nvim_buf_delete, old_buf, { force = true })
	end

	local name = "R plot " .. next_plot_number()
	if not pcall(vim.api.nvim_buf_set_name, buf, name) then
		pcall(vim.api.nvim_buf_set_name, buf, name .. " " .. tostring(vim.fn.getpid()))
	end
	vim.bo[buf].buftype = "nofile"
	vim.bo[buf].bufhidden = "wipe"
	vim.bo[buf].swapfile = false
	vim.bo[buf].filetype = "rplot"
	vim.bo[buf].modifiable = false
	vim.bo[buf].buflisted = false
	configure_window(win)
	vim.keymap.set("n", "q", M.close, { buffer = buf, desc = "Close R plot tab" })
	vim.keymap.set("n", "<Esc>", M.close, { buffer = buf, desc = "Close R plot tab" })

	local tab = vim.api.nvim_get_current_tabpage()
	local entry = {
		tab = tab,
		win = win,
		buf = buf,
		data = data,
		path = path,
		pixel_width = pixel_width,
		pixel_height = pixel_height,
		cols = 0,
		rows = 0,
		img = nil,
	}
	state.entries[tab] = entry
	state.latest = entry
	return entry
end

local function show_now(path, is_new)
	local data, width, height = read_png(path)
	if not data then
		vim.notify("R plot: " .. tostring(width), vim.log.levels.ERROR)
		return
	end
	-- R.nvim removes these on VimLeave.
	pcall(function()
		require("r.edit").add_for_deletion(path)
	end)
	if not has_image_support() then
		warn_unsupported()
		return
	end
	install_autocmds()

	if is_new then
		create_tab_entry(path, data, width, height)
	else
		local entry = state.latest
		if not entry then
			return
		end
		if not (entry.tab and vim.api.nvim_tabpage_is_valid(entry.tab)) then
			state.latest = nil
			return
		end
		if not (entry.win and vim.api.nvim_win_is_valid(entry.win)) then
			state.latest = nil
			return
		end
		hide_entry(entry)
		entry.path = path
		entry.data = data
		entry.pixel_width = width
		entry.pixel_height = height
	end
	schedule_refresh()
end

local function drain_queue()
	state.show_scheduled = false
	while #state.show_queue > 0 do
		local item = table.remove(state.show_queue, 1)
		show_now(item.path, item.is_new)
	end
end

function M.show(path, is_new)
	if type(path) ~= "string" or path == "" then
		return
	end
	state.show_queue[#state.show_queue + 1] = { path = path, is_new = is_new == true }
	if state.show_scheduled then
		return
	end
	state.show_scheduled = true
	vim.schedule(drain_queue)
end

return M
