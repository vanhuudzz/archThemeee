-- Performance tuning for Intel HD Graphics 5500 (Broadwell)
return {
    -- Disable heavy multi-pass blur & shadows on integrated GPU
    blurEnabled = false,
    blurPopups = false,
    blurInputMethods = false,
    shadowEnabled = false,

    -- Keep windows opaque by default to avoid per-frame alpha compositing
    windowOpacity = 1.0,
}
