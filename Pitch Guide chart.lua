-- Shared chart model for the action and the City Blue practice project.
local R = reaper
local Guide = {fx = "City Blue/Pitch Guide.jsfx", memory = "CityBluePitchGuide_v1",
               slot_size = 16384, max_notes = 4096, rec = 0x1000000}

function Guide.has_midi(track)
  for i=0,R.CountTrackMediaItems(track)-1 do
    local take = R.GetActiveTake(R.GetTrackMediaItem(track,i))
    if take and R.TakeIsMIDI(take) then return true end
  end
  return false
end

local function loop_length(take)
  local ok,events=R.MIDI_GetAllEvts(take,"")
  if not ok then return 0 end
  local at,pos=0,1
  while pos<=#events do
    local dt,_,_,next_pos=string.unpack("i4Bs4",events,pos)
    at,pos=at+dt,next_pos
  end
  return at
end

function Guide.read_notes(track,priority)
  local result={}
  for i=0,R.CountTrackMediaItems(track)-1 do
    local item=R.GetTrackMediaItem(track,i)
    local take=R.GetActiveTake(item)
    if take and R.TakeIsMIDI(take) and R.GetMediaItemInfo_Value(item,"B_MUTE")==0 then
      local start=R.GetMediaItemInfo_Value(item,"D_POSITION")
      local finish=start+R.GetMediaItemInfo_Value(item,"D_LENGTH")
      local first=R.MIDI_GetPPQPosFromProjTime(take,start)
      local last=R.MIDI_GetPPQPosFromProjTime(take,finish)
      local period=R.GetMediaItemInfo_Value(item,"B_LOOPSRC")~=0 and loop_length(take) or 0
      local _,count=R.MIDI_CountEvts(take)
      for j=0,count-1 do
        local ok,_,muted,a,b,_,note=R.MIDI_GetNote(take,j)
        if ok and not muted and b>a then
          local loops_from,loops_through=0,0
          if period>0 then
            loops_from=math.max(0,math.floor((first-b)/period)+1)
            loops_through=math.ceil((last-a)/period)-1
          end
          for repeat_index=loops_from,loops_through do
            local offset=repeat_index*period
            local left=math.max(start,R.MIDI_GetProjTimeFromPPQPos(take,a+offset))
            local right=math.min(finish,R.MIDI_GetProjTimeFromPPQPos(take,b+offset))
            if right-left>0.001 then
              result[#result+1]={left,right,note,priority or 0}
              if #result>Guide.max_notes then return nil,"Reference exceeds 4096 MIDI notes." end
            end
          end
        end
      end
    end
  end
  return result
end

-- A singer can follow one pitch at any moment. Resolve overlaps by priority, then pitch.
function Guide.melody(notes)
  local marks,active,result={},{},{}
  for _,n in ipairs(notes) do
    marks[#marks+1]={n[1],true,n}
    marks[#marks+1]={n[2],false,n}
  end
  table.sort(marks,function(a,b) return a[1]<b[1] end)
  local i=1
  while i<=#marks do
    local now=marks[i][1]
    repeat
      local m=marks[i]
      active[m[3]]=m[2] or nil
      i=i+1
    until i>#marks or marks[i][1]>now+1e-8
    local best
    for n in pairs(active) do
      if not best or n[4]>best[4] or (n[4]==best[4] and n[3]>best[3]) then best=n end
    end
    if best and i<=#marks then
      local last=result[#result]
      if last and last.source==best and math.abs(last[2]-now)<1e-8 then
        last[2]=marks[i][1]
      else
        result[#result+1]={now,marks[i][1],best[3],source=best}
      end
    end
  end
  if #result>Guide.max_notes then return nil,"Resolved reference exceeds 4096 notes." end
  return result
end

function Guide.find(track)
  local found=R.TrackFX_AddByName(track,Guide.fx,true,0)
  return found>=0 and (found|Guide.rec) or nil
end

function Guide.insert(track)
  local index=Guide.find(track) or R.TrackFX_AddByName(track,Guide.fx,true,1)
  if index<0 then return nil,"Could not load Pitch Guide in the track's input FX chain." end
  return index|Guide.rec
end

function Guide.attach()
  R.gmem_attach(Guide.memory)
end

function Guide.bind(mic,fx)
  local previous_slot=math.floor(R.TrackFX_GetParam(mic,fx,5))
  local previous_token=math.floor(R.TrackFX_GetParam(mic,fx,6))
  local previous_base=previous_slot*Guide.slot_size
  local now=R.time_precise()
  local slot
  if previous_token>0 and R.gmem_read(previous_base)==previous_token then slot=previous_slot end
  if not slot then
    for i=0,63 do
      local base=i*Guide.slot_size
      if R.gmem_read(base)==0 or now-R.gmem_read(base+4)>4 then slot=i;break end
    end
  end
  if not slot then return nil,"All Pitch Guide links are in use." end
  local base=slot*Guide.slot_size
  local token=1+math.floor((R.gmem_read(base)+1)%8388606)
  -- On slot reuse, select a different token even across a freshly opened project.
  if token==2 then token=math.random(3,8388606) end
  R.gmem_write(base+1,0)
  R.gmem_write(base,token)
  R.gmem_write(base+4,now)
  R.TrackFX_SetParam(mic,fx,5,slot)
  R.TrackFX_SetParam(mic,fx,6,token)
  return base,token
end

function Guide.publish(base,notes,cursor)
  local generation=math.abs(R.gmem_read(base+1))+1
  R.gmem_write(base+1,-generation)
  for i,n in ipairs(notes) do
    local address=base+64+3*(i-1)
    R.gmem_write(address,n[1]); R.gmem_write(address+1,n[2]); R.gmem_write(address+2,n[3])
  end
  R.gmem_write(base+2,#notes)
  R.gmem_write(base+3,cursor)
  R.gmem_write(base+1,generation)
end

return Guide
