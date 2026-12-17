-- Load display layout managed by Caelestia Settings
pcall(require, "hypr-monitors")

-- Vietnamese input method (Fcitx5 + Bamboo)
hl.env("XMODIFIERS", "@im=fcitx")
hl.env("SDL_IM_MODULE", "fcitx")
hl.env("QT_IM_MODULES", "wayland;fcitx;ibus")

-- Performance tuning for Intel HD Graphics 5500 (Broadwell)
hl.config({
    render = {
        new_render_scheduling = true,
        direct_scanout = 1,
        cm_enabled = false,
        use_fp16 = 0,
    },
})

-- Snappier animations to reduce sustained compositing load
hl.animation({ leaf = "layersIn", enabled = true, speed = 3, bezier = "emphasizedDecel", style = "slide" })
hl.animation({ leaf = "layersOut", enabled = true, speed = 2.5, bezier = "emphasizedAccel", style = "slide" })
hl.animation({ leaf = "fadeLayers", enabled = true, speed = 3, bezier = "standard" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 3, bezier = "emphasizedDecel" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 2.5, bezier = "emphasizedAccel" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 3.5, bezier = "standard" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 3.5, bezier = "standard" })
hl.animation({ leaf = "fade", enabled = true, speed = 3.5, bezier = "standard" })
hl.animation({ leaf = "fadeDim", enabled = true, speed = 3.5, bezier = "standard" })
hl.animation({ leaf = "border", enabled = true, speed = 3, bezier = "standard" })

hl.on("hyprland.start", function()
    hl.exec_cmd("fcitx5 -d --replace")
end)
