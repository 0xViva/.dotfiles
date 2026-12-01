
hl.window_rule({
    name  = "fix-xwayland-drags",
    match = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },
    no_focus = true,
})

hl.window_rule({
    name  = "zen-pip",
    match = { class = "zen-browser", title = "Picture-in-Picture" },
    float = true,
    pin   = true,
})

hl.window_rule({
    name   = "float-file-dialogs",
    match  = { title = "^(Open|Save|Select|Export) File" },
    float  = true,
    center = true,
})

hl.window_rule({
    name       = "cs2-on-dp2",
    match      = { class = "^(cs2|steam_app_730)$" },
    monitor    = "DP-2",
    fullscreen = true,
})

hl.workspace_rule({ workspace = "2", monitor = "DP-2", default = true, persistent = true })

-- A workspace can be bound to only one monitor, so workspace 1 follows DP-1
-- when docked and the laptop panel otherwise. Rebind when outputs change.
local function bind_workspace_1()
    local outputs = {}
    for _, output in ipairs(hl.get_monitors()) do
        outputs[output.name] = true
    end

    for _, output in ipairs({ "DP-1", "eDP-1" }) do
        if outputs[output] then
            hl.workspace_rule({ workspace = "1", monitor = output, default = true, persistent = true })
            return
        end
    end
end

bind_workspace_1()
hl.on("monitor.added", bind_workspace_1)
hl.on("monitor.removed", bind_workspace_1)

hl.on("workspace.created", function(ws)
    if ws.addressable_name == "special:scratchpad" and ws.is_empty then
        hl.exec_cmd(terminal, { workspace = "special:scratchpad" })
    end
end)

hl.layer_rule({
    name  = "noctalia",
    match = { namespace = "^noctalia-(bar-.+|notification|dock|panel|attached-panel|osd|window-switcher)$" },
    no_anim      = true,
    ignore_alpha = 0.5,
    blur         = true,
    blur_popups  = true,
})

hl.window_rule({
    name  = "noctalia-settings",
    match = { class = "dev.noctalia.Noctalia" },
    float = true,
    size  = { 1080, 920 },
})