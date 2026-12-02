-- @description Pitch Guide - Open the selected track's input FX
local R = reaper
local dir = debug.getinfo(1, "S").source:match("^@(.+[/\\])")
dofile(dir .. "Pitch Guide bridge.lua")
local Guide = dofile(dir .. "Pitch Guide chart.lua")
local track = R.GetSelectedTrack(0, 0)
if not track then return end

local fx, message = Guide.insert(track)
if fx then
  R.TrackFX_Show(track, fx, 3)
else
  R.MB(message, "Pitch Guide", 0)
end
