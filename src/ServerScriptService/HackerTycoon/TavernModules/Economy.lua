local M={}
function M.start(ctx)
local part,root,origin,seats,rng,wood,stone,dark,iron,counter=ctx.part,ctx.root,ctx.origin,ctx.seats,ctx.rng,ctx.wood,ctx.stone,ctx.dark,ctx.iron,ctx.counter
local account,publish,nearby,prompt,livingCharacter=ctx.account,ctx.publish,ctx.nearby,ctx.prompt,ctx.livingCharacter
local accounts,jobs,pending,menu,occupied=ctx.accounts,ctx.jobs,ctx.pending,ctx.menu,ctx.occupied
local function inventory(a)
 local total=a.stock+(a.item~="" and 1 or 0)+(a.readyAt>0 and 1 or 0)
 for _,ready in pairs(a.prepared) do if ready then total+=1 end end
 return total
end
local function demand(item)
 local count=0
 for _,order in pairs(pending) do if not order.done and order.name==item then count+=1 end end
 return count
end
local function station(object,item,seconds)
 local price=0
 for _,recipe in ipairs(menu) do if recipe.name==item then price=recipe.price break end end
 prompt(object,"Prepare "..item,item.." station | "..price.." base gold").Triggered:Connect(function(p)
  local a=account(p)
  if not a.inside or not livingCharacter(p) or not nearby(p,object) then return end
  if a.item~="" then a.notice="Serve your carried order first"
  elseif a.readyAt>0 then a.notice="Preparation in progress"
  elseif a.prepared[item] then
   -- Transfer an existing ingredient from staff storage to manual carry.
   a.prepared[item]=nil a.item=item a.ale=item=="Ale"
   a.notice="Collected "..item.." from Cook | "..demand(item).." waiting"
  elseif a.stock<1 then a.notice="Restock at the supply crate"
  else
   local duration=math.max(.75,seconds/(1+.12*math.max(0,a.level-1)))
   a.stock-=1 a.readyAt=os.clock()+duration a.notice="Preparing "..item.." | "..demand(item).." waiting"
   local ticket=a.readyAt
   local character=p.Character
   task.spawn(function()
    while accounts[p]==a and a.readyAt==ticket and os.clock()<ticket do
     if not a.inside or p.Character~=character or not nearby(p,object) then
      a.stock+=1 a.readyAt=0 a.notice="Preparation cancelled; ingredient returned" publish(p) return
     end
     task.wait(.1)
    end
    if accounts[p]~=a or a.readyAt~=ticket then return end
    if a.inside and p.Character==character and livingCharacter(p) and a.item=="" and nearby(p,object) then a.item=item a.ale=item=="Ale" a.notice=item.." ready | "..(price*a.level+(ctx.furniture and 3 or 0)+(a.staff.Bard and 5 or 0)).." gold per order | "..demand(item).." waiting"
    else a.stock+=1 a.notice="Preparation cancelled; ingredient returned" end
    a.readyAt=0 publish(p)
   end)
  end
  publish(p)
 end)
end
station(counter,"Ale",1)
local bread=part("Bread board",Vector3.new(3,2.5,2),Vector3.new(-6,1.25,-5),wood)
station(bread,"Bread",2)
local stew=part("Stew stove",Vector3.new(3,2.5,2),Vector3.new(6,1.25,-5),iron,Enum.Material.Metal)
station(stew,"Stew",3)
local roast=part("Roasting grill",Vector3.new(3,2,2),Vector3.new(10,1,-2),iron,Enum.Material.Metal)
station(roast,"Roast",4)
-- Demand board is advisory; no order reservations or shared state changes.
local board=part("Kitchen order board",Vector3.new(2,2,1),Vector3.new(-3,1,-5),dark)
board.CanCollide=false
prompt(board,"Check orders","Kitchen order board").Triggered:Connect(function(p)
 local a=account(p)
 if not a.inside or not livingCharacter(p) or not nearby(p,board) then return end
 local lines={}
 for _,recipe in ipairs(menu) do
  local n=demand(recipe.name)
  if n>0 then table.insert(lines,recipe.name.." x"..n) end
 end
 a.notice=(#lines>0 and table.concat(lines," | ") or "No orders waiting").." | Stock "..a.stock.." | Cash "..a.cash
 publish(p)
end)
local crate=part("Supply crate",Vector3.new(2,2,2),Vector3.new(12,1,-4),wood)
prompt(crate,"Restock up to 12","Supplies").Triggered:Connect(function(p)
 local a=account(p)
 if not a.inside or not livingCharacter(p) or not nearby(p,crate) then return end
 local quantity=math.min(12,math.max(0,60-inventory(a)))
 local cost=math.ceil(quantity*5/12)
 if quantity>0 and a.gold>=cost then
  a.gold-=cost a.stock+=quantity a.notice="Purchased "..quantity.." supplies for "..cost.." gold"
 elseif a.stock==0 and a.item=="" and a.readyAt==0 and a.gold+a.cash<5 and (function()
  for name,ready in pairs(a.prepared) do if ready and a.staff.Server and demand(name)>0 then return false end end
  return inventory(a)<60
 end)() then a.stock=math.min(3,60-inventory(a)) a.notice="Emergency supplies"
 else a.notice=quantity==0 and "Storage full (includes prepared food)" or ("Need "..cost.." gold; collect cashbox earnings") end
 publish(p)
end)
local box=part("Cashbox",Vector3.new(2,1,1.5),Vector3.new(4,3.8,-9),dark)
prompt(box,"Collect earnings","Cashbox").Triggered:Connect(function(p)
 local a=account(p)
 if not a.inside or not livingCharacter(p) or not nearby(p,box) then return end
 a.notice="Collected "..a.cash.." gold" a.gold+=a.cash a.cash=0 publish(p)
end)
local discard=part("Return tray",Vector3.new(2,1,2),Vector3.new(-4,1,-5),wood)
prompt(discard,"Return or cancel food","Tray").Triggered:Connect(function(p)
 local a=account(p)
 if not a.inside or not livingCharacter(p) or not nearby(p,discard) then return end
 if a.item~="" then a.item="" a.ale=false a.stock+=1 a.notice="Item returned to supplies"
 elseif a.readyAt>0 then a.readyAt=0 a.stock+=1 a.notice="Preparation cancelled; ingredient returned"
 else a.notice="No carried item or preparation to return" end
 publish(p)
end)
local build=part("Building ledger",Vector3.new(2,2,2),Vector3.new(-12,1,10),dark)
prompt(build,"Buy furniture (40 gold)","Building ledger").Triggered:Connect(function(p)
 local a=account(p)
 if not a.inside or not livingCharacter(p) or not nearby(p,build) then return end
 if not ctx.furniture and a.gold>=40 then
  a.gold-=40 ctx.furniture=true
  for _,x in ipairs({-9,9}) do
   part("Fine bench back",Vector3.new(4,1.5,.3),Vector3.new(x,2.3,10),dark)
  end
  a.notice="Fine furniture installed: +3 per guest; pays back after 14 orders"
 else a.notice=ctx.furniture and "Furniture already installed" or ("Furniture: "..math.max(0,40-a.gold).." more gold needed") end
 for player in pairs(accounts) do publish(player) end
end)
local patio=part("Expansion ledger",Vector3.new(2,2,2),Vector3.new(5,1,16),dark)
prompt(patio,"Build patio (80 gold)","Expansion ledger").Triggered:Connect(function(p)
 local a=account(p)
 if not a.inside or not livingCharacter(p) or not nearby(p,patio) then return end
 if ctx.expansion==0 and a.gold>=80 then a.gold-=80 ctx.expansion=1 ctx.addPatio() a.notice="Patio opened: two extra guests; six seats total"
 else a.notice=ctx.expansion>0 and "Patio already built" or ("Patio: "..math.max(0,80-a.gold).." more gold needed") end
 for player in pairs(accounts) do publish(player) end
end)

end
return M
