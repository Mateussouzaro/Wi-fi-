local players=game:GetService("Players")
local p=players.LocalPlayer
local is=game:GetService("UserInputService")
local run=game:GetService("RunService")
local soundService=game:GetService("SoundService")
local light=game:GetService("Lighting")
local rs=game:GetService("ReplicatedStorage")
local radio=rs:WaitForChild("Radio13")
local social=game:GetService("SocialService")
local V,U,CF,C=Vector3.new,UDim2.new,CFrame.new,Color3.fromRGB
local mint,amber,rust,paper,ink=C(112,243,215),C(255,179,69),C(255,90,79),C(233,231,211),C(12,21,26)
local function new(class,parent,props)
 local o=Instance.new(class)
 for k,v in pairs(props or {}) do o[k]=v end
 o.Parent=parent return o
end
local function attr(name) return workspace:GetAttribute(name.."13") end
local function mine(name) return p:GetAttribute(name.."13") end
local function mode() return mine("Jogo") or "menu" end
local function isLive() return mode()=="ativo" end
local function timeLeft(t)
 local s=math.max(0,math.ceil(t))
 return string.format("%02d:%02d",math.floor(s/60),s%60)
end
local gui=new("ScreenGui",p:WaitForChild("PlayerGui"),{Name="Linha13",ResetOnSpawn=false,DisplayOrder=5,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
local function box(parent,x,y,col,a)
 return new("Frame",parent,{Position=x,Size=y,BorderSizePixel=0,BackgroundColor3=col or ink,BackgroundTransparency=a or 0})
end
local function panel(parent,pos,w,h,col,a)
 return box(parent,pos,U(0,w,0,h),col,a)
end
local function whole(parent,col,a)
 return box(parent,U(),U(1,0,1,0),col,a)
end
local function txt(parent,pos,w,h,text,sz,col,btn)
 local t=new(btn and "TextButton" or "TextLabel",parent,{Position=pos,Size=U(0,w,0,h),
  Text=text,Font=Enum.Font.GothamBold,TextSize=sz,TextColor3=col or paper,TextWrapped=true,
  BackgroundColor3=ink,BackgroundTransparency=btn and .04 or 1,BorderSizePixel=0})
 if btn then
  new("UICorner",t,{CornerRadius=UDim.new(0,5)})
  new("UIStroke",t,{Color=col or paper,Thickness=1.15,Transparency=.45,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
 end
 return t
end
local function btn(par,pos,w,h,str,col,fn)
 local button=txt(par,pos,w,h,str,14,col,true)
 button.Activated:Connect(fn)
 return button
end
local function scale(o)
 return new("UIScale",o,{Scale=1})
end
local function centered(o) o.AnchorPoint=Vector2.new(.5,.5) return o end
local reduced=false
local muted=false
local low=is.TouchEnabled
light.ClockTime=.22
light.Ambient=C(69,73,85)
light.OutdoorAmbient=C(65,71,78)
light.FogColor=C(21,30,36)
light.FogStart=16 light.FogEnd=110
local correction=new("ColorCorrectionEffect",light,{Contrast=.09,Saturation=-.2,TintColor=C(221,237,239)})
local bloom=new("BloomEffect",light,{Threshold=1.32,Size=18,Intensity=.34})
local function quality() bloom.Enabled=not low light.GlobalShadows=not low end
quality()
local group=new("SoundGroup",soundService,{Name="Linha13",Volume=.82})
local function snd(path,vol,pitch)
 return new("Sound",soundService,{SoundId="rbxasset://sounds/"..path,SoundGroup=group,Volume=vol,PlaybackSpeed=pitch})
end
local samples={
 ok=snd("electronicpingshort.wav",.44,1.08),
 hide=snd("action_get_up.mp3",.35,.61),
 wake=snd("impact_water.mp3",.52,.45),
 train=snd("electronicpingshort.wav",.45,.56),
 foot=snd("action_footsteps_plastic.mp3",.32,.46),
 shock=snd("action_jump.mp3",.55,.42)}
local function play(key)
 local a=samples[key]
 if a and not muted then a:Stop() a:Play() end
end
local controls=whole(gui,ink,1)
local curtain=whole(controls,C(3,12,15),.12)
for i=0,5 do
 local slits=box(curtain,U(0,0,i/6,0),U(1,0,.114,0),C(4,8,10),.04)
end
curtain.Visible=false
local bar=panel(controls,U(0,9,0,6),267,80,ink,.12)
local barScale=scale(bar)
panel(bar,U(),4,80,amber)
local top=txt(bar,U(0,9,0,2),249,21,"",13,amber)
local quest=txt(bar,U(0,9,0,22),249,30,"",15,paper)
local lines={}
for i,name in ipairs({"LUZ","FÔLEGO"}) do
 txt(bar,U(0,10+(i-1)*118,0,52),67,21,name,11,i==1 and amber or mint)
 local bg=panel(bar,U(0,74+(i-1)*118,0,60),63,6,C(55,72,75))
 lines[i]=panel(bg,U(),63,6,i==1 and amber or mint)
end
local hint=centered(txt(controls,U(.5,0,.68,0),304,38,"",15,paper))
hint.BackgroundTransparency=.12 hint.Visible=false
local hintScale=scale(hint)
local pointer=centered(txt(controls,U(.5,0,.29,0),55,45,"▲",31,amber))
local distance=centered(txt(controls,U(.5,0,.29,28),132,20,"GUIA",12,paper))
local warning=centered(txt(controls,U(.5,0,.81,0),180,24,"",13,rust))
local actions=panel(controls,U(1,-9,.44,0),107,157,ink,1)
actions.AnchorPoint=Vector2.new(1,.5)
local actionScale=scale(actions)
local switched=true
local battery=100
local canRun=false
local guide=true
local function toggle()
 if isLive() and battery>4 then switched=not switched end
end
local function sprint()
 if isLive() then radio:FireServer("run",not canRun) end
end
local torch=btn(actions,U(),107,46,"LUZ",amber,toggle)
local fast=btn(actions,U(0,0,0,54),107,46,"CORRER",mint,sprint)
local nav=btn(actions,U(0,0,0,108),107,46,"GUIA",paper,function() guide=not guide end)
local board=centered(panel(gui,U(.5,0,.5,0),278,292,ink,.02))
local boardScale=scale(board)
board.Visible=false
local pin=""
local display=txt(board,U(0,0,0,6),278,36,"",17,amber)
local digits=txt(board,U(0,0,0,42),278,34,"",22,mint)
local function close()
 pin="" board.Visible=false
end
local function digit(s)
 if not board.Visible then return end
 pin=pin..s
 play("ok")
 if #pin==3 then
  radio:FireServer("usar","Central",pin)
  close()
 end
end
for i=1,9 do
 local s=tostring(i)
 btn(board,U(0,12+((i-1)%3)*86,0,82+math.floor((i-1)/3)*51),80,44,s,paper,function() digit(s) end)
end
local back=btn(board,U(0,13,0,239),252,42,"FECHAR",rust,close)
back.Modal=true
local function showBoard()
 if not isLive() or attr("Fase")~="painel" then return end
 pin="" board.Visible=true
 display.Text="SENHA    "..(attr("Senha") or "")
end
local function use()
 if isLive() and (mine("Abrigo") or 0)>0 then radio:FireServer("usar","sair") end
end
local useBtn=centered(btn(controls,U(.5,0,.86,0),190,52,"USAR",mint,use))
useBtn.Visible=false
local useSize=scale(useBtn)
local menu=whole(gui,ink,.53)
local ticket=centered(panel(menu,U(.5,0,.5,0),354,305,C(14,24,29),.05))
local ticketScale=scale(ticket)
panel(ticket,U(),354,4,amber)
panel(ticket,U(0,14,0,18),47,47,amber)
txt(ticket,U(0,14,0,18),47,47,"13",28,ink)
local title=txt(ticket,U(0,66,0,12),275,40,"ÚLTIMO TREM",29,paper)
local subtitle=txt(ticket,U(0,66,0,47),270,23,"PLATAFORMA   •   00:13",14,amber)
for i=0,21 do panel(ticket,U(0,16+i*15,0,78),8,1,C(93,101,97)) end
local copy=txt(ticket,U(0,18,0,84),318,80,"",15,paper)
local function queued() return mine("Pronto")==true end
local function isHost() return attr("Chefe")==p.UserId end
local function lobbyAction()
 if mode()~="menu" or attr("Fase")~="espera" then return end
 if not queued() then radio:FireServer("entrar")
 elseif isHost() then radio:FireServer("partir")
 else radio:FireServer("sair") end
end
local enter=btn(ticket,U(0,16,0,171),166,49,"ENTRAR",ink,lobbyAction)
enter.Modal=true enter.BackgroundColor3=amber enter.TextSize=15
local inviting=false
local inviteNote=0
local invite=btn(ticket,U(0,190,0,171),148,49,"CONVIDAR",mint,function()
 if inviting or attr("Fase")~="espera" then return end
 inviting=true
 task.spawn(function()
  local ok,can=pcall(social.CanSendGameInviteAsync,social,p)
  if ok and can then pcall(social.PromptGameInvite,social,p)
  else
   copy.Text="Convite indisponível aqui. Seus amigos podem entrar pelo seu perfil no jogo publicado."
   inviteNote=os.clock()+6
  end
  inviting=false
 end)
end)
local leave=btn(ticket,U(0,239,0,57),100,23,"SAIR DA SALA",rust,function() radio:FireServer("sair") end)
local quiet,fx,audio
quiet=btn(ticket,U(0,16,0,232),149,45,"SUSTO NORMAL",paper,function()
 reduced=not reduced quiet.Text=reduced and "SUSTO LEVE" or "SUSTO NORMAL"
end)
fx=btn(ticket,U(0,172,0,232),87,45,low and "LEVE" or "ALTO",paper,function()
 low=not low quality() fx.Text=low and "LEVE" or "ALTO"
end)
audio=btn(ticket,U(0,266,0,232),72,45,"SOM",paper,function()
 muted=not muted group.Volume=muted and 0 or .82 audio.Text=muted and "MUDO" or "SOM"
end)
txt(ticket,U(0,12,0,280),330,22,"TERROR   /   SONS E SUSTOS REPENTINOS",10,C(175,182,177))
local shock=whole(gui,C(20,7,6),0)
local vp=new("ViewportFrame",shock,{Size=U(1,0,1,0),BackgroundTransparency=1,Ambient=C(179,108,72),LightColor=C(255,213,151),LightDirection=V(-.3,-.5,1)})
local scareModel=rs.Cobrador:Clone()
scareModel.Parent=vp
local eye=new("Camera",vp,{FieldOfView=54})
vp.CurrentCamera=eye
local shockText=centered(txt(shock,U(.5,0,.8,0),290,52,"",20,paper))
shock.Visible=false
local function resize()
 local wh=gui.AbsoluteSize
 local fit=math.clamp(math.min((wh.X-16)/354,(wh.Y-12)/305),.54,1.28)
 ticketScale.Scale=fit boardScale.Scale=fit
 actionScale.Scale=math.clamp(math.min(wh.Y/392,wh.X/455),.74,1.16)
 barScale.Scale=math.clamp(math.min(wh.Y/370,wh.X/370),.73,1.15)
 hintScale.Scale=math.clamp(wh.X/430,.75,1)
 useSize.Scale=math.clamp(math.min(wh.X/580,wh.Y/370),.7,1.2)
 pointer.Position=U(.5,0,.34,0) distance.Position=U(.5,0,.34,27)
 warning.Position=U(.5,0,.56,0)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
resize()
-- Os passageiros sem bilhete em uso não ocupam a plataforma visualmente.
local function passengers(other)
 if other==p then return end
 local function refresh()
  local ch=other.Character
  if not ch then return end
  local off=other:GetAttribute("Jogo13")~="ativo" or (other:GetAttribute("Abrigo13") or 0)>0
  for _,piece in ipairs(ch:GetDescendants()) do
   if piece:IsA("BasePart") then piece.LocalTransparencyModifier=off and 1 or 0 end
  end
 end
 other:GetAttributeChangedSignal("Jogo13"):Connect(refresh)
 other:GetAttributeChangedSignal("Abrigo13"):Connect(refresh)
 other.CharacterAdded:Connect(function() task.delay(.6,refresh) end)
 other.CharacterAdded:Connect(function() task.delay(3,refresh) end)
 refresh()
end
players.PlayerAdded:Connect(passengers)
for _,o in ipairs(players:GetPlayers()) do passengers(o) end
local function updateMode()
 controls.Visible=isLive() menu.Visible=not controls.Visible close()
 correction.TintColor3=C(221,237,239)
 local cam=workspace.CurrentCamera
 if not cam then return end
 if isLive() then
  cam.CameraType=Enum.CameraType.Custom
  local h=p.Character and p.Character:FindFirstChildOfClass("Humanoid")
  if h then cam.CameraSubject=h end
  p.CameraMode=Enum.CameraMode.LockFirstPerson
  battery=100 switched=true
 else
  p.CameraMode=Enum.CameraMode.Classic
  cam.CameraType=Enum.CameraType.Scriptable
  is.MouseBehavior=Enum.MouseBehavior.Default
 end
end
p:GetAttributeChangedSignal("Jogo13"):Connect(updateMode)
p.CharacterAdded:Connect(function(ch)
 ch:WaitForChild("Humanoid",10)
 task.defer(updateMode)
end)
updateMode()
local panelPart=workspace:WaitForChild("Objetos"):WaitForChild("Central")
local function menuText(phase,left)
 local m=mode()
 local waiting=phase=="fim"
 local n=mine("Fugas") or 0
 invite.Visible=m=="menu" and phase=="espera"
 leave.Visible=invite.Visible and queued() and isHost()
 if m=="menu" then
  title.Text="ÚLTIMO TREM"
  subtitle.Size=U(0,leave.Visible and 165 or 270,0,23)
  subtitle.Text=phase=="espera" and string.format("SALA COOP  •  %d/3",attr("Vagas") or 0) or "VIAGEM EM ANDAMENTO"
  if os.clock()>=inviteNote then
   if phase~="espera" then copy.Text="Aguarde a próxima viagem para entrar na sala."
   elseif queued() and isHost() then copy.Text="Você lidera a sala. Convide até dois amigos. Quando estiverem prontos, toque em COMEÇAR."
   elseif queued() then copy.Text="Você está na sala. Aguarde o líder começar a viagem."
   else copy.Text="Entre na sala ou convide seus amigos. Dá para jogar sozinho, em dupla ou em trio." end
  end
  if phase~="espera" then enter.Text="AGUARDE"
  elseif not queued() then enter.Text="ENTRAR NA SALA"
  elseif isHost() then enter.Text="COMEÇAR"
  else enter.Text="SAIR DA SALA" end
 elseif m=="livre" then
  subtitle.Size=U(0,270,0,23)
  title.Text="VOCÊ ESCAPOU"
  subtitle.Text=timeLeft(mine("Tempo") or 0).."   /   FUGAS   "..n
  copy.Text="O trem partiu com uma sombra a mais.\nSua passagem ficou marcada para sempre."
 else
  subtitle.Size=U(0,270,0,23)
  title.Text="FIM DA LINHA"
  subtitle.Text="LINHA 13   /   FUGAS   "..n
  copy.Text="Tente andar em silêncio. A luz ciano indica um armário. Só corra para fugir."
 end
 if m~="menu" and not waiting then
  subtitle.Text=phase=="trem" and "EQUIPE   /   PORTAS ABERTAS" or ("EQUIPE   /   "..(attr("Fusiveis") or 0).." DE 3 FUSÍVEIS")
 end
 if waiting then
  subtitle.Text=string.format("EMBARQUES   %d    /    SUAS FUGAS   %d",attr("Total") or 0,n)
  enter.Text="NOVA VIAGEM EM  "..math.ceil(left).."s"
 elseif m~="menu" then enter.Text="EQUIPE NA ESTAÇÃO    "..timeLeft(left) end
 enter.Active=m=="menu" and phase=="espera"
end
local function updateInteraction(pos,hidden)
 if board.Visible and (panelPart.Position-pos).Magnitude>11.2 then close() end
 useBtn.Text="SAIR DO ABRIGO"
 useBtn.Visible=hidden>0 and not board.Visible
end
local keys={One=1,Two=2,Three=3,Four=4,Five=5,Six=6,Seven=7,Eight=8,Nine=9}
is.InputBegan:Connect(function(input,busy)
 if busy or is:GetFocusedTextBox() then return end
 local k=input.KeyCode.Name
 if board.Visible then
  if keys[k] then digit(tostring(keys[k])) elseif k=="E" then close() end
  return
 end
 if k=="Return" and mode()=="menu" then lobbyAction()
 elseif k=="LeftShift" and isLive() then sprint()
 elseif k=="E" and (mine("Abrigo") or 0)>0 then use()
 elseif k=="F" then toggle()
 elseif k=="G" then guide=not guide end
end)
local hunted,at,energy,seen,safe=nil,nil,100,false,0
local untilMsg,shockAt,footAt=0,-10,0
radio.OnClientEvent:Connect(function(op,a,b,c,d,e,f)
 if op=="pulso" then
  hunted=a at=b energy=c canRun=d seen=e safe=f
 elseif op=="central" then
  showBoard()
 elseif op=="msg" then
  hint.Text=a untilMsg=os.clock()+3.3
  play(b)
 elseif op=="susto" then
  close() shockAt=os.clock()
  shockText.Text=a==1 and "ÚLTIMA CHANCE" or "PASSAGEM ENCERRADA"
  if not reduced then play("shock") end
 end
end)
local source=new("Part",workspace,{Name="Lanterna",Transparency=1,CanCollide=false,CanQuery=false,CanTouch=false,Anchored=true,CastShadow=false,Size=V(.2,.2,.2)})
local cone=new("SpotLight",source,{Brightness=4.2,Color=C(255,237,198),Range=54,Angle=62,Face=Enum.NormalId.Front,Shadows=false})
local lastUi=0
local function cabin(t)
 local v=workspace.CurrentCamera
 local base=V(86+math.sin(t*.19)*2,5.35,152)
 local focus=V(79,5,170)
 if mode()~="menu" and attr("Fase")~="fim" then
  for _,o in ipairs(players:GetPlayers()) do
   if o:GetAttribute("Jogo13")=="ativo" and o.Character then
    local r=o.Character:FindFirstChild("HumanoidRootPart")
    if r then
     local pt=r.Position
     base=V(math.floor(pt.X/20+.5)*20+3,11,math.floor(pt.Z/20+.5)*20+5)
     focus=pt
     if (focus-base).Magnitude<.1 then focus=focus+V(0,-2,0) end
     break
    end
   end
  end
 end
 v.CFrame=CFrame.lookAt(base,focus)
 v.Focus=CF(focus)
end
run:BindToRenderStep("Viagem13",Enum.RenderPriority.Camera.Value+2,function(dt)
 local cam=workspace.CurrentCamera
 if not cam then return end
 local t=os.clock()
 local diff=t-shockAt
 local wall=workspace:GetServerTimeNow()
 local active=isLive()
 local phase=attr("Fase") or "espera"
 local left=math.max(0,(attr("Prazo") or 0)-wall)
 local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
 local hidden=mine("Abrigo") or 0
 shock.Visible=diff<(reduced and .63 or 1.24)
 if shock.Visible then
  vp.Visible=not reduced
  eye.CFrame=CFrame.lookAt(V(0,8.1,-(3.4+5*math.exp(-diff*7))),V(0,8.1,0))
 end
 if not active then
  cam.CameraType=Enum.CameraType.Scriptable
  cabin(t)
  cone.Enabled=false
  if t-lastUi>.12 then lastUi=t menuText(phase,left) end
  return
 end
 if not root then cone.Enabled=false return end
 local pos=root.Position
 source.CFrame=cam.CFrame*CF(.18,-.15,-.35)
 cone.Enabled=switched and hidden==0
 if cone.Enabled then
  battery=math.max(0,battery-dt*2.35)
  if battery<=0 then switched=false end
 else battery=math.min(100,battery+dt*5.6) end
 if t-lastUi<.07 then return end
 lastUi=t
 local danger=hunted and (hunted-pos).Magnitude or 900
 local closeBy=danger<32
 if danger<46 and t>footAt then
  samples.foot.Volume=.15+.4*(1-danger/46) play("foot") footAt=t+(closeBy and .51 or .87)
 end
 curtain.Visible=hidden>0
 updateInteraction(pos,hidden)
 digits.Text=pin..string.rep(" _",3-#pin)
 top.Text=string.format("LINHA 13    /    %s    /    %d VIDAS",timeLeft(left),mine("Vidas") or 2)
 top.TextColor3=left<45 and rust or amber
 if hidden>0 then
  quest.Text="Escondido   •   "..math.max(0,math.ceil(hidden-wall)).." s"
 elseif phase=="painel" then quest.Text="Central   /   senha "..(attr("Senha") or "")
 elseif phase=="trem" then quest.Text="Entre no vagão aberto"
 else quest.Text="Fusíveis encontrados    "..(attr("Fusiveis") or 0).." / 3" end
 lines[1].Size=U(battery/100,0,1,0)
 lines[2].Size=U(energy/100,0,1,0)
 if board.Visible then is.MouseBehavior=Enum.MouseBehavior.Default end
 actions.Visible=hidden==0 and not board.Visible
 hint.Visible=t<untilMsg and not board.Visible
 torch.Text=(is.TouchEnabled and "" or "F  ")..(switched and "APAGAR" or "ACENDER")
 fast.Text=(is.TouchEnabled and "" or "⇧  ")..(canRun and "ANDAR" or "CORRER")
 nav.Text=(is.TouchEnabled and "" or "G  ")..(guide and "GUIA ON" or "GUIA OFF")
 warning.Text=hidden>0 and "" or safe>wall and "PROTEÇÃO  "..math.ceil(safe-wall).." s" or seen and "ELE TE VIU" or closeBy and "PASSOS PERTO" or ""
 correction.TintColor3=seen and not reduced and C(255,185,175) or C(221,237,239)
 pointer.Visible=guide and at~=nil and hidden==0 and not board.Visible
 distance.Visible=pointer.Visible
 if pointer.Visible then
  local f=cam.CFrame.LookVector
  local dx,dz=at.X-pos.X,at.Z-pos.Z
  pointer.Rotation=math.deg(math.atan2(f.X*dz-f.Z*dx,f.X*dx+f.Z*dz))
  distance.Text=phase=="trem" and "TREM" or phase=="painel" and "CENTRAL" or "FUSÍVEL"
 end
end)
