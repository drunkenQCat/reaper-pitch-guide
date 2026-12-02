-- Keeps each Pitch Guide instance connected to its selected MIDI items, including on muted tracks.
local R = reaper
local section = "CityBluePitchGuide"
if R.GetExtState(section, "Bridge") == "running" then return end

local dir = debug.getinfo(1, "S").source:match("^@(.+[/\\])")
local Guide = dofile(dir .. "Pitch Guide chart.lua")
local projects, used_links, used_catalogs = {}, {}, {}
local next_tick = 0
local empty = {}

-- Each project shares one catalog. Each FX slot owns its chart and selection mailbox.
local catalog_start, catalog_size, label_size = 64 * Guide.slot_size, 65536, 128
local name_offset = 64 + Guide.max_notes * 3

local function take_slot(used)
  for i = 0, 63 do
    if not used[i] then
      used[i] = true
      return i
    end
  end
end

local function write_label(address, label)
  local length = math.min(#label, label_size - 1)
  -- Keep a truncated name from ending in the middle of a UTF-8 character.
  while length < #label and label:byte(length + 1) & 0xc0 == 0x80 do
    length = length - 1
  end
  for i = 1, length do R.gmem_write(address + i, label:byte(i)) end
  R.gmem_write(address, length)
end

local function is_guide(track, fx)
  local ok, ident = R.TrackFX_GetNamedConfigParm(track, fx, "fx_ident")
  return ok and ident:gsub("\\", "/"):lower() == Guide.fx:lower()
end

local function each_instance(track, visit)
  local function walk(fx)
    if is_guide(track, fx) then visit(fx) end
    local ok, count = R.TrackFX_GetNamedConfigParm(track, fx, "container_count")
    if not ok then return end
    for i = 0, tonumber(count) - 1 do
      local exists, child = R.TrackFX_GetNamedConfigParm(track, fx, "container_item." .. i)
      if exists then walk(tonumber(child)) end
    end
  end
  for i = 0, R.TrackFX_GetRecCount(track) - 1 do walk(Guide.rec + i) end
  for i = 0, R.TrackFX_GetCount(track) - 1 do walk(i) end
end

local function release(link)
  used_links[link.slot] = nil
  R.gmem_write(link.base, 0)
end

local function set_link_params(track, fx, slot, token)
  if R.TrackFX_GetParam(track, fx, 5) ~= slot then R.TrackFX_SetParam(track, fx, 5, slot) end
  if R.TrackFX_GetParam(track, fx, 6) ~= token then R.TrackFX_SetParam(track, fx, 6, token) end
end

local function bind(track, fx, catalog)
  local slot = math.floor(R.TrackFX_GetParam(track, fx, 5))
  local token = math.floor(R.TrackFX_GetParam(track, fx, 6))
  if token == 0 or used_links[slot] then
    slot = take_slot(used_links)
    if not slot then return end
    token = math.random(1, 8388607)
  end
  used_links[slot] = true
  local base = slot * Guide.slot_size
  R.gmem_write(base, 0)
  for i = 2, 15 do R.gmem_write(base + i, 0) end
  R.gmem_write(base + 12, catalog)
  R.gmem_write(base + 11, -1)
  R.gmem_write(base + name_offset, 0)
  Guide.publish(base, empty, 0)
  R.gmem_write(base, token)
  return {slot = slot, token = token, base = base, request = 0}
end

local function same_chart(a, b)
  if not a or #a ~= #b then return false end
  for i, note in ipairs(a) do
    local other = b[i]
    if note[1] ~= other[1] or note[2] ~= other[2] or note[3] ~= other[3] then return false end
  end
  return true
end

local function draw_reference(link, state, cursor)
  local row = state.by_guid[link.reference]
  local selected = row and row.index or (link.reference == "-" and 0 or -1)
  local name = row and row.label or (selected == 0 and "Choose a MIDI track" or "Reference track unavailable")
  local notes, err = empty, nil
  if row then
    if not row.notes then
      local raw
      raw, row.err = Guide.read_notes(row.track)
      if raw then row.notes, row.err = Guide.melody(raw) end
      row.notes = row.notes or empty
    end
    notes, err = row.notes, row.err
  end
  if not same_chart(link.notes, notes) or link.published_reference ~= link.reference then
    Guide.publish(link.base, notes, cursor)
    link.notes, link.published_reference = notes, link.reference
  end
  R.gmem_write(link.base + 11, selected)
  R.gmem_write(link.base + 15, err and 1 or (row and #notes == 0 and 2 or 0))
  if link.label ~= name then
    write_label(link.base + name_offset, name)
    link.label = name
  end
end

local function scan(project, state, cursor)
  local found, tracks = {}, {}
  for i = 0, R.CountTracks(project) - 1 do
    local track = R.GetTrack(project, i)
    tracks[#tracks + 1] = track
    local _, legacy = R.GetSetMediaTrackInfo_String(track, "P_EXT:PitchGuideReference", "", false)
    each_instance(track, function(fx)
      local key = R.TrackFX_GetFXGUID(track, fx)
      if not key then return end
      local saved, reference = R.GetProjExtState(project, section, key)
      if legacy ~= "" then
        if saved == 0 then
          reference, saved = legacy, 1
          R.SetProjExtState(project, section, key, reference)
        end
        R.GetSetMediaTrackInfo_String(track, "P_EXT:PitchGuideReference", "", true)
        R.MarkProjectDirty(project)
        legacy = ""
      end
      found[key] = {track = track, fx = fx, reference = saved > 0 and reference or "-"}
    end)
  end
  for key, link in pairs(state.links) do
    if not found[key] then
      release(link)
      state.links[key] = nil
    end
  end
  if not next(found) then return end

  local rows, by_guid, signature = {}, {}, {}
  for i, track in ipairs(tracks) do
    if Guide.has_midi(track) then
      local _, name = R.GetTrackName(track)
      local row = {
        track = track, guid = R.GetTrackGUID(track), index = #rows + 1,
        label = ("%d  %s"):format(i, name:gsub("[\r\n|]", " ")),
      }
      rows[#rows + 1], by_guid[row.guid] = row, row
      signature[#signature + 1] = row.guid .. row.label
    end
  end
  state.rows, state.by_guid = rows, by_guid
  local fingerprint = table.concat(signature, "\n")
  if state.fingerprint ~= fingerprint then
    local version = math.abs(R.gmem_read(state.catalog)) + 1
    local count = math.min(#rows, catalog_size // label_size - 1)
    R.gmem_write(state.catalog, -version)
    for i = 1, count do write_label(state.catalog + i * label_size, rows[i].label) end
    R.gmem_write(state.catalog + 1, count)
    R.gmem_write(state.catalog, version)
    state.fingerprint = fingerprint
  end
  for key, instance in pairs(found) do
    local link = state.links[key] or bind(instance.track, instance.fx, state.catalog)
    if link then
      state.links[key] = link
      set_link_params(instance.track, instance.fx, link.slot, link.token)
      link.reference = instance.reference
      draw_reference(link, state, cursor)
    end
  end
end

local function update_project(project, state, now)
  local cursor = R.GetCursorPositionEx(project)
  local play_rate = R.Master_GetPlayRate(project)
  local revision = R.GetProjectStateChangeCount(project)
  if revision ~= state.revision then
    state.revision = revision
    scan(project, state, cursor)
  end
  for key, link in pairs(state.links) do
    local base = link.base
    R.gmem_write(base + 3, cursor)
    R.gmem_write(base + 4, now)
    R.gmem_write(base + 13, play_rate)
    local request = R.gmem_read(base + 7)
    if request ~= link.request then
      link.request = request
      if R.gmem_read(base + 6) == R.gmem_read(state.catalog) then
        local choice = R.gmem_read(base + 5)
        local row = state.rows[choice]
        local reference = row and row.guid or (choice == 0 and "-")
        if reference and reference ~= link.reference then
          R.SetProjExtState(project, section, key, reference)
          R.MarkProjectDirty(project)
          link.reference = reference
          draw_reference(link, state, cursor)
        end
      end
    end
  end
end

local function update()
  local now = R.time_precise()
  if now >= next_tick then
    next_tick = now + 0.15
    Guide.attach()
    local open, index = {}, 0
    while true do
      local project = R.EnumProjects(index, "")
      if not project then break end
      open[project] = true
      index = index + 1
    end
    for project, state in pairs(projects) do
      if not open[project] then
        for _, link in pairs(state.links) do release(link) end
        used_catalogs[state.slot], projects[project] = nil, nil
      end
    end
    for project in pairs(open) do
      local state = projects[project]
      if not state then
        local slot = take_slot(used_catalogs)
        if slot then
          state = {slot = slot, catalog = catalog_start + slot * catalog_size, links = {}}
          projects[project] = state
        end
      end
      if state then update_project(project, state, now) end
    end
  end
  R.defer(update)
end

R.SetExtState(section, "Bridge", "running", false)
R.atexit(function()
  R.DeleteExtState(section, "Bridge", false)
  Guide.attach()
  for _, state in pairs(projects) do
    for _, link in pairs(state.links) do release(link) end
  end
end)
update()
