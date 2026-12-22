local workspace = os.getenv("RNVIM_WORKSPACE") or vim.fn.expand("~/019.RStudioDocker/r-workspace")
local rwrapper = vim.fn.stdpath("config") .. "/scripts/r-docker/bin/R"

require("r").setup({
	-- Absolute paths instead of R_path: R.nvim's R_path handling emits a
	-- spurious "" entry on current Neovim.
	R_app = rwrapper,
	R_cmd = rwrapper,
	R_args = { "--quiet", "--no-save" },
	tmpdir = workspace .. "/.rnvim/tmp",
	compldir = workspace .. "/.rnvim",

	-- Insert ' %>% ' with the pipe key instead of the native '|>'.
	pipe_version = "magrittr",

	-- \qp / \qr run quarto::quarto_preview()/quarto_render() inside the
	-- container. Preview: fixed port, bound to 0.0.0.0 so the compose port
	-- mapping (4200) reaches it; no auto-browse (no browser in the container)
	-- — open http://localhost:4200.
	quarto_preview_args = ", browse = FALSE, port = 4200, host = '0.0.0.0'",

	-- R.nvim's buffer-local <LocalLeader> maps use Space (the same key as
	-- <leader>), so these would shadow global mappings such as <leader>l,
	-- <leader>d, <leader>o and <leader>bd. Keep chunk sending.
	disable_cmds = {
		"RSendLine",
		"RDSendLine",
		"RInsertLineOutput",
		"RDSendMBlock",
	},
})
