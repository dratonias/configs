-- Window rules wiki https://wiki.hypr.land/Configuring/Basics/Window-Rules/

-- Generic floating position
hl.window_rule({ match = { float = true }, center = true, persistent_size = true })

-- Picture-in-Picture
hl.window_rule({
    match             = { title = "^([Pp]icture[-\\s]?[Ii]n[-\\s]?[Pp]icture)(.*)$" },
    float             = true,
    keep_aspect_ratio = true,
    size              = { "max(monitor_w, monitor_h)*0.25", "min(monitor_w, monitor_h)*0.25" },
    pin               = true,
})

-- Artemis/Moonlight only forward Super while keyboard capture is on, but capture
-- would normally disable Hyprland binds. Ignore that request so the passthru
-- submap alone decides whether binds reach the stream.
hl.window_rule({
    name                 = "artemis-keep-binds",
    match                = { class = "^(com\\.moonlight_stream\\.Moonlight|com\\.artemis_desktop\\.Artemis|[Aa]rtemis|[Mm]oonlight)$" },
    no_shortcuts_inhibit = true,
})

-- Gaming
local gamingApps = "^(steam_app.*|gamescope)$"
-- Battle.net runs as a Steam shortcut (class steam_app_default, content "game"),
-- so it matches the gaming rules; only the games it spawns belong on G.
local bn = "^(Battle.net.*)$"

hl.window_rule({ match = { content = "game", initial_title = "negative:" .. bn }, workspace = GAMING_WORKSPACE, immediate = true })
hl.window_rule({ match = { xdg_tag = "^(.*game.*)$" }, workspace = GAMING_WORKSPACE, fullscreen_state = 2, content = "game", sync_fullscreen = true, immediate = true })
hl.window_rule({ match = { class = gamingApps, initial_title = "negative:" .. bn }, workspace = GAMING_WORKSPACE, immediate = true })
hl.window_rule({ match = { class = "^(steam)$", title = "^(Friends List)$" }, float = true })
hl.window_rule({ match = { class = "^(steam)$", title = "^(Launching\\.{3})$" }, float = true, center = true, workspace = GAMING_WORKSPACE })
hl.window_rule({
    match = {
        class         = gamingApps,
        title         = "^(.+)$",
        initial_title = "negative:^(.*\\\\home\\\\.*)$",
    },
    content          = "game",
    decorate         = false,
    fullscreen_state = 2,
    size             = { "monitor_w", "monitor_h" },
    sync_fullscreen  = true,
})
hl.window_rule({
    match = {
        class         = "^(steam_app.*)$",
        initial_title = "^$",
    },
    center           = true,
    float            = true,
    fullscreen       = false,
    fullscreen_state = 0,
    workspace        = GAMING_WORKSPACE,
})

-- Battle.net launcher: excluded from G by the two workspace rules above; this
-- only undoes the immersive gaming treatment (fullscreen_state 2, borderless,
-- monitor-size) meant for actual games.
hl.window_rule({
    match = { initial_title = bn },
    decorate         = true,
    fullscreen_state = 0,
    sync_fullscreen  = false,
    immediate        = true,
})

-- Apps
hl.window_rule({ match = { class = "^(.*\\.exe)$", float = true }, monitor = PRIMARY_MONITOR, center = true, fullscreen_state = 0 })
hl.window_rule({ match = { class = "^(.*[Ll]auncher.*)$" }, float = true, monitor = PRIMARY_MONITOR })
hl.window_rule({ match = { class = "^(vesktop)$" }, monitor = PRIMARY_MONITOR })

-- Discord: Electron forks its window process, so exec-rule/workspace placement
-- from autostart never sticks. A map-time class rule reliably lands it on ws 7.
hl.window_rule({ match = { class = "^(discord)$" }, workspace = "7 silent" })

-- Zoom: XWayland (class "zoom"). Besides the main window it opens a crowd of
-- transparent helper surfaces - audio device chooser, sharing toolbar/preview,
-- notification toasts. Tiling those leaves oversized empty rectangles, and
-- compositor blur/shadows fill their see-through margins, so the helpers
-- float and floats get no decoration at all. The main "Zoom Workplace" window
-- floats top-right via hyprrules (generated/windowrules.lua).
local zoom = "^(zoom)$"

hl.window_rule({ name = "zoom-helper-windows", match = { class = zoom }, float = true, no_blur = true, no_shadow = true })

-- Screen sharing: the share/annotate toolbar (as_toolbar), the green share
-- frame (cpt_frame_xcb_window) and the floating video thumbnail. Zoom tracks
-- where it put them and re-spawns them when the compositor moves, centers or
-- focuses them, so leave their position alone and keep them off focus.
local zoomShare = "^(as_toolbar|annotate_toolbar|cpt_frame_xcb_window|zoom_linux_float_video_window)$"
hl.window_rule({ name = "zoom-share-surfaces", match = { title = zoomShare }, float = true, pin = true, center = false, no_initial_focus = true, border_size = 0, no_shadow = true, no_anim = true })
hl.window_rule({ name = "zoom-share-frame", match = { title = "^(cpt_frame_xcb_window)$" }, no_focus = true })

-- Zoom's popups get unmapped the moment they lose focus, so they vanish right
-- under the cursor when you move the mouse towards them.
for _, popup in ipairs({ "menu window", "confirm window" }) do
    hl.window_rule({ match = { class = zoom, title = "^(" .. popup .. ")$" }, stay_focused = true })
end

-- Pre-meeting audio/video preview opens at 638x152 despite its 638x510 size
-- hints, which clips the mic/camera/speaker controls.
hl.window_rule({
    match    = { class = zoom, title = "^.+'s Zoom Meeting$" },
    float    = true,
    size     = { "638", "510" },
    min_size = { 638, 510 },
    center   = true,
})

-- Zoom draws its own frames: borders and rounding would outline the transparent
-- surface instead of the visible content, and animations stutter the video.
hl.window_rule({ name = "zoom-floating-decoration", match = { class = zoom, float = true }, border_size = 0, rounding = 0, no_anim = true })

-- Opacity Overrides
local terminals = "^(kitty|ghostty|[Kk]onsole|Alacritty|gnome-terminal|xfce[0-9]?-terminal)$"

hl.window_rule({ match = { class = "^(firefox|zen)$" }, opacity = "1.0 override" })
hl.window_rule({ match = { class = terminals }, opacity = "1.0 override" }) -- Override opacity in favor of terminal settings for opacity. If your terminal doesn't support transparency, you can remove this rule.
hl.window_rule({ match = { class = "^(mpv|org.kde.haruna|.*plex.*|org\\.kde\\.gwenview|.*vlc.*)$" }, opacity = "1.0 override" })

-- Float Utility Windows
local floatApps = {
    { class = "^(kvantummanager|qt[56]ct|nwg-look)$" },
    { class = "^(org.pulseaudio.pavucontrol|blueman-manager|nm-applet|nm-connection-editor)$" },
    { title = "^(Winetricks.*|Protontricks.*)$" },
}
for _, m in ipairs(floatApps) do hl.window_rule({ match = m, float = true }) end

-- Float Common Modals
local modalMatches = {
    { title = "^(Open|Authentication Required|Add Folder to Workspace|Choose Files|Save As|Confirm to replace files|File Operation Progress)$" },
    { initial_title = "^(Open File)$" },
    { class = "^([Xx]dg-desktop-portal-gtk)$" },
    { title = "^(File Upload|Choose wallpaper|Library)(.*)$" },
    { class = "^(.*dialog.*)$" },
    { title = "^(.*dialog.*)$" },
    { class = "^(hyprland-share-picker)$"},
}
for _, m in ipairs(modalMatches) do hl.window_rule({ match = m, float = true }) end

-- Fix some dragging issues with XWayland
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

-- Unity editor: XWayland. The class is "Unity", or unityhub-unity-editor-<version>
-- (either case) when started from the Hub, so every Unity rule uses this class.
-- Based on nnra6864/HyprlandUnityFix.
local unity = "^([Uu]nity|[Uu]nityhub-unity-editor.*)$"

-- Unity places its own dropdowns/menus: drop the generic center-on-float rule.
hl.window_rule({ name = "unity-no-center", match = { class = unity, float = true }, center = false })

-- New popups accept input right away instead of closing on the first click.
hl.window_rule({ name = "unity-allows-input", match = { class = unity }, allows_input = true })

-- Tooltips have no title and shouldn't steal focus.
hl.window_rule({
    name  = "unity-tooltips",
    match = { class = unity, initial_title = "^(UnityTooltipWindow)$" },
    allows_input = false, no_focus = true, no_initial_focus = true, focus_on_activate = false,
})

-- Selectors/pickers open at the cursor instead of wherever XWayland drops them.
local unitySelectors = table.concat({
    "Select.*", "Color", "HDR Color", "(HDR )?Gradient Editor.*", "Curve.*", "Save Layout", "Tile Palette",
    "UnityEditor\\.AddComponent\\.AddComponentWindow", "UnityEditor\\.IMGUI\\.Controls\\.AdvancedDropdownWindow",
    "UnityEditor\\.Rendering\\.FilterWindow.*", "UnityEditor\\.IconSelector", "UnityEditor\\.Searcher\\.SearcherWindow",
    "UnityEditor\\.VFX\\.UI\\.VFXFilterWindow", "UnityEditorInternal\\.AddCurvesPopup",
    "UnityEngine\\.InputSystem\\.Editor\\.AdvancedDropdownWindow",
    "UnityEditor\\.PackageManager\\.UI\\.Internal\\.DropdownContainer",
}, "|")
hl.window_rule({
    name  = "unity-selectors",
    match = { class = unity, title = "^(" .. unitySelectors .. ")$" },
    move  = { "cursor_x-(window_w*0.5)", "cursor_y-(window_h*0.5)" },
})

-- Recompiling (e.g. after a save from Neovim) pops up a floating progress bar
-- titled like the binary, which grabs focus away from the editor you're typing
-- in. The main window also maps with that title but is tiled and renamed later,
-- so float = true keeps it out of this rule.
local unityPopup = "^(unityhub-unity-editor.*)$"
hl.window_rule({ name = "unity-progress-popup", match = { class = unity, title = unityPopup, float = true }, no_focus = true })

-- Park the progress bar in the top-right corner, out of the way of the code.
-- A move rule doesn't stick: Unity re-centers the popup itself right after it
-- maps, so it's moved from the open event and again once Unity has had its go.
-- Dropdowns can map with the same title, so only a window Unity put at the
-- monitor center counts as the progress bar; a menu at the cursor is left alone.
local function park_unity_popup(window)
    if not window.floating or not window.class:lower():match("^unityhub%-unity%-editor")
        or not window.title:match("^unityhub%-unity%-editor") then return end

    local function park()
        local monitor = window.monitor
        if not window.mapped or not monitor then return end
        -- monitor.width is in physical pixels, layout coordinates are logical
        local mw, mh = monitor.width / monitor.scale, monitor.height / monitor.scale
        local cx = window.at.x + window.size.x / 2 - monitor.x
        local cy = window.at.y + window.size.y / 2 - monitor.y
        if math.abs(cx - mw / 2) > 32 or math.abs(cy - mh / 2) > 32 then return end
        local x = monitor.x + mw - window.size.x - 8
        hl.dispatch(hl.dsp.window.move({ x = math.floor(x), y = monitor.y + 8, window = "address:" .. window.address }))
    end

    park()
    for _, delay in ipairs({ 50, 200 }) do
        hl.timer(park, { timeout = delay, type = "oneshot" })
    end
end
hl.on("window.open", park_unity_popup)
