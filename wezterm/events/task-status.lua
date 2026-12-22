local wezterm = require("wezterm")

local nf = wezterm.nerdfonts

local M = {}

local BACKGROUND = "rgba(0, 0, 0, 0.4)"
local ACCENT = "#fab387"
local TEXT = "#cdd6f4"

local MAX_SHOWN = 2
local MAX_WIDTH_ONE = 55
local MAX_WIDTH_MANY = 22

local function truncate(text, max_width)
   if wezterm.column_width(text) <= max_width then
      return text
   end
   if max_width <= 1 then
      return "…"
   end
   return wezterm.truncate_right(text, max_width - 1) .. "…"
end

local function normalize(text)
   if text == nil then
      return ""
   end
   return tostring(text):gsub("%s+", " ")
end

local function task_label(task)
   local description = normalize(task.description)
   local project = normalize(task.project)
   local label = description
   if project ~= "" then
      label = project .. ": " .. description
   end
   if label == "" then
      label = "(no description)"
   end
   return label
end

local function format_status(body, count, has_tasks)
   local items = {
      { Background = { Color = BACKGROUND } },
      { Foreground = { Color = ACCENT } },
      { Attribute = { Intensity = "Bold" } },
   }

   if not has_tasks then
      table.insert(items, { Text = " LAZY ah? " })
      table.insert(items, "ResetAttributes")
      return items
   end

   table.insert(items, { Text = " " .. nf.fa_tasks .. " " })
   table.insert(items, { Attribute = { Intensity = "Normal" } })
   table.insert(items, { Foreground = { Color = TEXT } })
   table.insert(items, { Text = body })

   if count > 1 then
      table.insert(items, { Foreground = { Color = ACCENT } })
      table.insert(items, { Text = " (" .. count .. " active)" })
   end

   table.insert(items, { Text = " " })
   table.insert(items, "ResetAttributes")
   return items
end

local function status_items(pane)
   -- Fish publishes one value per pane. Keep the latest value in a shared
   -- WezTerm global so switching to an idle tab doesn't show a stale task.
   local raw = wezterm.GLOBAL.taskwarrior_active
   if raw == nil then
      local vars = pane:get_user_vars()
      raw = vars and vars.taskwarrior_active
   end
   if not raw or raw == "" then
      return nil
   end

   local ok, tasks = pcall(wezterm.json_parse, raw)
   if not ok or type(tasks) ~= "table" then
      return nil
   end

   -- Taskwarrior's export is an array; tolerate a single-object payload too.
   if tasks.description ~= nil then
      tasks = { tasks }
   end

   local count = #tasks
   if count == 0 then
      return format_status("", 0, false)
   end

   table.sort(tasks, function(a, b)
      return tostring(a.start or "") > tostring(b.start or "")
   end)

   local labels = {}
   local max_width = count > 1 and MAX_WIDTH_MANY or MAX_WIDTH_ONE
   for i = 1, math.min(count, MAX_SHOWN) do
      table.insert(labels, truncate(task_label(tasks[i]), max_width))
   end

   return format_status(table.concat(labels, " · "), count, true)
end

M.setup = function()
   wezterm.on("user-var-changed", function(_window, _pane, name, value)
      if name == "taskwarrior_active" then
         wezterm.GLOBAL.taskwarrior_active = value
      end
   end)

   wezterm.on("update-status", function(window, pane)
      local items = status_items(pane)
      if items then
         window:set_right_status(wezterm.format(items))
      else
         window:set_right_status("")
      end
   end)
end

return M
