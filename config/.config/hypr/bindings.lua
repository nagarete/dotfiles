-- Personal keybinding overrides.
-- The Omarchy defaults already provide the standard app/webapp bindings
-- (Terminal, Browser, Editor, Music, web apps, ...), so only genuine overrides
-- and additions are listed here. Re-declaring a default binding would register
-- it twice and fire both.

-- Session management
o.bind("SUPER + SHIFT + Q", "Log out", hl.dsp.exit())

-- Overwrite the launcher on SUPER + SPACE with vicinae toggle
hl.unbind("SUPER + SPACE")
o.bind("SUPER + SPACE", "Vicinae toggle", "vicinae toggle")
hl.unbind("SUPER + ALT+SPACE")
o.bind("SUPER + ALT + SPACE", "Omarchy menu", "omarchy-menu toggle")

-- Move focus with SUPER + vi-mode keys
hl.unbind("SUPER + K")
hl.unbind("SUPER + J")
hl.unbind("SUPER + L")
o.bind("SUPER + h", "Move focus left", hl.dsp.focus({ direction = "l" }))
o.bind("SUPER + l", "Move focus right", hl.dsp.focus({ direction = "r" }))
-- Full-screen scrolling: a scrolling workspace whose columns are all full width,
-- so one window fills the screen and the others slide in. Toggled with ALT + M.
-- Workspace ids in this mode (resets on config reload).
local full_scroll = {}

local function on_full_scroll()
  local ws = hl.get_active_workspace()
  return ws ~= nil and full_scroll[ws.id] == true and ws.tiled_layout == "scrolling"
end

-- New windows open at the normal scrolling width, so widen them once they land.
local function widen(window)
  local id = window and window.workspace and window.workspace.id
  if id and full_scroll[id] then
    hl.timer(function()
      hl.dispatch(hl.dsp.layout("colresize all 1.0"))
    end, { type = "oneshot", timeout = 1 })
  end
end
hl.on("window.open", widen)
hl.on("window.move_to_workspace", widen)

-- In full-screen scrolling J/K slide to the next/previous window; elsewhere they move focus.
o.bind("SUPER + k", "Move focus up / previous window (full scroll)", function()
  hl.dispatch(hl.dsp.focus({ direction = on_full_scroll() and "l" or "u" }))
end)
o.bind("SUPER + j", "Move focus down / next window (full scroll)", function()
  hl.dispatch(hl.dsp.focus({ direction = on_full_scroll() and "r" or "d" }))
end)

-- ALT replacements for the focus keys taken over by SUPER + vi-mode
o.bind("ALT + K", "Show key bindings", "omarchy-menu-keybindings")
o.bind("ALT + J", "Toggle window split", hl.dsp.layout("togglesplit"))
o.bind("ALT + L", "Toggle workspace layout", "omarchy-hyprland-workspace-layout-toggle")

-- Same notification as ALT + L: it shares that toggle's state file, so the two
-- replace one notification instead of stacking. Also refreshes the bar's layout.
local function notify_layout(message)
  hl.dispatch(hl.dsp.exec_cmd([==[bash -c '
    state="${XDG_STATE_HOME:-$HOME/.local/state}/omarchy/workspace-layout-notification"
    [[ -r $state ]] && read -r last <"$state"
    if id=$(omarchy-notification-send -p -r "${last:-0}" -g 󱂬 "$1") && [[ $id =~ ^[0-9]+$ ]]; then
      mkdir -p "$(dirname "$state")" && printf "%s\n" "$id" >"$state"
    fi
    omarchy-shell -q omarchy.workspaces refresh
  ' _ "]==] .. message .. [==["]==]))
end

-- Full-screen scrolling on the current workspace. Press again to go back to tiling.
o.bind("ALT + M", "Toggle full-screen scrolling", function()
  local ws = hl.get_active_workspace()
  if ws == nil or ws.id < 1 then return end
  if on_full_scroll() then
    full_scroll[ws.id] = nil
    o.workspace_mode({ workspace = tostring(ws.id), mode = "dwindle" })
    notify_layout("Workspace layout set to tiling")
  else
    full_scroll[ws.id] = true
    o.workspace_mode({ workspace = tostring(ws.id), mode = "scrolling" })
    hl.timer(function()
      hl.dispatch(hl.dsp.layout("colresize all 1.0"))
    end, { type = "oneshot", timeout = 1 })
    notify_layout("Workspace layout set to full-screen scrolling")
  end
end)

-- Swap active window with the one next to it using SUPER + SHIFT + vi-mode keys
o.bind("SUPER + SHIFT + h", "Swap window to the left", hl.dsp.window.swap({ direction = "l" }))
o.bind("SUPER + SHIFT + l", "Swap window to the right", hl.dsp.window.swap({ direction = "r" }))
o.bind("SUPER + SHIFT + k", "Swap window up", hl.dsp.window.swap({ direction = "u" }))
o.bind("SUPER + SHIFT + j", "Swap window down", hl.dsp.window.swap({ direction = "d" }))

-- Replace the default Omawrite binding on SUPER + SHIFT + W with Typora
hl.unbind("SUPER + SHIFT + W")
o.bind("SUPER + SHIFT + W", "Typora", { launch = "typora --enable-wayland-ime" })

-- Use Omasnap for capture and annotation.
-- PRINT was already bound to Screenshot by the Omarchy defaults.
hl.unbind("PRINT")
o.bind("PRINT", "Screenshot", "/usr/bin/omasnap")

-- Hex Linux shortcuts, delivered through the GlobalShortcuts portal.
-- Hyprland assigns the keys; the shortcut shown in Hex's settings is only a hint.
-- Dictation is on F8, not Alt+Space: a bare Alt release opens T3's (Electron) menu bar.
-- Keep cancel unassigned so Escape remains available to applications.
o.bind("F8", "Hex dictation", hl.dsp.global("anomaly.hex:dictation"))
o.bind("CTRL + ALT + V", "Hex paste last dictation", hl.dsp.global("anomaly.hex:paste-last"))
o.bind("F9", "Hex Annotate", hl.dsp.global("anomaly.hex:capture"))

-- t3code
hl.bind("CTRL + SHIFT + 2", hl.dsp.global("com.t3tools.T3Code:capture-window"))

-- Local Folio build with Ctrl+click selection (omacom/folio PR #251).
-- Remove these two lines to go back to the packaged Folio.
o.rebind("SUPER + SHIFT + F", "File manager", "setsid uwsm-app -- " .. os.getenv("HOME") .. "/.local/bin/folio")
o.rebind("SUPER + ALT + SHIFT + F", "File manager (cwd)", "setsid uwsm-app -- " .. os.getenv("HOME") .. "/.local/bin/folio \"$(omarchy-cmd-terminal-cwd)\"")

-- Poco (broken-screen phone): pick an app to open on the Android Mirror window
o.bind("SUPER + ALT + P", "Poco app picker", "/home/nagarete-arch-5/.local/bin/poco-app")
o.bind("SUPER + ALT + R", "Poco recent apps", "/home/nagarete-arch-5/.local/bin/poco-recents")
