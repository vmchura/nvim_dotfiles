# Show the active Taskwarrior task in WezTerm's right status bar.
# Copy this file to ~/.config/fish/conf.d/ (local Arch and WSL Arch).
# The rendering side lives in wezterm/events/task-status.lua.

if status is-interactive
    function __taskwarrior_wezterm_status --on-event fish_prompt
        type -q task; or return
        type -q base64; or return

        set -l json (task +ACTIVE status:pending export 2>/dev/null | string collect)
        test -n "$json"; or return

        set -l encoded (printf '%s' "$json" | base64 -w 0)
        test -n "$encoded"; or return

        printf '\033]1337;SetUserVar=taskwarrior_active=%s\007' "$encoded"
    end
end
