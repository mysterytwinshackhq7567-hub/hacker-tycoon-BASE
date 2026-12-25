local Players=game:GetService("Players")
local TweenService=game:GetService("TweenService")
local M={}
function M.start(ctx)
local accounts,savedSession=ctx.accounts,ctx.savedSession
Players.PlayerRemoving:Connect(function(p)
 local a=accounts[p]
 if a then savedSession[p.UserId]={gold=a.gold,cash=a.cash,stock=a.stock+(a.item~="" and 1 or 0)+(a.readyAt>0 and 1 or 0)+(function() local n=0 for _ in pairs(a.prepared) do n+=1 end return n end)(),served=a.served,level=a.level,reputation=a.reputation,staffRoles={}} for role in pairs(a.staff) do table.insert(savedSession[p.UserId].staffRoles,role) end if a.staffRoles then savedSession[p.UserId].staffRoles=a.staffRoles end end
 -- Retain owner identity until this Studio session ends.
 accounts[p]=nil
end)

end
return M
