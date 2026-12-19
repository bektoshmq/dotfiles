-- Personal monitor profiles, loaded after Omarchy's defaults.

-- LG UltraGear+ 27-inch 5K. Match by EDID description so the profile follows
-- the display across ports; 2x gives a Retina-style 2560x1440 logical desktop.
hl.monitor({
  output = "desc:LG Electronics LG ULTRAGEAR+ 605NTGYM7223",
  mode = "5120x2880@165.06",
  position = "auto",
  scale = 2,
})

-- HCS PXG27QX (EDID serial 0000000000001). Match by description so the
-- profile follows the display across ports.
hl.monitor({
  output = "desc:HCS PXG27QX 0000000000001",
  mode = "2560x1440@240",
  position = "auto",
  scale = 1.1,
})

-- Any monitor without a dedicated profile uses its preferred mode and scale.
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })

-- Keep workspace numbers when the only monitor drops out. The LG often
-- disconnects when it wakes from sleep, and Hyprland parks everything on a
-- virtual "FALLBACK" output meanwhile. Omarchy's per-monitor workspaces treat
-- that as a real monitor: they renumber 1-6 into its block (11-16), and when
-- the LG comes back Hyprland has already given it a fresh empty workspace 1,
-- so the restore can't reuse the old numbers and shifts every workspace up one.
-- Skip the reconcile while FALLBACK is the only output; the one that runs when
-- the real monitor comes back moves everything home under the same numbers.
-- Temporary: remove once omacom/omarchy#16328 is fixed. The post-update hook
-- upstream-fix-check sends a notification when it ships (docs/known-issues.md).
if o.workspaces and not o.workspaces.fallback_guarded then
  local reconcile = o.workspaces.reconcile
  o.workspaces.reconcile = function(added, gone)
    if added == "FALLBACK" then
      return
    end
    for _, monitor in ipairs(hl.get_monitors()) do
      if monitor.name ~= "FALLBACK" and monitor.name ~= gone then
        return reconcile(added, gone)
      end
    end
  end
  o.workspaces.fallback_guarded = true
end
