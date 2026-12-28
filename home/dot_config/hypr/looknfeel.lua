-- Personal appearance overrides, loaded after Omarchy's defaults.

hl.config({
  general = {
    -- Stop directional focus at window edges instead of wrapping around.
    no_focus_fallback = true,
  },

  decoration = {
    active_opacity = 1.0,
    inactive_opacity = 1.0,
    fullscreen_opacity = 1.0,

    -- Blur lives at the end of hyprland.lua so Omarchy toggles cannot override it.
  },
})

-- Keep workspace transitions quick while retaining the smooth window-movement curve.
hl.animation({ leaf = "workspaces", enabled = true, speed = 2, bezier = "easeOutQuint", style = "slide" })

-- Show the scratchpad with a short vertical slide and fade instead of a full slide up.
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 3, bezier = "easeOutQuint", style = "slidefadevert 30%" })

-- Keep every window opaque, overriding Omarchy's default transparent-window rules.
o.window(".*", { opacity = "1.0 override 1.0 override 1.0 override" })
