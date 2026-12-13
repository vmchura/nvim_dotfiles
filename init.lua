vim.loader.enable()

_G.Vmchq = require("vmchq.utils")

require("vmchq.config.options")
require("vmchq.config.keymaps")
require("vmchq.config.autocmds")
require("vmchq.config.commands")
require("vmchq.config.workarounds")

require("vmchq.plugins")
