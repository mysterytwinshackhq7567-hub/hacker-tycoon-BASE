local RunService=game:GetService("RunService")
if not RunService:IsStudio() then return end
local p=game:GetService("Players").LocalPlayer
local gui=Instance.new("ScreenGui")
gui.Name="TavernPrototypeHUD"
gui.ResetOnSpawn=false
gui.Parent=p:WaitForChild("PlayerGui")
local ink=Color3.fromRGB(40,27,20)
local panel=Color3.fromRGB(58,39,28)
local gold=Color3.fromRGB(224,177,91)
local cream=Color3.fromRGB(255,234,195)
local muted=Color3.fromRGB(206,184,151)
local function frame(parent,name,x,y,w,h,color)
 local f=Instance.new("Frame")
 f.Name=name f.Position=UDim2.fromOffset(x,y) f.Size=UDim2.fromOffset(w,h)
 f.BackgroundColor3=color f.BorderSizePixel=0 f.Parent=parent
 local c=Instance.new("UICorner") c.CornerRadius=UDim.new(0,6) c.Parent=f
 return f
end
local function text(parent,name,x,y,w,h,size,color,font)
 local t=Instance.new("TextLabel")
 t.Name=name t.Position=UDim2.fromOffset(x,y) t.Size=UDim2.fromOffset(w,h)
 t.BackgroundTransparency=1 t.TextColor3=color t.TextSize=size t.Font=font or Enum.Font.GothamMedium
 t.TextXAlignment=Enum.TextXAlignment.Left t.TextWrapped=true t.TextScaled=true t.Parent=parent
 local limit=Instance.new("UITextSizeConstraint") limit.MinTextSize=10 limit.MaxTextSize=size limit.Parent=t
 return t
end
local hud=frame(gui,"InnkeeperLedger",12,0,340,326,ink)
hud.AnchorPoint=Vector2.new(0,1)
hud.Position=UDim2.new(0,12,1,-12)
local border=Instance.new("UIStroke") border.Color=gold border.Thickness=1.5 border.Parent=hud
local scale=Instance.new("UIScale") scale.Parent=hud
local heading=text(hud,"Heading",12,6,316,30,25,gold,Enum.Font.Garamond)
heading.Text="THE COPPER MUG"
local level=text(hud,"Level",12,35,316,20,13,muted)
local function metric(name,x,y,w)
 local f=frame(hud,name,x,y,w,48,panel)
 local label=text(f,"Caption",8,2,w-16,17,11,muted) label.Text=name
 return text(f,"Value",8,18,w-16,28,20,cream,Enum.Font.GothamBold)
end
local wallet=metric("GOLD",12,60,154)
local cash=metric("CASHBOX",174,60,154)
local stock=metric("SUPPLIES",12,114,100)
local served=metric("SERVED",120,114,100)
local rep=metric("REPUTATION",228,114,100)
local order=text(hud,"Order",12,168,316,24,15,cream)
local upgrades=text(hud,"Upgrades",12,193,316,22,13,muted)
local function scrollText(name,y,h,size,color)
 local scroll=Instance.new("ScrollingFrame")
 scroll.Name=name.."Scroll" scroll.Position=UDim2.fromOffset(12,y) scroll.Size=UDim2.fromOffset(316,h)
 scroll.BackgroundTransparency=1 scroll.BorderSizePixel=0 scroll.ScrollBarThickness=4
 scroll.ScrollingDirection=Enum.ScrollingDirection.Y scroll.AutomaticCanvasSize=Enum.AutomaticSize.Y
 scroll.CanvasSize=UDim2.fromOffset(0,0) scroll.Parent=hud
 local t=text(scroll,name,0,0,306,h,size,color)
 t.TextScaled=false t.Size=UDim2.new(1,-10,0,0) t.AutomaticSize=Enum.AutomaticSize.Y t.TextYAlignment=Enum.TextYAlignment.Top
 return t
end
local staff=scrollText("Staff",216,40,13,cream)
local notice=scrollText("Notice",260,56,14,gold)
local storage=game:GetService("ReplicatedStorage")
local remote=storage:FindFirstChild("TavernPrototypeTravel")
local button=Instance.new("TextButton")
button.Name="TavernTravel" button.AnchorPoint=Vector2.new(.5,0)
button.Position=UDim2.new(.5,0,0,80) button.Size=UDim2.fromOffset(240,48)
button.TextColor3=cream button.Font=Enum.Font.GothamBold button.TextSize=16 button.TextWrapped=true
button.Parent=gui
local corner=Instance.new("UICorner") corner.CornerRadius=UDim.new(0,8) corner.Parent=button
local stroke=Instance.new("UIStroke") stroke.Color=gold stroke.Thickness=1.5 stroke.Parent=button
local hint=frame(gui,"TavernOnboarding",0,138,420,52,ink)
hint.AnchorPoint=Vector2.new(.5,0) hint.Position=UDim2.new(.5,0,0,138)
local hintText=text(hint,"Guide",8,2,404,48,15,cream,Enum.Font.Garamond)
hintText.TextXAlignment=Enum.TextXAlignment.Center
local feedback=frame(gui,"ProgressFeedback",0,0,280,40,panel)
feedback.AnchorPoint=Vector2.new(.5,0) feedback.Position=UDim2.new(.5,0,0,198) feedback.Visible=false
local feedbackText=text(feedback,"Reward",8,2,264,36,17,gold,Enum.Font.GothamBold)
feedbackText.TextXAlignment=Enum.TextXAlignment.Center
local feedbackSerial=0
local previous=nil
local command=frame(gui,"BusinessCommand",0,0,340,326,ink)
command.AnchorPoint=Vector2.new(0,1) command.Visible=false
local commandScale=Instance.new("UIScale") commandScale.Parent=command
local commandTitle=text(command,"Title",12,4,316,28,22,gold,Enum.Font.Garamond)
commandTitle.Text="BUSINESS COMMAND"
local summary=text(command,"Funds",12,34,316,36,15,cream)
local recipeTitle=text(command,"RecipeTitle",12,74,316,20,13,gold)
recipeTitle.Text="RECIPE REFERENCE | BASE VALUES"
for i,recipe in ipairs({{"Ale",10,1},{"Bread",15,2},{"Stew",22,3},{"Roast",30,4}}) do
 local line=text(command,"Recipe"..i,12,94+(i-1)*22,316,22,14,cream)
 line.Text=recipe[1].."  |  "..recipe[2].."g  |  "..recipe[3].."s"
end
local function progress(name,y)
 local caption=text(command,name,12,y,316,22,14,cream)
 local track=frame(command,name.."Track",12,y+23,316,8,panel)
 local fill=frame(track,"Fill",0,0,0,8,gold)
 return caption,fill
end
local furnitureLabel,furnitureFill=progress("Furniture",184)
local patioLabel,patioFill=progress("Patio",224)
local advice=text(command,"Advice",12,264,316,50,13,muted)
advice.Text="Purchases use wallet gold. Check the kitchen order board for current demand."
local commandButton=Instance.new("TextButton")
commandButton.Name="CommandToggle" commandButton.AnchorPoint=Vector2.new(0,1)
commandButton.Size=UDim2.fromOffset(140,44) commandButton.BackgroundColor3=panel
commandButton.TextColor3=cream commandButton.Font=Enum.Font.GothamBold commandButton.TextSize=14
commandButton.Parent=gui commandButton.Visible=false
local staffPage=frame(command,"StaffReference",0,0,340,326,ink)
staffPage.Visible=false
local staffTitle=text(staffPage,"Heading",12,4,316,28,22,gold,Enum.Font.Garamond)
staffTitle.Text="STAFF & AUTOMATION"
local staffFunds=text(staffPage,"Funds",12,34,316,22,14,cream)
local staffRows={}
local roles={{"Cook",45,"Prepares requested food from supplies"},{"Server",65,"Serves prepared food to guests"},{"Bard",90,"Adds 5 gold per served order"},{"Quartermaster",110,"Buys supplies at low stock; requires gold"},{"Manager",150,"Collects cashbox earnings"}}
for i,role in ipairs(roles) do
 local row=frame(staffPage,role[1],12,60+(i-1)*43,316,40,panel)
 local status=text(row,"Status",6,0,304,20,14,gold)
 local benefit=text(row,"Benefit",6,20,304,20,12,cream)
 benefit.Text=role[3]
 staffRows[i]=status
end
local staffGuide=text(staffPage,"Guide",12,278,316,42,13,muted)
local staffTab=Instance.new("TextButton")
staffTab.Name="StaffTab" staffTab.Size=UDim2.fromOffset(140,44)
staffTab.AnchorPoint=Vector2.new(1,1) staffTab.Position=UDim2.new(1,-12,1,-12)
staffTab.BackgroundColor3=panel staffTab.TextColor3=cream staffTab.TextSize=14
staffTab.Font=Enum.Font.GothamBold staffTab.Text="Staff reference" staffTab.Visible=false staffTab.Parent=gui
local staffOpen=false
local commandOpen=false
local cameraConnection
local compact=false
local expanded=true
local toggle=Instance.new("TextButton")
toggle.Name="LedgerToggle" toggle.AnchorPoint=Vector2.new(0,1) toggle.Position=UDim2.new(0,12,1,-12)
toggle.Size=UDim2.fromOffset(140,44) toggle.BackgroundColor3=panel toggle.TextColor3=cream toggle.Font=Enum.Font.GothamBold toggle.TextSize=14 toggle.Parent=gui
local toggleCorner=Instance.new("UICorner") toggleCorner.CornerRadius=UDim.new(0,6) toggleCorner.Parent=toggle
local function applyVisibility()
 local inside=p:GetAttribute("TavernInside")==true
 if not inside then commandOpen=false staffOpen=false end
 staffPage.Visible=inside and commandOpen and staffOpen
 staffTab.Visible=inside and commandOpen
 staffTab.Text=staffOpen and "Business reference" or "Staff reference"
 hud.Visible=inside and not commandOpen and (not compact or expanded)
 command.Visible=inside and commandOpen
 commandButton.Visible=inside
 commandButton.Text=commandOpen and "Close business" or "Business"
 commandButton.Position=UDim2.new(0,(compact and not commandOpen) and 160 or 12,1,-12)
 if not compact and not commandOpen then commandButton.Position=UDim2.new(0,12,1,-math.floor(326*scale.Scale)-24) end
 command.Position=UDim2.new(0,12,1,-64)
 toggle.Visible=inside and compact and not commandOpen
 toggle.Text=expanded and "Hide ledger" or "Open ledger"
 hud.Position=UDim2.new(0,12,1,compact and -64 or -12)
end
toggle.Activated:Connect(function() expanded=not expanded applyVisibility() hint.Visible=p:GetAttribute("TavernInside")==true and (not compact or not expanded) end)
commandButton.Activated:Connect(function()
 commandOpen=not commandOpen
 staffOpen=false
 applyVisibility()
end)
staffTab.Activated:Connect(function()
 staffOpen=not staffOpen
 applyVisibility()
end)
local function fitHUD()
 local v=workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280,720)
 local wasCompact=compact
 compact=v.Y<550 or v.X<500
 if compact and not wasCompact then expanded=false end
 local top=compact and 64 or 200
 scale.Scale=math.max(.1,math.min(1,(v.X-24)/340,(v.Y-top-(compact and 76 or 24))/326))
 commandScale.Scale=math.max(.1,math.min(1,(v.X-24)/340,(v.Y-140)/326))
 staffTab.Size=UDim2.fromOffset(math.min(140,math.max(60,(v.X-36)/2)),44)
 applyVisibility()
 hint.Visible=p:GetAttribute("TavernInside")==true and (not compact or not expanded)
 button.Size=UDim2.fromOffset(math.min(240,math.max(80,v.X-24)),48)
 hint.Size=UDim2.fromOffset(math.max(1,math.min(420,v.X-24)),52)
 hintText.Size=UDim2.new(1,-16,1,-4)
 feedback.Size=UDim2.fromOffset(math.min(280,math.max(1,v.X-24)),40)
 feedbackText.Size=UDim2.new(1,-16,1,-4)
 feedback.Position=UDim2.new(.5,0,0,compact and 120 or 198)
 button.Position=UDim2.new(.5,0,0,compact and 8 or 80)
 hint.Position=UDim2.new(.5,0,0,compact and 62 or 138)
end
local function bindCamera()
 if cameraConnection then cameraConnection:Disconnect() end
 local camera=workspace.CurrentCamera
 if camera then cameraConnection=camera:GetPropertyChangedSignal("ViewportSize"):Connect(fitHUD) end
 fitHUD()
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindCamera)
bindCamera()
button.Activated:Connect(function()
 if remote and remote:IsA("RemoteEvent") then remote:FireServer(p:GetAttribute("TavernInside") and "return" or "enter") end
end)
-- Client-only carry props: never grant tools or alter authoritative inventory.
local carried,carryHand,carryItem
local deathConnection,handConnection
local function clearCarry()
 if carried then carried:Destroy() end
 carried=nil carryHand=nil carryItem=nil
end
local function syncCarry()
 local item=p:GetAttribute("TavernItem")
 local character=p.Character
 local human=character and character:FindFirstChildOfClass("Humanoid")
 local hand=character and (character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm"))
 if not p:GetAttribute("TavernInside") or not human or human.Health<=0 or not hand or not hand:IsA("BasePart") or not table.find({"Ale","Bread","Stew","Roast"},item) then clearCarry() return end
 if carried and carried.Parent==character and carryHand==hand and carryItem==item then return end
 clearCarry()
 local model=Instance.new("Model") model.Name="LocalTavernFood"
 local function piece(name,size,offset,color,shape,rotation)
  local part=Instance.new("Part") part.Name=name part.Size=size part.Color=color
  part.Shape=shape or Enum.PartType.Block
  part.CanCollide=false part.CanTouch=false part.CanQuery=false part.Massless=true
  part.CastShadow=false
  part.CFrame=hand.CFrame*CFrame.new(0,-hand.Size.Y/2,-.55)*CFrame.new(offset)* (rotation or CFrame.identity)
  part.Parent=model
  local weld=Instance.new("WeldConstraint") weld.Part0=hand weld.Part1=part weld.Parent=part
 end
 local cylinder=CFrame.Angles(0,0,math.pi/2)
 local metal=Color3.fromRGB(115,105,92)
 local brass=Color3.fromRGB(190,143,66)
 if item=="Ale" then
  piece("Tankard",Vector3.new(.65,.48,.48),Vector3.zero,metal,Enum.PartType.Cylinder,cylinder)
  piece("Foam",Vector3.new(.09,.49,.49),Vector3.new(0,.34,0),cream,Enum.PartType.Cylinder,cylinder)
  for _,y in ipairs({-.16,.16}) do piece("Handle",Vector3.new(.24,.08,.1),Vector3.new(.31,y,0),brass) end
  piece("Grip",Vector3.new(.08,.38,.1),Vector3.new(.43,0,0),brass)
 else
  piece("Serving plate",Vector3.new(.08,.9,.9),Vector3.new(0,-.12,0),metal,Enum.PartType.Cylinder,cylinder)
  if item=="Bread" then
   piece("Loaf",Vector3.new(.72,.36,.48),Vector3.new(0,.1,0),Color3.fromRGB(191,126,56),Enum.PartType.Ball)
   for _,x in ipairs({-.16,.16}) do piece("Crust score",Vector3.new(.04,.035,.23),Vector3.new(x,.265,0),cream) end
  elseif item=="Stew" then
   piece("Bowl",Vector3.new(.28,.72,.72),Vector3.new(0,.04,0),brass,Enum.PartType.Cylinder,cylinder)
   piece("Broth",Vector3.new(.04,.62,.62),Vector3.new(0,.2,0),Color3.fromRGB(132,70,35),Enum.PartType.Cylinder,cylinder)
   for _,x in ipairs({-.16,.16}) do piece("Vegetable",Vector3.new(.12,.08,.12),Vector3.new(x,.23,0),Color3.fromRGB(225,145,48),Enum.PartType.Ball) end
  else
   piece("Roast",Vector3.new(.65,.4,.46),Vector3.new(0,.12,0),Color3.fromRGB(125,64,32),Enum.PartType.Ball)
   piece("Bone",Vector3.new(.35,.12,.12),Vector3.new(.34,.1,0),cream,Enum.PartType.Cylinder)
  end
 end
 model.Parent=character carried=model carryHand=hand carryItem=item
end
local function bindCarryCharacter(character)
 clearCarry()
 if deathConnection then deathConnection:Disconnect() deathConnection=nil end
 if handConnection then handConnection:Disconnect() handConnection=nil end
 local function bindHumanoid()
  local human=character:FindFirstChildOfClass("Humanoid")
  if human and not deathConnection then deathConnection=human.Died:Connect(clearCarry) end
 end
 bindHumanoid()
 handConnection=character.ChildAdded:Connect(function() bindHumanoid() syncCarry() end)
 syncCarry()
end
p.CharacterAdded:Connect(bindCarryCharacter)
p.CharacterRemoving:Connect(function()
 clearCarry()
 if deathConnection then deathConnection:Disconnect() deathConnection=nil end
 if handConnection then handConnection:Disconnect() handConnection=nil end
end)
if p.Character then bindCarryCharacter(p.Character) end
local function update()
 local inside=p:GetAttribute("TavernInside")==true
 button.Text=(not remote or not remote:IsA("RemoteEvent")) and "Tavern unavailable" or (inside and "Return to Hacker Tycoon" or "Enter Tavern")
 button.BackgroundColor3=inside and Color3.fromRGB(91,53,39) or Color3.fromRGB(105,66,34)
 applyVisibility() hint.Visible=inside and (not compact or not expanded)
 local count=p:GetAttribute("TavernServed") or 0
 local balance=p:GetAttribute("TavernGold") or 0
 local till=p:GetAttribute("TavernCash") or 0
 local rank=p:GetAttribute("TavernLevel") or 1
 summary.Text="Wallet "..balance.."g  |  Cashbox "..till.."g\nCombined funds: "..(balance+till).."g"
 local function setProgress(label,fill,name,cost,owned)
  label.Text=name..": "..(owned and "Installed" or (math.min(balance,cost).."/"..cost.."g"))
  fill.Size=UDim2.new(owned and 1 or math.clamp(balance/cost,0,1),0,1,0)
 end
 setProgress(furnitureLabel,furnitureFill,"Fine furniture",40,p:GetAttribute("TavernFurniture")==true)
 setProgress(patioLabel,patioFill,"Patio expansion",80,(p:GetAttribute("TavernExpansion") or 0)>0)
 local current={served=count,level=rank,total=balance+till}
 if inside and previous then
  local reward=nil
  if rank>previous.level then reward="Level "..rank.." reached!"
  elseif count>previous.served then reward="Guests served +"..(count-previous.served)
  elseif current.total>previous.total then reward="Earnings +"..(current.total-previous.total).." gold" end
  if reward then
   feedbackSerial+=1 local ticket=feedbackSerial
   feedbackText.Text=reward feedback.Visible=true
   task.delay(2.5,function() if ticket==feedbackSerial then feedback.Visible=false end end)
  end
 end
 previous=inside and current or nil
 if not inside then feedbackSerial+=1 feedback.Visible=false end
 level.Text="INNKEEPER LEDGER  |  LEVEL "..tostring(p:GetAttribute("TavernLevel") or 1)
 wallet.Text=tostring(p:GetAttribute("TavernGold") or 0)
 cash.Text=tostring(p:GetAttribute("TavernCash") or 0)
 stock.Text=tostring(p:GetAttribute("TavernStock") or 0)
 served.Text=tostring(count)
 rep.Text=tostring(p:GetAttribute("TavernReputation") or 0)
 local item=p:GetAttribute("TavernItem")
 syncCarry()
 order.Text="Holding: "..((item and item~="") and item or "None")
 upgrades.Text="Furniture: "..(p:GetAttribute("TavernFurniture") and "Fine" or (math.min(balance,40).."/40g")).."  |  Patio: "..((p:GetAttribute("TavernExpansion") or 0)>0 and "Open" or (math.min(balance,80).."/80g"))
 local crew=p:GetAttribute("TavernStaff") or ""
 local owned={}
 for role in string.gmatch(crew,"[^,]+") do owned[string.match(role,"^%s*(.-)%s*$")]=true end
 local hired=0
 for i,role in ipairs(roles) do
  local name,cost=role[1],role[2]
  if owned[name] then hired+=1 end
  staffRows[i].Text=name.." | "..cost.."g | "..(owned[name] and "Hired" or (balance>=cost and "Affordable" or (cost-balance).."g needed"))
  staffRows[i].TextColor3=owned[name] and Color3.fromRGB(153,205,145) or (balance>=cost and gold or muted)
 end
 staffFunds.Text="Wallet "..balance.."g | Staff "..hired.."/5"
 staffGuide.Text=hired==5 and "All roles hired. Keep supplies and funds available." or "Hire at staff courtyard posts. Cook + Server automate food service."
 local staffMessage="Staff: "..(crew~="" and crew or "None hired")
 if staff.Text~=staffMessage then staff.Text=staffMessage staff.Parent.CanvasPosition=Vector2.zero end
 local message=p:GetAttribute("TavernNotice") or "Prepare an order"
 if notice.Text~=message then notice.Text=message notice.Parent.CanvasPosition=Vector2.zero end
 notice.TextColor3=(p:GetAttribute("TavernStock") or 0)<=0 and Color3.fromRGB(255,184,125) or gold
 if item and item~="" then hintText.Text="Serve your "..item.." to a waiting guest."
 elseif message:match("^Preparing ") then hintText.Text=message.." — stay near the station."
 elseif message:match("^Preparation cancelled") then hintText.Text=message
 elseif (p:GetAttribute("TavernStock") or 0)==0 then hintText.Text="Visit the supply crate to restock."
 elseif till>=5 then hintText.Text="Collect your earnings at the cashbox."
 elseif count==0 then hintText.Text="Check the kitchen order board, then prepare a guest order."
 elseif not p:GetAttribute("TavernFurniture") and balance>=40 then hintText.Text="Furniture upgrade ready: visit the building ledger."
 elseif (p:GetAttribute("TavernExpansion") or 0)==0 and balance>=80 then hintText.Text="Patio upgrade ready: visit the expansion ledger."
 else hintText.Text="Check orders, serve guests and grow your tavern." end
end
for _,key in ipairs({"TavernGold","TavernServed","TavernLevel","TavernHasAle","TavernInside","TavernCash","TavernStock","TavernItem","TavernNotice","TavernFurniture","TavernExpansion","TavernReputation","TavernStaff"}) do p:GetAttributeChangedSignal(key):Connect(update) end
storage.ChildAdded:Connect(function(child)
 if child.Name=="TavernPrototypeTravel" then remote=child update() end
end)
storage.ChildRemoved:Connect(function(child)
 if child==remote then remote=nil update() end
end)
remote=storage:FindFirstChild("TavernPrototypeTravel")
update()
