-- VLC All Audio Tracks - simultaneous audio playback for local media
-- Copyright (C) 2026 VLC All Audio Tracks contributors
-- SPDX-License-Identifier: GPL-3.0-or-later
--
-- This program is free software: you can redistribute it and/or modify
-- it under the terms of the GNU General Public License as published by
-- the Free Software Foundation, either version 3 of the License, or
-- (at your option) any later version.
--
-- This program is distributed in the hope that it will be useful,
-- but WITHOUT ANY WARRANTY; without even the implied warranty of
-- MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
-- GNU General Public License for more details.
--
-- You should have received a copy of the GNU General Public License
-- along with this program. If not, see <https://www.gnu.org/licenses/>.

-- VLC 3.x desktop extension. Only the new playlist entry uses stream output.
function descriptor()
    return {
        title = "Play All Audio Tracks",
        version = "1.2.0",
        author = "All Audio Tracks",
        shortdesc = "Toggle simultaneous audio playback",
        description = "Play all embedded audio tracks together. Choose this command again to return to normal playback.",
        capabilities = { "input-listener", "playing-listener" }
    }
end

-- Qt sets the View menu checkmark from the lifetime of this extension.
local session

local function warn(message)
    vlc.msg.warn("[All Audio Tracks] " .. message)
    vlc.osd.message(message)
    vlc.deactivate()
end

local function play_all(source, uri, name, time, paused, video)
    -- A single display destination receives every audio stream and only
    -- the current video ES. Extra camera angles must not open extra windows.
    local select = "audio"
    if video and video >= 0 then select = select .. ",es=" .. video end
    local options = {
        "sout-all", 'sout=#duplicate{dst=display,select="' .. select .. '"}', "no-sout-spu"
    }
    if time > 0 then
        -- VLC time is in microseconds. start-time expects decimal seconds.
        local ms = math.floor(time / 1000)
        options[#options + 1] = string.format("start-time=%d.%03d", math.floor(ms / 1000), ms % 1000)
    end
    if paused then options[#options + 1] = "start-paused" end

    local title = "[All audio] " .. name
    local items = vlc.playlist.get("playlist").children or {}
    local count = vlc.playlist.enqueue({{path = uri, name = title, options = options}})
    if count ~= 1 then return warn("Could not add the all-audio entry.") end
    local updated = vlc.playlist.get("playlist").children or {}
    local added = updated[#updated]
    if not added or #updated ~= #items + 1 or added.path ~= uri or added.item:name() ~= title then
        return warn("The playlist changed. Select the all-audio entry manually.")
    end

    -- VLC 3 calculates the insertion index from IDs. Only use move when
    -- that index matches the real position, even in a reordered playlist.
    for i, entry in ipairs(items) do
        if entry.id == source and source - items[1].id == i - 1 and i < #items then
            vlc.playlist.move(added.id, source)
            break
        end
    end
    -- A direct jump can leave the old decoder holding Qt's video widget.
    -- Stop first. The playlist thread releases the widget before starting
    -- another item from the stopped state.
    session = { phase = "stopping", source = source, mixed = added.id, uri = uri }
    vlc.playlist.stop()
end

function activate()
    local input = vlc.object.input()
    local item = vlc.input.item()
    if not input or not item then return warn("Open a media file first.") end
    local uri = item:uri()
    if not uri or not uri:match("^file://") then
        return warn("Play All Audio Tracks needs a local file.")
    end
    local id = vlc.playlist.current()
    local entry = vlc.playlist.get(id)
    if not entry or entry.path ~= uri then
        return warn("Wait for the file to start playing, then try again.")
    end
    if (vlc.var.get(input, "sout") or "") ~= "" then
        return warn("Open the original file without streaming or conversion first.")
    end
    local video = vlc.var.get(input, "video-es")
    local name = item:name() or "Media"
    local time = vlc.var.get(input, "time") or 0
    local paused = vlc.playlist.status() == "paused"
    input, item = nil, nil
    collectgarbage("collect")
    play_all(id, uri, name, time, paused, video)
end

local function on_change()
    if not session then return end
    local id = vlc.playlist.current()
    if session.phase == "stopping" then
        if id >= 0 and id ~= session.source then return vlc.deactivate() end
        if vlc.playlist.status() ~= "stopped" or vlc.input.is_playing() then return end
        if not vlc.playlist.get(session.mixed) then return vlc.deactivate() end
        session.phase = "starting"
        vlc.playlist.gotoitem(session.mixed)
        return
    end

    -- Ignore the gap between requesting the new item and its first event.
    if session.phase == "starting" then
        if id == session.source or id < 0 then return end
        if id == session.mixed and not vlc.input.is_playing() then return end
        session.phase = "active"
    end
    if id ~= session.mixed or vlc.playlist.status() == "stopped" then
        session.phase = "leaving"
        vlc.deactivate()
    end
end

function input_changed() on_change() end
function playing_changed() on_change() end
function close() vlc.deactivate() end

-- When the user unchecks the item VLC calls deactivate() and then closes
-- this Lua state. No more input_changed callbacks can restore the position.
local function restore(s, input)
    local original = vlc.playlist.get(s.source)
    if not original or original.path ~= s.uri then
        vlc.osd.message("Original entry removed. Reopen the file for normal playback.")
        return
    end
    local time = vlc.var.get(input, "time") or 0
    local paused = vlc.playlist.status() == "paused"

    -- With start-paused VLC may not have published its first timestamp yet.
    if paused and time == 0 then
        time = math.floor((vlc.var.get(input, "start-time") or 0) * 1000000 + 0.5)
    end

    -- Let the new input dispose of the previous display. That way the
    -- playlist can create it before Qt processes the window release.
    vlc.var.set(input, "sout-keep", true)
    input = nil
    collectgarbage("collect")
    vlc.playlist.gotoitem(s.source)
    -- VLC 3 accepts seek and pause commands as soon as the input exists.
    -- Bound this wait on the extension thread even if the file disappears.
    local deadline = os.clock() + 0.35
    repeat
        local id = vlc.playlist.current()
        if id == s.source then
            local target = vlc.object.input()
            if target and vlc.playlist.current() == s.source then
                if time > 0 then vlc.var.set(target, "time", time) end
                if paused then vlc.var.set(target, "state", 3) end
                return
            end
        elseif id >= 0 and id ~= s.mixed then
            return
        end
    until os.clock() >= deadline
    vlc.msg.warn("[All Audio Tracks] Timed out restoring playback position.")
end

function deactivate()
    local s = session
    session = nil
    if not s then return end
    if s.phase ~= "leaving" and vlc.playlist.current() == s.mixed and
        vlc.playlist.status() ~= "stopped" and vlc.input.is_playing() then
        restore(s, vlc.object.input())
    end
    if vlc.playlist.current() ~= s.mixed or vlc.playlist.status() == "stopped" then
        vlc.playlist.delete(s.mixed)
    end
end
