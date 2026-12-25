-- Studio-session recovery only. Production DataStore access is intentionally disabled.
local Players=game:GetService("Players")
local M={}

local function finiteNumber(value,fallback,minimum,maximum)
 if type(value)~="number" or value~=value or value==math.huge or value==-math.huge then return fallback end
 return math.clamp(math.floor(value),minimum,maximum)
end

local validRoles={Cook=true,Server=true,Bard=true,Quartermaster=true,Manager=true}

function M.start(ctx)
 local accounts,savedSession=ctx.accounts,ctx.savedSession
 Players.PlayerRemoving:Connect(function(p)
  local a=accounts[p]
  if not a then return end

  -- Only retain serializable progress, never Player, Instances, callbacks,
  -- preparation timers, in-flight deliveries or character references.
  local staffRoles={}
  local seen={}
  for role in pairs(a.staff or {}) do
   if validRoles[role] and not seen[role] then
    seen[role]=true
    table.insert(staffRoles,role)
   end
  end
  for _,role in ipairs(a.staffRoles or {}) do
   if validRoles[role] and not seen[role] then
    seen[role]=true
    table.insert(staffRoles,role)
   end
  end
  table.sort(staffRoles)

  local preparedCount=0
  for _,ready in pairs(a.prepared or {}) do
   if ready then preparedCount+=1 end
  end
  local carry=(type(a.item)=="string" and a.item~="") and 1 or 0
  local reserved=(type(a.readyAt)=="number" and a.readyAt>0) and 1 or 0

  savedSession[p.UserId]={
   gold=finiteNumber(a.gold,0,0,1000000000),
   cash=finiteNumber(a.cash,0,0,1000000000),
   stock=finiteNumber((a.stock or 0)+carry+reserved+preparedCount,12,0,1000000000),
   served=finiteNumber(a.served,0,0,1000000000),
   level=finiteNumber(a.level,1,1,5),
   reputation=finiteNumber(a.reputation,0,0,1000000000),
   staffRoles=staffRoles,
  }
  -- Owner reservation remains until the existing Studio server shuts down.
  accounts[p]=nil
 end)
end

return M
