-- FACELESS-SISTEMAS: construtor. Toda peça do kit tem forma, cabe na caixa e tem as partes móveis; o hotel inteiro sobe no mundo de
-- mentira; portas, luzes, esconderijos e decalques obedecem às regras.
dofile("tests/comum.lua")
local Kit = require(SHARED.Kit)
local Acab = require(SHARED.Acabamentos)
local Materiais = require(SHARED.Materiais)
local Art = require(SHARED.Articulacoes)
local LuzDados = require(SHARED.LuzDados)
local Planta = require(SHARED.Planta)
local Marcas = require(SHARED.Marcas)
local Config = require(SHARED.Config)
local V = require(MODS.Provisorio)
local P = Planta.montar()

-- 1. provisórias: dentro da caixa do kit, com os grupos do kit
local CAIXA = { chao = { -0.5, 0, -0.5 }, modulo = { -0.5, 0, -1 }, vao = { -0.5, 0, -0.5 }, parede = { -0.5, -0.5, -1 }, teto = { -0.5, -1, -0.5 }, lance = { -0.5, 0, -1 }, quina = { 0, 0, -1 } }
for k, i in pairs(Kit) do
	if CAIXA[i.pivo] then
		local l = V.pecas(k)
		check(l and #l > 0, k .. " tem peça provisória")
		local tem, b, L, A, F = {}, CAIXA[i.pivo], i.caixa[1], i.caixa[2], i.caixa[3]
		local folga = 0.13
		for _, p in ipairs(l or {}) do
			tem[p.nome] = true
			check(Acab.NATIVOS[p.material] ~= nil, k .. ": material conhecido " .. tostring(p.material))
			local h = p.tam / 2
			local r, u, f = p.cf.RightVector, p.cf.UpVector, p.cf.LookVector
			local ex = math.abs(r.X) * h.X + math.abs(u.X) * h.Y + math.abs(f.X) * h.Z
			local ey = math.abs(r.Y) * h.X + math.abs(u.Y) * h.Y + math.abs(f.Y) * h.Z
			local ez = math.abs(r.Z) * h.X + math.abs(u.Z) * h.Y + math.abs(f.Z) * h.Z
			local q = p.cf.Position
			local ok = q.X - ex >= L * b[1] - folga and q.X + ex <= L * (b[1] + 1) + folga and q.Y - ey >= A * b[2] - folga and q.Y + ey <= A * (b[2] + 1) + folga and q.Z - ez >= F * b[3] - folga and q.Z + ez <= F * (b[3] + 1) + folga
			check(ok, string.format("%s/%s cabe na caixa (x %.2f..%.2f y %.2f..%.2f z %.2f..%.2f)", k, p.nome, q.X - ex, q.X + ex, q.Y - ey, q.Y + ey, q.Z - ez, q.Z + ez))
		end
		for _, g in ipairs(i.partes) do check(tem[g], k .. " tem a parte " .. g) end
	end
end
-- 2. tabelas que se referem a peças: tudo existe no kit
for k, d in pairs(Art.DEFS) do
	check(Kit[k] ~= nil, "articulação de peça do kit: " .. k)
	for g in pairs(d) do
		local ok = g == "Fixo" -- o corpo todo da peça (o varal de panelas balança inteiro)
		for _, x in ipairs(Kit[k] and Kit[k].partes or {}) do if x == g then ok = true end end
		check(ok, k .. ": articulação " .. g .. " está no kit")
	end
end
for k, d in pairs(LuzDados) do
	local ok = false
	for _, x in ipairs(Kit[k] and Kit[k].partes or {}) do if x == d.parte or (d.parte == "Tela" and x:sub(1, 4) == "Tela") then ok = true end end
	check(ok or d.montada, "luz de peça do kit: " .. k .. "/" .. d.parte)
end
for k in pairs(Materiais.materiais) do -- a pintura de um uniforme (uni_*) só existe na malha dele: nenhum bloco do hotel a usa
	check(Acab.NATIVOS[k] ~= nil or k:sub(1, 4) == "uni_", "material da biblioteca tem reserva nativa: " .. k)
end
-- 3. articulações: porta abre para +Z (para dentro), guarda-roupa abre para -Z (para fora), gaveta desliza
local f = Art.cf(Art.DEFS.porta_quarto.Folha, 1) * Vector3.new(-2.35, 4, 0)
check(f.Z > 4 and near(Art.cf(Art.DEFS.porta_quarto.Folha, 0).Position.Magnitude, 0, 1e-4), "folha da porta abre para dentro (z " .. string.format("%.1f", f.Z) .. ")")
check((Art.cf(Art.DEFS.guarda_roupa.PortaE, 1) * Vector3.new(0.2, 4, -1.4)).Z < -3 and (Art.cf(Art.DEFS.guarda_roupa.PortaD, 1) * Vector3.new(-0.2, 4, -1.4)).Z < -3, "portas do guarda-roupa abrem para fora")
check(near((Art.cf(Art.DEFS.portao_garagem.Folha, 0.5) * Vector3.new(0, 0, 0)).Y, 5), "portão sobe")
check(near(Art.sanfona(Art.DEFS.elevador_cabine.GradeFrente, -3.4, 0), -3.4, 1e-4) and Art.sanfona(Art.DEFS.elevador_cabine.GradeFrente, -3.4, 1) > 2.4, "grade recolhe para +X")
check(Art.grupo("Folha__mogno") == "Folha" and Art.grupo("LuzTeto") == "LuzTeto", "grupo pelo prefixo")

-- 4. o hotel inteiro, com o kit enviado (tests/kit_falso.lua = o mesmo que o build.py grava no lugar)
local MALHAS = dofile("tests/kit_falso.lua")
local Modelos = require(MODS.Modelos)
for k, i in pairs(Kit) do
	check(MALHAS[k] ~= nil, "peça enviada: " .. k)
	for _, e in ipairs(i.estrago) do check(MALHAS[k .. "_" .. e] ~= nil, "variante enviada: " .. k .. "_" .. e) end
	local tem = {}
	for _, q in ipairs(MALHAS[k] or {}) do tem[Art.grupo(q.nome)] = true end
	for _, g in ipairs(i.partes) do check(tem[g], k .. " enviada tem a parte " .. g) end
end
local Hotel = require(MODS.Hotel)
local Portas = require(MODS.Portas)
local Luzes = require(MODS.Luzes)
local erros = {}
local H = Hotel.construir(workspace, { exterior = true, passo = function(nome, fn)
	local ok, e = pcall(fn)
	if not ok then table.insert(erros, nome .. ": " .. tostring(e)) end
	return ok
end })
do -- o motor ignora CanQuery = false numa parte com CanCollide: o que se vê através tem de estar na pasta que os raios de visão pulam
	local mentira, guardas, grades = 0, 0, 0
	for _, p in ipairs(H.pasta:GetDescendants()) do if p:IsA("BasePart") and p.CanCollide and p.CanQuery == false then mentira = mentira + 1 end end
	for _, c in ipairs(H.planta.caixas) do if c.tipo == "guarda" then guardas = guardas + 1 end end
	for _ in pairs(H.grades) do grades = grades + 1 end
	for _, o in ipairs(H.planta.itens) do -- todo guarda-corpo do kit, reto ou inclinado: a versão 38 tratava o reto como móvel e ninguém via por cima do mezanino
		if o.colisao == "guarda" then
			local n, errado = 0, 0
			for _, c in ipairs(H.planta.caixas) do
				if c.amb == o.amb and math.abs(c.x - o.x) < 5.1 and math.abs(c.z - o.z) < 10.1 and math.abs(c.y - o.y) < 12 and c.sy == 8 then
					n = n + 1
					if c.tipo ~= "guarda" then errado = errado + 1 end
				end
			end
			check(n > 0 and errado == 0, o.amb .. "/" .. o.chave .. ": a caixa segura o corpo e deixa ver (" .. n .. ", " .. errado .. ")")
		end
	end
	check(mentira == 0, "nenhuma parte sólida finge que deixa o raio passar (" .. mentira .. ")")
	local bocas, dutos = 0, 0
	for _, c in ipairs(H.planta.caixas) do if c.tipo == "duto_boca" then bocas = bocas + 1 end end
	for _, e in ipairs(Portas.lista) do if e.tipo == "duto" then dutos = dutos + 1 end end
	check(bocas == 3 and dutos == 4, "três bocas de ventilação e quatro grades (" .. bocas .. ", " .. dutos .. ")")
	check(guardas > 4 and grades > 0 and #H.vazadas:GetChildren() == guardas + grades + bocas + dutos and H.vazadas.Parent == H.colisoes, "guarda-corpos e grades na pasta Vazadas (" .. #H.vazadas:GetChildren() .. ")")
end
check(#erros == 0, "construção sem erro: " .. table.concat(erros, " | "))
check(#H.semPeca == 0, "nenhum objeto sem peça: " .. table.concat(H.semPeca, ","))
do -- o que fecha os buracos existe, é opaco, não segura corpo nem visão e some junto com o ambiente certo
	local n = {}
	for _, s in ipairs(H.pasta.Salas:GetChildren()) do
		for _, p in ipairs(s:GetDescendants()) do
			if p:IsA("BasePart") and (p.Name == "Miolo" or p.Name == "Atras" or p.Name == "Tampa" or p.Name == "Fachada") then
				n[p.Name] = (n[p.Name] or 0) + 1
				check(p.Transparency == 0 and not p.CanCollide and not p.CanQuery and not p.CanTouch, p.Name .. " em " .. s.Name .. ": opaca e sem corpo")
			elseif p:IsA("Model") and p:GetAttribute("Peca") == "placa_latao" then
				n.placa = (n.placa or 0) + 1
				local d = p:GetPivot() * Vector3.new(0, -5, -1.5)
				local a = Planta.sala(d.X, d.Y, d.Z)
				check(a and a.id == s.Name, "a placa some com o ambiente que ela olha: " .. s.Name .. " e " .. tostring(a and a.id))
			end
		end
	end
	local semFundo, placas = 0, 0 -- toda porta que não dá para lugar nenhum tem o escuro atrás (a da rua, a noite)
	for _, v in ipairs(P.vaos) do
		if v.porta and not v.semFolha and v.tipo ~= "duto" and not select(2, Planta.salasDoVao(v)) then semFundo = semFundo + 1 end
		if v.porta and v.placa and not v.numero then placas = placas + 1 end
	end
	check((n.Miolo or 0) == #P.miolos and #P.miolos > 200 and (n.Tampa or 0) >= 4 and n.Fachada == 3, string.format("miolos %d de %d, tampas %d, fachada %d", n.Miolo or 0, #P.miolos, n.Tampa or 0, n.Fachada or 0))
	check(semFundo > 0 and n.Atras == semFundo, "portas sem fundo " .. semFundo .. ", com o escuro atrás " .. tostring(n.Atras))
	check(placas > 0 and (n.placa or 0) >= placas, "placas " .. placas .. ", no lugar " .. tostring(n.placa))
	local molduras = {}
	for _, m in ipairs(H.portas:GetChildren()) do
		local k = 0
		for _, p in ipairs(m:GetChildren()) do if p.Name == "Moldura" then k = k + 1 end end
		if k > 0 then molduras[m.Name] = k end
	end
	for _, v in ipairs(P.vaos) do if v.secreta then check((molduras["Porta_" .. v.id] or 0) >= 4, "passagem secreta " .. v.id .. " forrada dos quatro lados (" .. tostring(molduras["Porta_" .. v.id]) .. ")") end end
end
local falsas = {}
for k in pairs(Modelos.estado.provisoria) do table.insert(falsas, k) end
check(#falsas == 0 and H.contagem.trechos == 0, "nenhuma peça provisória: " .. table.concat(falsas, ",") .. " trechos " .. H.contagem.trechos)
local gastos = {}
for _, m in ipairs(H.pasta:GetDescendants()) do
	if m:IsA("Model") and m:GetAttribute("Peca") then
		if m:GetAttribute("Estrago") then table.insert(gastos, m) end
		for _, p in ipairs(m:GetChildren()) do
			local g = p:IsA("BasePart") and p.Name:sub(1, 4) or ""
			if g == "Tela" then check(p:GetAttribute("Vestida") or p:GetAttribute("Circuito"), "tela com imagem: " .. m.Name) end
			if g:sub(1, 3) == "Luz" and m.Name ~= "JanelaFora" then check(p:GetAttribute("Circuito") ~= nil, "luz com circuito: " .. m.Name .. "/" .. p.Name) end
		end
	end
end
for i, a in ipairs(gastos) do
	local pa = a:GetPivot().Position
	for j = i + 1, #gastos do
		local b = gastos[j]
		if b.Parent == a.Parent and b:GetAttribute("Peca") == a:GetAttribute("Peca") and b:GetAttribute("Estrago") == a:GetAttribute("Estrago") then
			local d = b:GetPivot().Position - pa
			local lado = math.abs(d.Y) < 1 and ((math.abs(d.X) < 10.1 and math.abs(d.Z) < 0.6) or (math.abs(d.Z) < 10.1 and math.abs(d.X) < 0.6))
			if a:GetPivot().LookVector:Dot(b:GetPivot().LookVector) < -0.9 then lado = false end -- paredes frente a frente
			check(not lado, "estrago repetido lado a lado: " .. a:GetAttribute("Peca") .. "_" .. a:GetAttribute("Estrago") .. " em " .. a.Parent.Name .. string.format(" (%.1f, %.1f) (%.1f, %.1f)", pa.X, pa.Z, pa.X + d.X, pa.Z + d.Z))
		end
	end
end
local partes, visiveisSolidas, sombra = 0, 0, 0
for _, d in ipairs(H.pasta:GetDescendants()) do
	if d:IsA("BasePart") then
		partes = partes + 1
		check(d.Anchored, d.Name .. " ancorada")
	end
end
print("partes", partes, "módulos", H.contagem.modulos, "trechos", H.contagem.trechos, "luzes", H.contagem.luzes, "marcas", H.contagem.marcas)
check(partes < Config.LIMITES.PARTES, "orçamento de partes: " .. partes)
local n = 0
for _, v in ipairs(P.vaos) do if v.porta and not v.semFolha and v.tipo ~= "duto" and v.porta ~= "porta_principal" then n = n + 1 check(Portas.porId[v.id] ~= nil, "porta registrada: " .. v.id) end end
local extras = 0
for _, e in ipairs(Portas.lista) do if e.tipo then extras = extras + 1 end end
check(extras == 6 and #Portas.lista == n + extras, "todas as portas, as grades e as passagens (" .. n .. " + " .. extras .. ")")
-- portas: tranca, abrir, colisão some e volta
local s = Portas.porId.servico
check(s.trancada and Portas.alternar(s) == "trancada" and s.colisao.CanCollide and not s.modificador.PassThrough, "serviço trancada bloqueia o caminho")
check(Portas.destrancar("chave") == 1 and not s.trancada and s.modificador.PassThrough, "a chave destranca")
check(Portas.alternar(s) == "abriu" and not s.colisao.CanCollide and s.modelo:GetAttribute("Folha") == 1, "abre: colisão some e o cliente recebe o alvo")
Portas.ocupado = function() return true end
Portas.alternar(s)
Portas.passo(2)
check(not s.colisao.CanCollide, "fechando com alguém no vão: não prende o corpo")
Portas.ocupado = function() return false end
Portas.passo(0.1)
check(s.colisao.CanCollide and s.modelo:GetAttribute("Folha") == 0, "vão livre: fecha de verdade")
Portas.abrir(s, "monstro", 2.4)
check(s.colisao.CanCollide, "abrindo devagar: ainda fechada no começo")
Portas.passo(1.2)
check(not s.colisao.CanCollide, "abrindo devagar: libera no meio")
local q = Portas.porId.q102
check(q.trancada and q.fixa and Portas.destrancar("fechada") == 0, "quarto 102 nunca abre")
Portas.reiniciar()
check(s.trancada and s.colisao.CanCollide and s.modelo:GetAttribute("Folha") == 0, "reinício tranca de novo")
check(#Portas.fechadasPerto(Vector3.new(-25, 14, 0), 12) >= 1, "portas perto no andar")
for _, e in ipairs(Portas.fechadasPerto(Vector3.new(-25, 14, 0), 60)) do check(math.abs(e.centro.Y - 14) < 5, "só portas do mesmo andar: " .. e.id) end
-- luzes: toda luz tem circuito e sala; apagar perto
check(#Luzes.lista == H.contagem.luzes + 11 or #Luzes.lista >= H.contagem.luzes, "luzes registradas: " .. #Luzes.lista)
for _, l in ipairs(Luzes.lista) do check(l.circuito ~= nil and P.porId[l.sala] ~= nil and not l.luz.Shadows, "luz com circuito e sala") end
Luzes.ligar("andar", true)
check(H.pasta:GetAttribute("Luz_andar") == true and H.pasta:GetAttribute("Luz_terreo") == false, "circuito vira atributo")
-- armário atrás das bocas de passagem: no lugar que o kit.md dá (o túnel dele e a folha da porta ficam livres ali), fora de todas as salas
local bocas = 0
for _, d in ipairs(H.pasta:GetDescendants()) do
	if d:IsA("Model") and d.Name == "Boca" then
		bocas = bocas + 1
		local dela
		for _, b in ipairs(P.dados.PASSAGENS[1].bocas) do if (Portas.porId[b].centro - d:GetPivot().Position).Magnitude < 8 then dela = Portas.porId[b] end end
		local l = dela and dela.cf:ToObjectSpace(d:GetPivot())
		check(l and l.Position.Magnitude > 5.39 and near(l.Z, 5.4, 1e-3) and near(l.X, 0, 1e-3) and near(l.Y, 0, 1e-3) and l.LookVector.Z < -0.999, "atrás da porta, de frente para ela")
		for _, x in ipairs(d:GetDescendants()) do if x:IsA("BasePart") then check(not x.CanCollide and not x.CanQuery, "peça da passagem não segura corpo nem visão") end end
		local a, b = d:GetPivot() * Vector3.new(-3.55, 0, -4.7), d:GetPivot() * Vector3.new(3.55, 9, 4.6)
		for _, s in ipairs(P.ambientes) do
			check(not (math.min(a.X, b.X) < s.x1 - 0.01 and math.max(a.X, b.X) > s.x0 + 0.01 and math.min(a.Z, b.Z) < s.z1 - 0.01 and math.max(a.Z, b.Z) > s.z0 + 0.01 and a.Y < s.y + s.alt and b.Y > s.y), "armário da passagem fora de " .. s.id)
		end
	end
end
check(bocas == 2, "duas bocas de passagem montadas (" .. bocas .. ")")
check(Luzes.apagarPerto(Vector3.new(0, 20, -5), 26, 99) > 0, "apaga as luzes por perto")
-- 5. esconderijos: entrada em pé, livre e na mesma sala
for _, e in ipairs(H.esconde) do
	local x = Planta.esconderijo(e.dado)
	check(x ~= nil, "esconderijo com entrada: " .. e.dado.chave .. " em " .. e.dado.amb)
end
-- 6. decalques: dentro da sala, sem cobrir vão nem peça de parede, sem repetir ao lado, e sempre iguais
local plano = Marcas.planejar(P, Config.DECALQUES)
if next(Materiais.decalques) then
	local nivel = {}
	for _, m in ipairs(plano) do
		local a = P.porId[m.sala]
		nivel[m.nivel] = (nivel[m.nivel] or 0) + 1
		check(m.x >= a.x0 - 0.01 and m.x <= a.x1 + 0.01 and m.z >= a.z0 - 0.01 and m.z <= a.z1 + 0.01, m.chave .. " dentro de " .. m.sala)
		if m.onde == "parede" then
			local s1 = Planta.lado(a, m.lado)
			local c = s1.eixo == "z" and m.x or m.z
			check(c - m.larg / 2 >= s1.de and c + m.larg / 2 <= s1.ate, m.chave .. " cabe na parede de " .. m.sala)
			for _, cam in ipairs(Planta.camadas(a)) do
				if m.y >= cam.y and m.y < cam.y + cam.alt then
					for _, v in ipairs(Planta.vaosDoLado(P.vaos, s1, cam.y)) do check(math.abs(v.c - c) >= Planta.meiaCelula(v) + m.larg / 2 - 0.05, m.chave .. " não cobre o vão " .. v.id) end
				end
			end
			for _, o in ipairs(P.itens) do
				if o.amb == m.sala and o.lado == m.lado and o.pivo == "parede" then
					check(math.abs(o.c - c) >= (o.L + m.larg) / 2 - 0.05 or math.abs(o.y - m.y) >= (o.A + m.alt) / 2 - 0.05, m.chave .. " não cobre " .. o.chave .. " em " .. m.sala)
				end
			end
			for _, w in ipairs(plano) do
				if w ~= m and w.onde == "parede" and w.sala == m.sala and w.lado == m.lado and w.chave == m.chave and math.abs(w.y - m.y) < 9 then
					check(math.abs((s1.eixo == "z" and w.x or w.z) - c) >= 13.9, m.chave .. " não se repete lado a lado em " .. m.sala)
				end
			end
		end
	end
	print("marcas por nível", nivel[1], nivel[2], nivel[3])
	local outra = Marcas.planejar(P, Config.DECALQUES)
	local igual = #outra == #plano
	for i, m in ipairs(plano) do if not outra[i] or outra[i].x ~= m.x or outra[i].chave ~= m.chave then igual = false end end
	check(igual, "mesmo sorteio sempre")
	for sala, l in pairs(Config.DECALQUES.HISTORIA) do
		for _, k in ipairs(l) do
			local ok = false
			for _, m in ipairs(plano) do if m.sala == sala and m.chave == k then ok = true end end
			check(ok, "pista " .. k .. " em " .. sala)
		end
	end
	for _, a in ipairs(P.ambientes) do
		local s1 = false
		for _, m in ipairs(plano) do if m.sala == a.id and (m.chave == "sombra_canto" or m.chave == "sombra_quina") then s1 = true end end
		check(s1 or a.id == "rampa", "sombra de quina em " .. a.id)
	end
	-- véu das quinas: nunca em cima de porta ou janela, preso à parede e ao teto do próprio ambiente
	local veus = 0
	for _, m in ipairs(plano) do
		if m.chave == "sombra_quina" then
			veus = veus + 1
			local a = P.porId[m.sala]
			check(m.nivel == 1 and m.sombra and m.forca > 0 and m.forca <= 1, "véu em toda qualidade e atrás das outras marcas")
			check(m.x >= a.x0 and m.x <= a.x1 and m.z >= a.z0 and m.z <= a.z1 and m.y >= a.y - 0.01 and m.y <= a.y + a.alt, "véu dentro de " .. m.sala)
			if m.u[2] == 0 and m.n[2] == 0 then -- faixa em pé
				local s = Planta.lado(a, m.lado)
				local c = s.eixo == "z" and m.x or m.z
				for _, v in ipairs(Planta.vaosDoLado(P.vaos, s, m.y - m.larg / 2)) do
					local meia = v.tipo == "vazio" and v.larg / 2 or Planta.VAO[v.tipo][1]
					check(math.abs(v.c - c) >= meia + m.alt / 2 + 0.5, "véu fora do vão em " .. m.sala)
				end
			end
		end
	end
	check(veus > 200, "véus nas quinas: " .. veus)
	-- a sombra embaixo do móvel vale em qualquer qualidade: no celular as luzes não fazem sombra e ele parecia solto no chão
	local n = 0
	for _, m in ipairs(plano) do
		if m.chave == "sombra_movel" then
			n = n + 1
			check(m.nivel == 1, "sombra do móvel sempre à vista em " .. m.sala)
		end
	end
	check(n >= 30, "móveis com sombra no chão: " .. n)
end
-- cada janela mostra a noite lá fora, e vizinhas não mostram o mesmo pedaço
do
	local n, vistas, tipos = 0, 0, {}
	for _, m in ipairs(H.pasta:GetDescendants()) do
		if m:IsA("Model") and m:GetAttribute("Peca") == "janela" and m.Name ~= "JanelaFora" then
			n = n + 1
			for _, p in ipairs(m:GetChildren()) do
				local g = p:FindFirstChild("Noite")
				if g then
					vistas = vistas + 1
					check(g.LightInfluence == 0 and g.Vista.Image ~= "", "a vista acende sozinha")
					local x0, x1 = g.Vista.ImageRectOffset.X, g.Vista.ImageRectOffset.X + g.Vista.ImageRectSize.X
					check(math.min(x0, x1) >= 0 and math.max(x0, x1) <= 1024, "recorte dentro do panorama")
					tipos[x0 .. "/" .. x1] = true
				end
			end
		end
	end
	local t = 0
	for _ in pairs(tipos) do t = t + 1 end
	check(n > 3 and vistas == n and t >= 3, "janelas " .. n .. ", vistas " .. vistas .. ", recortes " .. t)
end
FIM()
