--[[
    Linux UI Scaling Fix

    At startup the game switches its 640x480 window to fullscreen and
    immediately reads the window size. On Linux that size only updates once
    the game processes window events, which it hasn't done yet, so for the
    whole loading screen the game believes the screen is 640x480. This
    happens on X11 and Wayland alike, under any window manager. With Font
    Size set to "Scale with window height", the fonts and
    every Lua UI that measures them are built for that height. On the first
    frame of the main menu the game picks up the real size (2560x1440, say)
    but never rebuilds the UI, so it stays small until something reloads Lua:
    toggling a mod, or applying a video setting.

    This mod watches the main menu for a short while after each Lua load. Once
    the screen size has settled, if it calls for a different font size than
    the UI was built with, the mod asks the game for that same Lua reload.
]]

local MOD_ID = "LinuxUIScalingFix"
local RELOAD_REASON = MOD_ID

-- The screen size must hold this long before acting on it.
local SETTLE_MS = 500
-- Stop watching this long after the main menu starts ticking.
local WATCH_MS = 30000

local core = getCore()

-- This file runs right after the game loads its fonts, so these are the
-- values the UI is being built with.
local builtWidth = core:getScreenWidth()
local builtHeight = core:getScreenHeight()
local builtFontSize = core:getOptionFontSizeReal()

local watching = true
local reloadedByUs = false
local firstTickMs = nil
local stableSinceMs = nil
local lastWidth = nil
local lastHeight = nil

local function log(message)
    print("[" .. MOD_ID .. "] " .. message)
end

local function onFETick()
    if not watching then return end

    local now = getTimestampMs()
    local width = core:getScreenWidth()
    local height = core:getScreenHeight()

    if not firstTickMs then
        firstTickMs = now
    end

    if width ~= lastWidth or height ~= lastHeight then
        lastWidth = width
        lastHeight = height
        stableSinceMs = now
        return
    end

    if now - stableSinceMs < SETTLE_MS then return end

    local wantedFontSize = core:getOptionFontSizeReal()
    if wantedFontSize ~= builtFontSize then
        watching = false
        if reloadedByUs then
            -- Our own reload didn't fix it; don't loop.
            log("UI still built for the wrong size after reloading; not reloading again.")
            return
        end
        log("UI was built for " .. builtWidth .. "x" .. builtHeight
            .. " (font size " .. builtFontSize .. ") but the screen is "
            .. width .. "x" .. height .. " (font size " .. wantedFontSize
            .. "). Reloading Lua to rebuild the UI.")
        core:DelayResetLua("default", RELOAD_REASON)
        return
    end

    if now - firstTickMs >= WATCH_MS then
        watching = false
    end
end

-- Fires after a Lua reload, in the freshly loaded copy of this file.
local function onResetLua(reason)
    if reason == RELOAD_REASON then
        reloadedByUs = true
    end
end

-- OnFETick only fires on the main menu, never in game.
Events.OnFETick.Add(onFETick)
Events.OnResetLua.Add(onResetLua)
