-- Minimal WezTerm config for this Neovim setup.
--
-- Uses WezTerm's default key/mouse bindings apart from the tab keys below.
-- No GPU/front-end overrides or animations. Kitty graphics is enabled for
-- Neovim's vim.ui.img (R plots, Neovim 0.13).
--
-- Point WezTerm at this file, or copy/symlink this whole directory to
-- ~/.config/wezterm.

local wezterm = require("wezterm")

-- Allow loading the local events/ and utils/ modules when this file is
-- passed with `--config-file` instead of living in ~/.config/wezterm.
package.path = wezterm.config_dir
	.. "/?.lua;"
	.. wezterm.config_dir
	.. "/?/init.lua;"
	.. package.path

local config = wezterm.config_builder()

local is_windows = wezterm.target_triple:find("windows") ~= nil

config.font = wezterm.font("JetBrainsMono Nerd Font", { weight = "Medium" })
config.font_size = 9.75
config.color_scheme = "Catppuccin Mocha"
config.enable_kitty_graphics = true

-- Native Arch: start Fish locally.
-- Windows: connect to WSL/Arch and start Fish there.
-- The default WSL distro is used; set Arch as default with
-- `wsl --set-default Arch` if another distro is currently the default.
config.default_prog = is_windows and { "wsl.exe", "-e", "fish", "-l" } or { "fish", "-l" }

config.window_padding = {
	left = 0,
	right = 0,
	top = 10,
	bottom = 7.5,
}

config.enable_tab_bar = true
config.hide_tab_bar_if_only_one_tab = false
config.tab_max_width = 23
config.use_fancy_tab_bar = false

config.scrollback_lines = 20000
config.audible_bell = "Disabled"
config.automatically_reload_config = true
config.status_update_interval = 1000

config.keys = {
	{ key = "t", mods = "CTRL", action = wezterm.action.SpawnTab("DefaultDomain") },
	{ key = "w", mods = "CTRL", action = wezterm.action.CloseCurrentTab({ confirm = false }) },

	-- tabs: navigation
	{ key = "PageDown", mods = "CTRL", action = wezterm.action.ActivateTabRelative(-1) },
	{ key = "PageUp", mods = "CTRL", action = wezterm.action.ActivateTabRelative(1) },
}

-- Tab title style from https://github.com/KevinSilvester/wezterm-config
require("events.tab-title").setup({
	hide_active_tab_unseen = true,
	unseen_icon = "numbered_box",
	show_progress = true,
})

-- Active Taskwarrior task, published by fish/conf.d/taskwarrior-status.fish.
require("events.task-status").setup()

-- Start the window maximized, from the KevinSilvester/wezterm-config reference.
require("events.gui-startup").setup()

return config
