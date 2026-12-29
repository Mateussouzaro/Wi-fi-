-- Capturas da loja da praça e do álbum (G4b; Story: ROUBE-V2-G3). Roda tests/shots.lua no modo G3:
-- SHOTS=tests/shots_g3.lua PREFIXO=roube-v2-g3- node tests/gui_render.js   -> production/qa/evidence/roube-v2-g3-*.png
SO_G3 = true
function FOTOS_G3(ctx, M, pasta)
	G3_ATIVO = true
	local Cat = require(SHARED.CarCatalog)
	local PP = ctx.telaPaineis
	for _, t in ipairs(M.Notificacoes.coluna:GetChildren()) do if t.Name == "Toast" then t:Destroy() end end
	local pg = ctx.jogador.PlayerGui
	pg.RoubeAvisos.Raiz.Coluna.AlertaRoubo.Visible = false
	pg.RoubeRoubo.Raiz.BarraRoubo.Visible = false
	pg.RoubeRoubo.Raiz.Seta.Visible = false
	M.RouboUI.fixo = false
	M.RouboUI.alvo(nil)
	M.MenuPrincipal.fechar()
	ctx.dados.dinheiro = 152300
	ctx.dados.rendaPorSeg = 1250
	local carros = {}
	for i, id in ipairs({ "bolinha", "tijolinho", "caixote", "cometa_azul", "tucano", Cat.daRaridade[3][1].id, Cat.daRaridade[4][1].id, Cat.daRaridade[5][1].id }) do
		carros["u" .. i] = { id = id, vaga = i }
	end
	ctx.dados.carros = carros
	ctx.dados.upgrades = { vagas = 8, expansao = 1, portao = 0, bonusRenda = 1, iluminacao = 1, decoracao = { vaso = true, cone = true } }
	local loja = { rastros = { fumaca = true, faisca = true }, rastroAtivo = "faisca", pinturas = { cerca = "azul" },
		boosts = { velocidade = ctx.agora() + 95, ima = 0, renda2x = 0 }, lanche = "acai", lancheAte = ctx.agora() + 42,
		precos = { velocidade = 75000, ima = 37500, renda2x = 187500 }, passes = {}, renda = 1250 }
	ctx.mudou("estado")
	for _, id in ipairs(M.BarracasUI.IDS) do
		FIRE(pasta.BarracaAbrir.OnClientEvent, { id = id, loja = loja })
		if id == "fusao" then
			local r = PP.Painel_Barraca_fusao:FindFirstChild("Revelacao")
			if r then r:Destroy() end
			table.clear(M.BarracasUI.selecaoFusao)
			for _, u in ipairs({ "u1", "u2", "u3" }) do table.insert(M.BarracasUI.selecaoFusao, u) end
			M.BarracasUI.paineis.fusao.desenhar()
		end
		FIRE(game:GetService("RunService").Heartbeat, 0.2)
		FOTO("barraca-" .. id)
	end
	ctx.abrir("Barraca_vender")
	M.BarracasUI.confirmar(PP.Painel_Barraca_vender, ctx.t("lj_conf_vender", "Tucano", "$1,8 mil"), ctx.Tema.COR.verde, function() end)
	FOTO("vender-confirmar")
	PP.Painel_Barraca_vender.Confirmar:Destroy()
	ctx.abrir("Barraca_fusao")
	local velho = PP.Painel_Barraca_fusao:FindFirstChild("Revelacao")
	if velho then velho:Destroy() end
	M.BarracasUI.revelar(PP.Painel_Barraca_fusao, Cat.daRaridade[2][5], true)
	FOTO("fusao-revelacao")
	PP.Painel_Barraca_fusao.Revelacao:Destroy()
	ctx.fechar()
	local al = M.Colecao.album
	al.modelos, al.completas = {}, {}
	for _, c in ipairs(Cat.daRaridade[1]) do al.modelos[c.id] = true end
	al.completas[1] = true
	for k = 1, 3 do al.modelos[Cat.daRaridade[2][k].id] = true end
	ctx.abrir("Colecao")
	for k = 1, 3 do al.modelos[Cat.daRaridade[2][k].id] = true end
	FIRE(PP.Painel_Colecao.Corpo.Aba_2.Activated)
	FOTO("album")
	ctx.fechar()
	FIRE(game:GetService("RunService").Heartbeat, 0.2)
	FOTO("hud")
	for _, f in ipairs(FOTOS_LISTA()) do print(f) end
end
dofile("tests/shots.lua")
