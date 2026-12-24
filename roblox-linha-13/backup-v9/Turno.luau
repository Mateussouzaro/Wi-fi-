local Players=game:GetService("Players")
local Tween=game:GetService("TweenService")
local Physics=game:GetService("PhysicsService")
local Run=game:GetService("RunService")
local R=game:GetService("ReplicatedStorage"):WaitForChild("Radio13")
local M=require(script.Parent:WaitForChild("Malha"))
local Rep=game:GetService("ReplicatedStorage")
local renderMonster=require(Rep:WaitForChild("Figura"))(true)
local room,host={},nil
local CAPACITY,REACH=3,11
local W=workspace
local T=W:WaitForChild("Trem")
local O=W:WaitForChild("Objetos")
local V=Vector3.new
local now=function() return W:GetServerTimeNow() end
local states,objects,doors,fuses={},{},{},{}
local phase,deadline,count,code,round,won,started="espera",0,0,"",0,0,0
local cop,node,nextNode,activeAt,heard,huntUntil,lastGoal,alarm,alarmEnd
local function center(n)
 local x,z=M.coords(n)
 return V(x*20,3,z*20)
end
local function cell(pos)
 if phase=="trem" and math.abs(pos.X-80)<4.8 and pos.Z>=170 and pos.Z<=172 then return 77 end
 return M.at(pos.X,pos.Z)
end
local function flat(p) return V(p.X,3,p.Z) end
local function attribute(k,v)
 if W:GetAttribute(k)~=v then W:SetAttribute(k,v) end
end
local function roomState()
 attribute("Vagas13",#room)
 attribute("Chefe13",host and host.UserId or 0)
 for p,s in pairs(states) do
  p:SetAttribute("Pronto13",table.find(room,p)~=nil)
 end
end
local function leaveRoom(player)
 local index=table.find(room,player)
 if index then table.remove(room,index) end
 host=room[1]
 roomState()
end
local function global()
 attribute("Fase13",phase)
 attribute("Prazo13",deadline)
 attribute("Fusiveis13",count)
 attribute("Senha13",count==3 and code or "")
 attribute("Rodada13",round)
end
local function broadcast(text,kind) R:FireAllClients("msg",text,kind) end
local function tell(p,text,kind) R:FireClient(p,"msg",text,kind) end
local function status(p,s)
 p:SetAttribute("Jogo13",s.mode)
 p:SetAttribute("Vidas13",s.lives)
 p:SetAttribute("Abrigo13",s.hidden or 0)
 p:SetAttribute("Fugas13",s.wins)
end
local function moveDoors(open)
 for part,info in pairs(doors) do
  Tween:Create(part,TweenInfo.new(1.1,Enum.EasingStyle.Sine),{CFrame=info[1]+V(open and info[2]*3.89 or 0,0,0)}):Play()
 end
 for _,p in ipairs(T:GetChildren()) do
  if p.Name=="Sinal" then p.Color=open and Color3.fromRGB(67,255,184) or Color3.fromRGB(242,54,43) end
 end
end
for _,name in ipairs({"PortaE","PortaD","VidroE","VidroD","BorrachaE","BorrachaD"}) do
 local door=T:WaitForChild(name)
 doors[door]={door.CFrame,name:sub(-1)=="E" and -1 or 1}
end
local onPrompt
local trainPrompt
local function addPrompt(parent,action,object,enabled)
 local prompt=Instance.new("ProximityPrompt")
 prompt.Name="Interagir13"
 prompt.ActionText=action
 prompt.ObjectText=object
 prompt.KeyboardKeyCode=Enum.KeyCode.E
 prompt.GamepadKeyCode=Enum.KeyCode.ButtonX
 prompt.RequiresLineOfSight=false
 prompt.MaxActivationDistance=REACH
 prompt.Exclusivity=Enum.ProximityPromptExclusivity.OnePerButton
 prompt.Enabled=enabled
 prompt.Parent=parent
 return prompt
end
local function register(name,kind)
 local obj=O:WaitForChild(name)
 local text, label
 if kind=="fuse" then text,label="Pegar","Fusível"
 elseif kind=="locker" then text,label="Esconder / sair","Armário"
 else text,label="Digitar senha","Central de energia" end
 local prompt=addPrompt(obj,text,label,false)
 objects[name]={obj=obj,kind=kind,pos=obj.Position,id=cell(obj.Position),prompt=prompt}
 prompt.Triggered:Connect(function(p) if onPrompt then onPrompt(p,name) end end)
end
for i=1,9 do register("F"..i,"fuse") end
for i=1,8 do register("H"..i,"locker") end
register("Central","panel")
local boardSpot=Instance.new("Part")
boardSpot.Name="Embarque"
boardSpot.Size=V(2,2,2)
boardSpot.CFrame=CFrame.new(80,4,169)
boardSpot.Anchored=true
boardSpot.Transparency=1
boardSpot.CanCollide=false
boardSpot.CanTouch=false
boardSpot.CanQuery=false
boardSpot.Parent=T
trainPrompt=addPrompt(boardSpot,"Embarcar","Último trem",false)
trainPrompt.Triggered:Connect(function(p) if onPrompt then onPrompt(p,"Embarque") end end)
local function showFuses()
 for name,o in pairs(objects) do
  if o.kind=="fuse" then
   o.obj.Transparency=fuses[name] and 0 or 1
   o.prompt.Enabled=phase=="busca" and fuses[name]==true
  elseif o.kind=="locker" then
   o.prompt.Enabled=phase=="busca" or phase=="painel" or phase=="trem"
  else o.prompt.Enabled=phase=="painel" end
 end
 trainPrompt.Enabled=phase=="trem"
end
local function body(p)
 local ch=p.Character
 local h=ch and ch:FindFirstChildOfClass("Humanoid")
 local r=ch and ch:FindFirstChild("HumanoidRootPart")
 if h and r and h.Health>0 then return r,h end
end
local function protect(p,s,seconds)
 s.hidden=nil s.guard=now()+seconds s.run=false s.stamina=100 s.locked=false
 local r,h=body(p)
 if r then
  r.Anchored=false
  r.CFrame=CFrame.lookAt(V(80+math.random(-3,3),3.6,158),V(80,3.6,140))
  r.AssemblyLinearVelocity=V(0,0,0)
  h.WalkSpeed=s.mode=="ativo" and 13 or 0
 end
 status(p,s)
end
local function release(p,s)
 s.hidden=nil s.lockout=now()+5
 local r=body(p)
 if r then r.Anchored=false end
 status(p,s)
end
local function out(p,s,mode)
 s.mode=mode s.hidden=nil s.run=false
 if mode=="livre" then
  won=won+1 s.wins=s.wins+1
  p:SetAttribute("Tempo13",math.floor(now()-started))
 end
 protect(p,s,0)
end
local function start(t)
 round=round+1 started=t deadline=t+420 phase="busca" count=0 won=0
 local list
 list,code=M.roll(math.random)
 fuses={}
 for _,i in ipairs(list) do fuses["F"..i]=true end
 showFuses()
 node=M.index(4,7) cop=center(node) nextNode=nil
 heard=nil huntUntil=0 lastGoal=nil alarm=nil alarmEnd=0 activeAt=t+3
 renderMonster(0,cop,V(80,3,158),t)
 moveDoors(false) global()
end
local function endRound(t)
 phase="fim" deadline=t+8
 showFuses()
 renderMonster(0,nil,nil,t)
 for p,s in pairs(states) do
  if s.mode=="ativo" then out(p,s,"perdeu") end
 end
 attribute("Total13",won) global()
end
local function playing() return phase=="busca" or phase=="painel" or phase=="trem" end
local function wake(pos,t)
 activeAt=math.min(activeAt,t+1.5) alarm=cell(pos) alarmEnd=t+8
end
local function interact(p,s,r,name,value,t)
 if s.hidden then release(p,s) return end
 if name=="Embarque" and phase=="trem" then
  if math.abs(r.Position.X-80)<=5.5 and math.abs(r.Position.Z-169)<=7 and math.abs(r.Position.Y-4)<5 then
   out(p,s,"livre") broadcast("Um passageiro escapou!","ok")
  end
  return
 end
 if type(name)~="string" or #name>12 then return end
 local o=objects[name]
 if not o or not o.prompt.Enabled or cell(r.Position)~=o.id or (o.pos-r.Position).Magnitude>REACH then return end
 if o.kind=="locker" then
  if t<s.lockout then tell(p,"Espere um instante para se esconder") return end
  s.hidden=t+12 s.run=false r.Anchored=true status(p,s)
  tell(p,"Fique em silêncio • 12 segundos","hide")
 elseif o.kind=="fuse" and phase=="busca" and fuses[name] then
  fuses[name]=nil count=count+1
  phase=M.advance(count)
  showFuses() global() wake(o.pos,t)
  if count==1 then broadcast("O Cobrador acordou. Ele ouve a corrida.","wake")
  elseif count==3 then broadcast("Senha  "..code.."   •   Vá à Central","ok")
  else broadcast("Segundo fusível • falta um","ok") end
 elseif o.kind=="panel" and phase=="painel" then
  if value==nil then R:FireClient(p,"central") return end
  if type(value)~="string" or not value:match('^%d%d%d$') or t<s.nextCode then return end
  s.nextCode=t+1
  if M.unlock(phase,code,value,(o.pos-r.Position).Magnitude) then
   phase="trem" deadline=math.min(deadline+30,t+85)
   showFuses() global() moveDoors(true) wake(o.pos,t)
   broadcast("Portas abertas! Entre no vagão.","train")
  else
   wake(o.pos,t) tell(p,"Senha errada. Ele ouviu!","wake")
  end
 end
end
onPrompt=function(p,name)
 local s=states[p]
 local t=now()
 if not s or s.mode~="ativo" or not playing() or t>=deadline or t<s.cool then return end
 local r=body(p)
 if not r then return end
 s.cool=t+.24
 interact(p,s,r,name,nil,t)
end
R.OnServerEvent:Connect(function(p,cmd,name,value)
 local s=states[p]
 local t=now()
 if not s or type(cmd)~="string" or #cmd>10 or t<s.nextInput then return end
 s.nextInput=t+.045
 if cmd=="entrar" and s.mode=="menu" then
  if phase~="espera" then tell(p,"Aguarde a próxima viagem.") return end
  if table.find(room,p) then return end
  if #room>=CAPACITY then tell(p,"Sala cheia: 3/3.") return end
  table.insert(room,p)
  host=room[1]
  roomState()
  return
 elseif cmd=="sair" and phase=="espera" then
  leaveRoom(p)
  return
 elseif cmd=="partir" and p==host and phase=="espera" then
  if #room==0 then return end
  for _,passenger in ipairs(room) do
   if not body(passenger) then tell(p,"Espere todos carregarem antes de partir.") return end
  end
  start(t)
  for _,passenger in ipairs(room) do
   local member=states[passenger]
   member.mode="ativo" member.lives=2 member.lockout=0
   protect(passenger,member,7)
   tell(passenger,"Procure os fusíveis. O Cobrador já está na estação.","wake")
  end
  room={} host=nil roomState()
  return
 end
 local r=body(p)
 if not r then return end
 if s.mode~="ativo" or not playing() or t>=deadline then return end
 if cmd=="run" and not s.hidden and type(name)=="boolean" then
  s.run=name and not s.locked
 elseif cmd=="usar" and t>=s.cool then
  s.cool=t+.24
  interact(p,s,r,name,value,t)
 end
end)
pcall(function() Physics:RegisterCollisionGroup("Passageiros13") end)
Physics:CollisionGroupSetCollidable("Passageiros13","Passageiros13",false)
local function join(p)
 if states[p] then return end
 local s={mode="menu",wins=0,lives=2,stamina=100,run=false,cool=0,guard=0,nextInput=0,nextCode=0,lockout=0}
 states[p]=s status(p,s) p:SetAttribute("Pronto13",false)
 local function spawn(ch)
  local function filter(obj)
   if obj:IsA("BasePart") then obj.CollisionGroup="Passageiros13" end
  end
  ch.DescendantAdded:Connect(filter)
  for _,v in ipairs(ch:GetDescendants()) do filter(v) end
  local h=ch:WaitForChild("Humanoid",10)
  if not h or not ch:WaitForChild("HumanoidRootPart",10) or states[p]~=s or ch~=p.Character then return end
  h.JumpPower=0 h.JumpHeight=0 h.AutoJumpEnabled=false
  h.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None
  protect(p,s,7)
  h.Died:Connect(function()
   if states[p]==s and s.mode=="ativo" and p.Character==ch then
    s.lives=math.max(0,s.lives-1)
    if s.lives==0 then out(p,s,"perdeu") else s.hidden=nil status(p,s) end
   end
  end)
 end
 p.CharacterAdded:Connect(spawn)
 if p.Character then task.spawn(spawn,p.Character) end
end
Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(function(p) states[p]=nil leaveRoom(p) end)
for _,p in ipairs(Players:GetPlayers()) do join(p) end
local params=RaycastParams.new()
params.FilterType=Enum.RaycastFilterType.Include
params.FilterDescendantsInstances={W.Estacao,T,O}
params.RespectCanCollide=true
local function clear(a,b)
 return (a-b).Magnitude<.1 or W:Raycast(a,b-a,params)==nil
end
local function guidance(pos,id)
 local best,goal,point=999
 local function try(k,v)
  local _,dist=M.route(id,k)
  if dist<best then goal=k point=v best=dist end
 end
 if phase=="busca" then
  for name in pairs(fuses) do local o=objects[name] try(o.id,o.pos) end
 elseif phase=="painel" then try(objects.Central.id,objects.Central.pos)
 else try(77,V(80,3,175)) end
 if goal==id then return point end
 local nextId=M.route(id,goal)
 if nextId then
  local target=center(nextId)
  if clear(pos,target) then return target end
  return center(id)
 end
end
-- O monstro sempre termina a aresta atual antes de mudar de caminho.
local function advance(dt,t,visible)
 local goal
 if t<huntUntil then goal=heard elseif t<alarmEnd then goal=alarm end
 if not goal then
  if not lastGoal or lastGoal==node then lastGoal=M.cells[math.random(#M.cells)] end
  goal=lastGoal
 end
 local speed=(visible and 15.6 or 8.8)+count*.84
 local dest
 if not nextNode and goal~=node then nextNode=M.route(node,goal) end
 if nextNode then dest=center(nextNode)
 elseif visible and cell(visible)==node then dest=visible
 else dest=center(node) end
 local dir=dest-cop
 if dir.Magnitude<=speed*dt then
  cop=dest
  if nextNode then node=nextNode nextNode=nil end
 elseif dir.Magnitude>.001 then
  cop=cop+dir.Unit*speed*dt
 end
end
local function capture(p,s)
 s.lives=s.lives-1
 R:FireClient(p,"susto",s.lives)
 if s.lives<=0 then out(p,s,"perdeu") else protect(p,s,10) end
end
local function step(dt,t)
 if phase=="espera" then return end
 if phase=="fim" then
  if t>=deadline then
   phase="espera" deadline=0 count=0 fuses={} showFuses() moveDoors(false)
   for p,s in pairs(states) do s.mode="menu" protect(p,s,0) end
   global()
  end
  return
 end
 local live,best,seen,nearestPlayer,nearDist=0,1000,nil,nil,math.huge
 local awake=t>=activeAt
 local viewers={}
 for p,s in pairs(states) do
  if s.mode=="ativo" then
   live=live+1
   local r,h=body(p)
   if r then
    local pos=flat(r.Position)
    local id=cell(pos)
    -- A soleira aberta termina fora da malha. O embarque ainda conta como plataforma.
    if phase=="trem" and math.abs(pos.X-80)<4.8 and pos.Z>172 and pos.Z<182 and r.Position.Y<11 and r.Position.Y>0 then
     out(p,s,"livre") broadcast("Um passageiro escapou!","ok")
    elseif not id or math.abs(r.Position.Y-4)>11 then protect(p,s,4)
    else
     if s.hidden and t>=s.hidden then release(p,s) end
     local moving=V(r.AssemblyLinearVelocity.X,0,r.AssemblyLinearVelocity.Z).Magnitude>2
     local running=s.run and not s.hidden and not s.locked
     if running and moving then s.stamina=math.max(0,s.stamina-dt*18)
     else s.stamina=math.min(100,s.stamina+dt*11) end
     if s.stamina<=0 then s.locked=true s.run=false end
     if s.stamina>32 then s.locked=false end
     local speed=s.hidden and 0 or (running and 22 or 13)
     if h.WalkSpeed~=speed then h.WalkSpeed=speed end
     local d=(cop-pos).Magnitude
     if not s.hidden and d<nearDist then nearestPlayer,nearDist=pos,d end
     local noise=running and moving
     local seenNow=false
     if awake and not s.hidden and t>=s.guard then
      seenNow=d<50 and clear(cop,pos)
      local score=seenNow and d or (noise and d<95 and d+60 or 1001)
      if score<best then
       best=score seen=seenNow and pos or nil heard=id huntUntil=t+4
      end
      if d<4.35 and seenNow then capture(p,s) end
     end
     if s.mode=="ativo" then
      viewers[p]={pos,id,s,seenNow}
     end
    end
   end
  end
 end
 if live==0 or t>=deadline then endRound(t) return end
 if awake then advance(dt,t,seen) end
 renderMonster(dt,cop,nearestPlayer,t)
 for p,v in pairs(viewers) do
  local s=v[3]
  R:FireClient(p,"pulso",cop,guidance(v[1],v[2]),math.floor(s.stamina),s.run,v[4],s.guard)
 end
end
showFuses() global() roomState()
local elapsed=0
Run.Heartbeat:Connect(function(dt)
 elapsed=elapsed+dt
 if elapsed>=.095 then
  local tick=math.min(elapsed,.24) elapsed=0
  step(tick,now())
 end
end)
