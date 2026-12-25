local Players=game:GetService("Players")
local TweenService=game:GetService("TweenService")
local M={}
function M.start(ctx)
local part,root,origin,seats,rng,wood,stone,dark,iron,counter=ctx.part,ctx.root,ctx.origin,ctx.seats,ctx.rng,ctx.wood,ctx.stone,ctx.dark,ctx.iron,ctx.counter
local account,publish,nearby,prompt,livingCharacter=ctx.account,ctx.publish,ctx.nearby,ctx.prompt,ctx.livingCharacter
local accounts,jobs,pending,menu,occupied=ctx.accounts,ctx.jobs,ctx.pending,ctx.menu,ctx.occupied
local function staffFigure(role,i,p)
 local pos=Vector3.new(-18,1.5,-10+i*4)
 local body=part(role,Vector3.new(1.5,2.5,1),pos,Color3.fromRGB(90,70,130))
 body.CanCollide=false body:SetAttribute("StaffOwner",p.UserId)
 local head=part(role.." head",Vector3.new(1,1,1),pos+Vector3.new(0,1.75,0),Color3.fromRGB(210,170,125))
 head.CanCollide=false head:SetAttribute("StaffOwner",p.UserId)
 local gui=Instance.new("BillboardGui") gui.Size=UDim2.fromOffset(150,35) gui.StudsOffset=Vector3.new(0,2,0) gui.AlwaysOnTop=true gui.Parent=head
 local label=Instance.new("TextLabel") label.Size=UDim2.fromScale(1,1) label.BackgroundTransparency=1 label.TextColor3=Color3.new(1,1,1) label.TextScaled=true label.Text=role.." | "..p.DisplayName label.Parent=gui
 return {body,head}
end
for i,job in ipairs(jobs) do
 local role,cost=job[1],job[2]
 local desk=part(role.." hiring post",Vector3.new(1.5,2,1.5),Vector3.new(-18,1,-10+i*4),dark)
 prompt(desk,"Hire "..role.." ("..cost.." gold)","Staff courtyard").Triggered:Connect(function(p)
  local a=account(p)
  if not a.inside or not nearby(p,desk) then return end
  if a.staff[role] then a.notice=role.." already hired"
  elseif a.gold<cost then a.notice="Need "..cost.." gold"
  else a.gold-=cost a.staff[role]=staffFigure(role,i,p) a.notice=role.." hired" end
  publish(p)
 end)
end
Players.PlayerRemoving:Connect(function(p)
 for _,obj in ipairs(root:GetChildren()) do
  if obj:GetAttribute("StaffOwner")==p.UserId then obj:Destroy() end
 end
end)
task.spawn(function()
 while root.Parent do
  task.wait(4)
  for p,a in pairs(accounts) do
   if a.inside and livingCharacter(p) then
    if a.staffRoles then
     for i,job in ipairs(jobs) do if table.find(a.staffRoles,job[1]) then a.staff[job[1]]=staffFigure(job[1],i,p) end end
     a.staffRoles=nil
    end
    if a.staff.Manager and a.cash>0 then a.gold+=a.cash a.cash=0 end
    if a.staff.Quartermaster and a.stock<=3 and a.gold>=5 then a.gold-=5 a.stock+=12 end
    for _,order in pairs(pending) do
     if not order.done then
      if a.staff.Cook and a.stock>0 and not a.prepared[order.name] then
       a.stock-=1 a.prepared[order.name]=true a.notice="Cook prepared "..order.name
      end
      if a.staff.Server and a.prepared[order.name] then
       a.prepared[order.name]=nil
       order.finish(p,true)
       break
      end
     end
    end
    publish(p)
   end
  end
 end
end)

end
return M
