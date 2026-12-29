-- Fallback rule: any monitor without an explicit rule uses its preferred mode,
-- is placed automatically, and picks its scale from the monitor's pixel density.
hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = "auto",
})
