-- Pitch Guide startup begin
do
  local start = loadfile(reaper.GetResourcePath() .. "/Scripts/Pitch Guide/Pitch Guide bridge.lua")
  if start then start() end
end
-- Pitch Guide startup end
