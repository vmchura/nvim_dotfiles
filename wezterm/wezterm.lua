-- Minimal WezTerm config for this Neovim setup.
--
-- Uses WezTerm's default key and mouse bindings so Neovim keeps its own
-- Ctrl+<letter>, Alt+..., PageUp/PageDown and F1 mappings.
-- No images, GPU/front-end overrides, animations or custom status scripts.
--
-- Point WezTerm at this file, or symlink this directory to
-- ~/.config/wezterm.

local wezterm = require("wezterm")

local config = wezterm.config_builder()

local is_windows = wezterm.target_triple:find("windows") ~= nil

config.font = wezterm.font("JetBrainsMono Nerd Font", { weight = "Medium" })
config.font_size = 9.75
config.color_scheme = "Catppuccin Mocha"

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
config.hide_tab_bar_if_only_one_tab = true
config.use_fancy_tab_bar = false

config.scrollback_lines = 20000
config.audible_bell = "Disabled"
config.automatically_reload_config = true

config.keys = {
	{ key = "t", mods = "CTRL", action = wezterm.action.SpawnTab("DefaultDomain") },
	{ key = "w", mods = "CTRL", action = wezterm.action.CloseCurrentTab({ confirm = false }) },

	-- tabs: navigation
	{ key = "PageDown", mods = "CTRL", action = wezterm.action.ActivateTabRelative(-1) },
	{ key = "PageUp", mods = "CTRL", action = wezterm.action.ActivateTabRelative(1) },
}

return config
