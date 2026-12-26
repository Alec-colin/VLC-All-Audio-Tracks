-- SPDX-License-Identifier: GPL-3.0-or-later
-- Run as a VLC Lua interface. Supply the callbacks normally driven by Qt.
local active = false
vlc.deactivate = function()
    assert(active, "deactivation requested twice")
    active = false
    deactivate()
end

local function wait(ms)
    collectgarbage("collect")
    vlc.misc.mwait(vlc.misc.mdate() + ms * 1000)
end

local function enable()
    assert(not active)
    dofile("../all-audio-toggle.lua")
    assert(descriptor().title == "Play All Audio Tracks")
    for _, capability in ipairs(descriptor().capabilities) do
        assert(capability ~= "trigger" and capability ~= "menu", "expected a checkable command")
    end
    active = true
    activate()
    for attempt = 1, 45 do
        wait(25)
        input_changed()
        playing_changed()
        assert(active, "checkmark cleared during playback")
    end
end

local function get(name)
    return vlc.var.get(vlc.object.input(), name)
end

local function check(paused)
    local original = vlc.playlist.current()
    local before = vlc.playlist.get("playlist").children
    local uri = vlc.input.item():uri()
    local state = paused and "paused" or "playing"
    local start = get("time")
    local video = get("video-es")
    assert(start > 0 and get("sout") == "", "expected ordinary playback")
    enable()
    local mixed = vlc.playlist.current()
    assert(mixed ~= original and vlc.input.item():uri() == uri, "wrong file")
    assert(get("sout") == '#duplicate{dst=display,select="audio,es=' .. video .. '"}' and get("sout-all"), "wrong stream selection")
    assert(vlc.playlist.status() == state, "wrong playback state in all-audio mode")
    assert(math.abs(get("start-time") * 1000000 - start) < 400000, "incorrect start time")
    local position = math.max(start, get("time"))
    collectgarbage("collect")
    vlc.deactivate()
    wait(1100)
    assert(not active, "still checked after manual toggle")
    assert(vlc.playlist.current() == original and get("sout") == "", "did not restore input")
    assert(vlc.playlist.status() == state, "wrong playback state after restoring")
    if paused then
        -- An input paused at startup can report time zero until it plays.
        vlc.playlist.pause()
        wait(500)
    end
    local resumed = get("time")
    assert(resumed >= position - 400000 and resumed <= position + 1900000,
        "lost position: expected " .. position .. ", resumed at " .. resumed)
    local after = vlc.playlist.get("playlist").children
    assert(#after == #before, "extra playlist entries")
    for i, v in ipairs(before) do assert(after[i].id == v.id, "playlist order changed") end
end

local function run()
    wait(1200)
    check(false)
    vlc.playlist.pause()
    wait(300)
    check(true)
    local original = vlc.playlist.current()
    local before = vlc.playlist.get("playlist").children
    enable()
    vlc.playlist.next()
    wait(600)
    input_changed()
    wait(250)
    assert(not active and vlc.playlist.current() == before[2].id, "stale tick or interrupted next item")
    assert(#vlc.playlist.get("playlist").children == #before, "mixed entry left behind")
    vlc.playlist.gotoitem(original)
    wait(650)
    enable()
    vlc.playlist.stop()
    wait(550)
    input_changed()
    assert(not active and vlc.playlist.status() == "stopped", "stale tick or unwanted restart after stop")
    assert(#vlc.playlist.get("playlist").children == #before, "extra entry on stop")
end

local ok, err = pcall(run)
if ok then vlc.msg.info("ALL_AUDIO_PASS") else vlc.msg.err("ALL_AUDIO_FAIL " .. tostring(err)) end
collectgarbage("collect")
vlc.misc.quit()
