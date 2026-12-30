-- Personal keybinding overrides, loaded after Omarchy's defaults.

-- Navigate windows with Vim keys.
o.bind("SUPER + H", "Focus on left window", hl.dsp.focus({ direction = "l" }))

hl.unbind("SUPER + J") -- Was: Toggle window split.
o.bind("SUPER + J", "Focus on below window", hl.dsp.focus({ direction = "d" }))

hl.unbind("SUPER + K") -- Was: Keybindings.
o.bind("SUPER + K", "Focus on above window", hl.dsp.focus({ direction = "u" }))

hl.unbind("SUPER + L") -- Was: Toggle workspace layout.
o.bind("SUPER + L", "Focus on right window", hl.dsp.focus({ direction = "r" }))

-- Move windows with Shift plus the same Vim keys.
o.bind("SUPER + SHIFT + H", "Swap window to the left", hl.dsp.window.swap({ direction = "l" }))
o.bind("SUPER + SHIFT + J", "Swap window down", hl.dsp.window.swap({ direction = "d" }))
o.bind("SUPER + SHIFT + K", "Swap window up", hl.dsp.window.swap({ direction = "u" }))
o.bind("SUPER + SHIFT + L", "Swap window to the right", hl.dsp.window.swap({ direction = "r" }))

-- Super+Alt+S sends the active window to the scratchpad (Omarchy default).
-- Super+Shift+S brings a window from the scratchpad back to this workspace
-- (it used to be Google Maps before Omarchy moved it).
hl.unbind("SUPER + SHIFT + S") -- Was: Google Maps.
o.bind("SUPER + SHIFT + S", "Move window out of scratchpad", function()
  local window = hl.get_active_window()
  if not window or not window.workspace or window.workspace.name ~= "special:scratchpad" then
    return
  end
  local monitor = window.monitor or hl.get_active_monitor()
  local target = monitor and monitor.active_workspace
  if not target then
    return
  end
  hl.dispatch(hl.dsp.window.move({ workspace = tostring(target.id), follow = true, window = "address:" .. window.address }))
end)

-- Dictation: Omarchy's keys clash with the menus below, so toggle it on Super+D
-- and push-to-talk on F24, which the K2 HE sends from Fn+M (same key for Hex
-- on Windows).
hl.unbind("ALT + SPACE") -- Was: Toggle dictation.
hl.unbind("ALT + Alt_R") -- Was: Push-to-talk dictation.
if o.dictation_installed() then
  o.bind("SUPER + D", "Toggle dictation", "omarchy-dictation toggle")
  o.bind_hold("F24", "Start dictation (push-to-talk)", "omarchy-dictation start", "Stop dictation (push-to-talk)", "omarchy-dictation stop", { ignore_mods = true })
end

-- Super+Space is awkward on the custom keyboard; move the menus to Alt+Space.
-- Alt+Space is omacast (typecraft.omacast, installed by .chezmoiscripts), and
-- the built-in apps menu stays on Super+Space as a fallback.
hl.unbind("SUPER + SPACE") -- Was: Omarchy menu.
o.bind("ALT + SPACE", "omacast launcher", hl.dsp.global("omacast:toggle"), { submap_universal = true })
o.bind("SUPER + SPACE", "Apps menu", "omarchy-menu toggle apps")
-- Switchblade (on trial, next to omacast). Its daemon starts hidden from
-- autostart.lua; toggling calls the binary, which talks to the running panel.
o.bind("SUPER + ALT + P", "Switchblade", "switchblade")
-- omacast switches to this submap while open, so Super+J/K move through its
-- results instead of focusing windows.
hl.define_submap("omacast", function()
  hl.bind("SUPER + F24", hl.dsp.no_op()) -- a submap needs one bind to exist
end)
o.bind("ALT + SHIFT + SPACE", "Omarchy menu", "omarchy-menu toggle root")

-- Advantage360 Fn layer: this XKB map exposes its F13/F14 HID events under
-- the standard evdev multimedia symbols below.
o.bind("XF86Tools", "Brightness up (Advantage360)", "omarchy brightness display +5%", { locked = true, repeating = true })
o.bind("XF86Launch5", "Brightness down (Advantage360)", "omarchy brightness display 5%-", { locked = true, repeating = true })

-- Too easy to hit by accident; it rescales the monitor and rewrites monitors.lua.
hl.unbind("SUPER + SLASH") -- Was: Monitor scaling up.
