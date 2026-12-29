-- Modelo articulado local. A posição e as capturas ficam no servidor.
local rig=game.ReplicatedStorage:WaitForChild("Cobrador")
local CF,V=CFrame.new,Vector3.new
local function rotate(pos,rx,rz)
 return CF(pos)*CFrame.Angles(rx,0,rz)*CF(-pos)
end
return function(onServer)
 local model=rig:Clone()
 model.Name="O Cobrador"
 if onServer then
  model.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
  local lamp=Instance.new("Part")
  lamp.Name="LuzVermelha"
  lamp.Size=V(.2,.2,.2) lamp.Transparency=1 lamp.Anchored=true
  lamp.CanCollide=false lamp.CanQuery=false lamp.CanTouch=false
  lamp.CFrame=CF(0,7.4,-.8) lamp.Parent=model
  local glow=Instance.new("PointLight")
  glow.Color=Color3.fromRGB(252,55,41) glow.Brightness=1.3 glow.Range=13 glow.Parent=lamp
 end
 local parts={}
 for _,v in ipairs(model:GetChildren()) do
  if v:IsA("BasePart") then parts[v]=v.CFrame end
 end
 local last,dir,step,current=nil,V(0,0,1),0,nil
 local function render(dt,pos,player,t,low)
  if not pos or (not onServer and (not player or (player-pos).Magnitude>115)) then
   model.Parent=nil last=nil current=nil
   return
  end
  if not last then last=pos current=pos end
  local movement=pos-last
  local length=movement.Magnitude
  if player and (player-pos).Magnitude<28 and (player-pos).Magnitude>.01 then
   dir=(player-pos).Unit
  elseif length>.01 then dir=movement.Unit end
  last=pos
  step=step+math.min(2,length)*.56
  current=current:Lerp(pos,1-math.exp(-18*dt))
  local at=V(current.X,.06+.18*math.abs(math.sin(step))+.07*math.sin(t*3),current.Z)
  local base=CFrame.lookAt(at,at+dir)
  local wave=math.sin(step)*.66
  local map={torax=base,
    rosto=base*rotate(V(0,7.1,0),.06*math.sin(2*t),.22+.12*math.sin(t*3.5)),
    A=base*rotate(V(-1.35,6.3,0),wave+.17,-.15),
    B=base*rotate(V(1.35,6.3,0),.17-wave,.15),
    C=base*rotate(V(-.65,3.65,0),-wave,0),
    D=base*rotate(V(.65,3.65,0),wave,0)}
  for v,origin in pairs(parts) do v.CFrame=(map[v.Name] or base)*origin end
  if not model.Parent then model.Parent=workspace end
 end
 return render
end
