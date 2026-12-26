# Show R plots inside Neovim.
#
# R.nvim copies this file to its tmpdir and sources it when R starts.  The
# default graphics device is replaced by a headless pdf device; a task callback
# records the current plot, renders it to a PNG with ragg and tells Neovim
# (over nvimcom) whenever the plot changes, and whether a new plot page started.
# Neovim displays new pages in new tabs with vim.ui.img (Neovim >= 0.13, Kitty
# graphics protocol, e.g. WezTerm) and updates the latest plot in place.

.nvim_plot_state <- new.env(parent = emptyenv())
.nvim_plot_state$dev <- 0L
.nvim_plot_state$snapshot <- NULL
.nvim_plot_state$new_plot <- FALSE
.nvim_plot_state$warned <- FALSE
.nvim_plot_state$file <- NULL
.nvim_plot_state$seq <- 0L

.nvim_plot_new_hook <- function(...) {
    if (grDevices::dev.cur() == .nvim_plot_state$dev) {
        .nvim_plot_state$new_plot <- TRUE
    }
}

.nvim_plot_device <- function(...) {
    grDevices::pdf(file = NULL)
    dev <- grDevices::dev.cur()
    .nvim_plot_state$dev <- dev
    .nvim_plot_state$snapshot <- NULL
    .nvim_plot_state$new_plot <- FALSE
    .nvim_plot_state$file <- NULL
    grDevices::dev.control(displaylist = "enable")
    invisible(dev)
}

.nvim_plot_new_file <- function() {
    tmpdir <- Sys.getenv("RNVIM_TMPDIR", "")
    if (!nzchar(tmpdir)) return(NULL)
    # Keep the path as R.nvim sees it. Inside the container the workspace path
    # is a symlink to /home/rstudio/workspace; resolving it would give the
    # host Neovim a path that does not exist on its side.
    .nvim_plot_state$seq <- .nvim_plot_state$seq + 1L
    file.path(
        tmpdir,
        sprintf(
            "plot_%s_%d_%03d.png",
            Sys.getenv("RNVIM_ID", "0"),
            Sys.getpid(),
            .nvim_plot_state$seq
        )
    )
}

.nvim_plot_warn <- function(msg) {
    if (isTRUE(.nvim_plot_state$warned)) return(invisible(NULL))
    .nvim_plot_state$warned <- TRUE
    warning("R.nvim plot viewer: ", msg, call. = FALSE)
    invisible(NULL)
}

.nvim_plot_send <- function(path, new_plot) {
    msg <- paste0(
        "require('vmchq.rplot').show(",
        encodeString(path, quote = "'"),
        ", ",
        if (isTRUE(new_plot)) "true" else "false",
        ")"
    )
    tryCatch(
        .C(nvimcom:::nvimcom_msg_to_nvim, msg),
        error = function(e) NULL
    )
    invisible(NULL)
}

.nvim_plot_render <- function(p, new_plot) {
    if (isTRUE(new_plot) || is.null(.nvim_plot_state$file)) {
        .nvim_plot_state$file <- .nvim_plot_new_file()
    }
    path <- .nvim_plot_state$file
    if (is.null(path)) return(invisible(FALSE))
    if (!requireNamespace("ragg", quietly = TRUE)) {
        .nvim_plot_warn("install the 'ragg' R package to render plots")
        return(invisible(FALSE))
    }
    tmp <- paste0(path, ".tmp")
    dev_before <- grDevices::dev.cur()
    ok <- FALSE
    err <- NULL
    tryCatch({
        ragg::agg_png(tmp, width = 1200, height = 800, res = 150, background = "white")
        grDevices::replayPlot(p)
        ok <- TRUE
    }, error = function(e) {
        err <<- conditionMessage(e)
    })
    if (grDevices::dev.cur() != dev_before) {
        try(grDevices::dev.off(), silent = TRUE)
    }
    if (!ok) {
        unlink(tmp)
        .nvim_plot_warn(paste0("failed to render plot: ", err))
        return(invisible(FALSE))
    }
    unlink(path)
    if (!file.rename(tmp, path)) {
        unlink(tmp)
        .nvim_plot_warn("failed to save the plot image")
        return(invisible(FALSE))
    }
    .nvim_plot_send(path, new_plot)
    invisible(TRUE)
}

.nvim_plot_task <- function(expr, value, ok, visible) {
    dev <- grDevices::dev.cur()
    if (.nvim_plot_state$dev != 0L) {
        devices <- grDevices::dev.list()
        if (is.null(devices) || !(.nvim_plot_state$dev %in% devices)) {
            .nvim_plot_state$dev <- 0L
            .nvim_plot_state$snapshot <- NULL
            .nvim_plot_state$file <- NULL
        }
    }
    if (.nvim_plot_state$dev == 0L || dev != .nvim_plot_state$dev) return(TRUE)
    p <- tryCatch(grDevices::recordPlot(), error = function(e) NULL)
    if (is.null(p) || length(p) < 1L) return(TRUE)
    snapshot <- p[[1]]
    if (identical(snapshot, .nvim_plot_state$snapshot)) return(TRUE)
    new_plot <- isTRUE(.nvim_plot_state$new_plot) ||
        is.null(.nvim_plot_state$snapshot)
    .nvim_plot_state$snapshot <- snapshot
    .nvim_plot_state$new_plot <- FALSE
    .nvim_plot_render(p, new_plot)
    TRUE
}

if (requireNamespace("ragg", quietly = TRUE)) {
    options(device = .nvim_plot_device)
    setHook("plot.new", .nvim_plot_new_hook, action = "append")
    setHook("grid.newpage", .nvim_plot_new_hook, action = "append")
    if ("nvim_plot" %in% getTaskCallbackNames()) removeTaskCallback("nvim_plot")
    addTaskCallback(.nvim_plot_task, name = "nvim_plot")
} else {
    warning(
        "R.nvim plot viewer: install the 'ragg' R package to show plots in Neovim",
        call. = FALSE
    )
}
