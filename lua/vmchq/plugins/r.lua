local workspace = os.getenv("RNVIM_WORKSPACE") or vim.fn.expand("~/019.RStudioDocker/r-workspace")
local rwrapper = vim.fn.stdpath("config") .. "/scripts/r-docker/bin/R"
local rplot_helpers = vim.fn.stdpath("config") .. "/scripts/r-docker/rplot_helpers.R"
local spark_pretty_r = [==[.nvim_spark_pretty <- function(x, title = "spark") { txt <- capture.output(print(x)); txt <- gsub("\\\\", "\x12", txt); txt <- gsub("'", "\x13", txt); .C(nvimcom:::nvimcom_msg_to_nvim, paste0("require('r.run').show_obj('tabnew', '", title, "', 'rout', '", paste(txt, collapse = "\x14"), "')")); invisible(NULL) }]==]
local spark_schema_r = [==[.nvim_spark_schema_notify <- function(x) { nm <- paste(deparse(substitute(x)), collapse = " "); if (inherits(x, "tbl_pyspark")) { fields <- pysparklyr:::python_sdf(x)$schema$fields; df <- data.frame(name = vapply(fields, function(f) f$name, character(1)), type = vapply(fields, function(f) sub("\\(\\)$", "", as.character(f$dataType)), character(1)), stringsAsFactors = FALSE) } else { s <- sparklyr::sdf_schema(x); df <- data.frame(name = names(s), type = vapply(s, function(f) { if (is.character(f$type)) f$type else paste(capture.output(str(f$type)), collapse = " ") }, character(1)), stringsAsFactors = FALSE) }; w <- max(nchar(c("name", df$name))); txt <- paste(paste0(formatC(c("name", df$name), width = w, flag = "-"), "  ", c("type", df$type)), collapse = "\n"); b64 <- function(s) gsub("[\r\n]", "", jsonlite::base64_enc(charToRaw(enc2utf8(s)))); msg <- paste0("vim.schedule(function() vim.notify(vim.base64.decode('", b64(txt), "'), vim.log.levels.INFO, { title = vim.base64.decode('", b64(paste0("Spark schema: ", nm)), "'), timeout = 10000 }) end)"); .C(nvimcom:::nvimcom_msg_to_nvim, msg); invisible(NULL) }]==]

require("r").setup({
	-- Absolute paths instead of R_path: R.nvim's R_path handling emits a
	-- spurious "" entry on current Neovim.
	R_app = rwrapper,
	R_cmd = rwrapper,
	R_args = { "--quiet", "--no-save" },
	tmpdir = workspace .. "/.rnvim/tmp",
	compldir = workspace .. "/.rnvim",

	-- Insert the native pipe '|>' instead of ' %>% '.
	pipe_version = "native",
	-- A project's .Rproj file must not switch the pipe back to magrittr.
	rproj_prioritise = {},

	-- Alt+, inserts the pipe in insert mode. Mapping the key to <Plug> before
	-- R.nvim creates its keymaps makes it skip the default <Space>, mapping.
	hook = {
		after_R_start = function()
			vim.fn.writefile(
				{ spark_pretty_r, spark_schema_r },
				workspace .. "/.rnvim/tmp/spark_helpers.R"
			)
			vim.fn.writefile(
				vim.fn.readfile(rplot_helpers),
				workspace .. "/.rnvim/tmp/rplot_helpers.R"
			)
			require("r.run").send_to_nvimcom(
				"E",
				-- nvimcom's "E" handler evaluates only the first expression when
				-- the command contains semicolons, so source both in one loop.
				"for (f in c('spark_helpers.R', 'rplot_helpers.R')) source(file.path(Sys.getenv('RNVIM_TMPDIR'), f))"
			)
		end,

		on_filetype = function()
			vim.api.nvim_buf_set_keymap(0, "i", "<M-,>", "<Plug>RInsertPipe", {
				noremap = true,
				silent = true,
			})

			local function spark_viewer(expr)
				return function()
					local obj = vim.fn.expand("<cword>")
					if obj == "" then
						return
					end
					require("r.send").cmd(
						".nvim_spark_pretty("
							.. expr:format(obj)
							.. ", '"
							.. obj:gsub("[^%w]", "_")
							.. "')"
					)
				end
			end

			vim.keymap.set("n", "<leader>st", function()
				local obj = vim.fn.expand("<cword>")
				if obj == "" then
					return
				end
				require("r.send").cmd(".nvim_spark_schema_notify(" .. obj .. ")")
			end, { buffer = true, desc = "Spark schema" })

			vim.keymap.set("n", "<leader>ss", spark_viewer("sparklyr::sdf_describe(%s)"), {
				buffer = true,
				desc = "Spark describe (viewer)",
			})

			vim.keymap.set(
				"n",
				"<leader>sv",
				spark_viewer("head(sparklyr::sdf_sample(%s), 5)"),
				{ buffer = true, desc = "Spark sample (viewer)" }
			)
		end,
	},

	-- Same Spark keys inside the Object Browser. This table replaces R.nvim's
	-- defaults, so keep the native s and p entries.
	objbr_mappings = {
		s = "summary",
		p = "plot",
		["<leader>st"] = ".nvim_spark_schema_notify({object})",
		["<leader>ss"] = ".nvim_spark_pretty(sparklyr::sdf_describe({object}), '{object}')",
		["<leader>sv"] = ".nvim_spark_pretty(head(sparklyr::sdf_sample({object}), 5), '{object}')",
	},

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
		-- Frees <Space>ss for the Spark describe mapping.
		"RSendSelection",
	},
})

-- R.nvim 1.0.0's pipe helper temporarily maps <CR> and <C-j>, then deletes
-- those buffer-local mappings. That also deletes blink.cmp's buffer-local
-- <CR>, so Enter inserts a newline instead of accepting the completion for
-- the rest of the insert session. Keep the mappings blink installs on
-- InsertEnter and put them back after R.nvim's cleanup runs.
-- Backport of the upstream fix in R-nvim/R.nvim#623.
local pipe_keys = { "<CR>", "<C-j>" }
local saved_pipe_maps = {}

local function restore_pipe_maps(bufnr)
	local maps = saved_pipe_maps[bufnr]
	if not maps or not vim.api.nvim_buf_is_valid(bufnr) then
		return
	end
	for key, map in pairs(maps) do
		-- Leave R.nvim's temporary mapping alone while it is still there.
		if vim.fn.maparg(key, "i", false, true).buffer ~= 1 then
			vim.api.nvim_buf_call(bufnr, function()
				vim.fn.mapset("i", false, map)
			end)
		end
	end
end

vim.api.nvim_create_autocmd("InsertEnter", {
	callback = function(ev)
		-- Run after blink.cmp has applied its buffer-local keymaps.
		vim.schedule(function()
			if not vim.api.nvim_buf_is_valid(ev.buf) then
				return
			end
			local maps = {}
			for _, key in ipairs(pipe_keys) do
				local map = vim.fn.maparg(key, "i", false, true)
				if map.buffer == 1 then
					maps[key] = map
				end
			end
			saved_pipe_maps[ev.buf] = next(maps) and maps or nil
		end)
	end,
})

vim.api.nvim_create_autocmd({ "TextChangedI", "CursorMovedI", "InsertLeave" }, {
	callback = function(ev)
		if not saved_pipe_maps[ev.buf] then
			return
		end
		-- Run after R.nvim's own one-shot cleanup for the same event.
		vim.schedule(function()
			restore_pipe_maps(ev.buf)
		end)
	end,
})

vim.api.nvim_create_autocmd("BufWipeout", {
	callback = function(ev)
		saved_pipe_maps[ev.buf] = nil
	end,
})
