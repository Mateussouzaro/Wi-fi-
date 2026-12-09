-- Nível de gráficos do jogo: "alto", "medio" ou "baixo". A opção do jogador fica nas prefs do save
-- (`prefs.graficos`: "auto" | "alto" | "medio" | "baixo", padrão "auto"; o Diário muda com a ação "Prefs").
-- StarterPlayerScripts/Graficos.client resolve o nível, põe no atributo "Graficos" do LocalPlayer e ajusta a luz;
-- EfeitosCarro.client e Exposicao.client leem esse atributo (e GetAttributeChangedSignal).
-- Sem Instances aqui: as contas e os números, para os scripts e para os testes (tests/test_graficos.lua).
local Graficos = {}

Graficos.ATRIBUTO = "Graficos" -- atributo do LocalPlayer com o nível resolvido
Graficos.PREF = "graficos" -- chave em prefs
Graficos.PADRAO = "auto" -- opção quando o save não tem nada
Graficos.NIVEL_PADRAO = "medio" -- nível usado enquanto o atributo ainda não existe
Graficos.NIVEIS = { "alto", "medio", "baixo" }
Graficos.OPCOES = { "auto", "alto", "medio", "baixo" }

--- Regra do automático (ver Graficos.resolver).
Graficos.AUTO = {
	TELA_PEQUENA = 600, -- lado menor da tela (px do ViewportSize, que no celular já são pontos): abaixo = celular
	QUALIDADE_BAIXA_ATE = 3, -- qualidade do Roblox escolhida à mão 1..3 -> "baixo"
	QUALIDADE_MEDIA_ATE = 7, -- 4..7 -> "medio"; 8..10 -> "alto"
	RELER = 2, -- de quanto em quanto tempo o cliente relê a qualidade do Roblox (s)
}

--- O que cada nível liga. luz: multiplica os valores originais do mapa (nada é destruído; "alto" devolve os
--- originais). efeitos: o orçamento do EfeitosCarro. exposicao: o giro dos carros expostos.
Graficos.PERFIS = {
	alto = {
		luz = { bloom = true, bloomTamanho = 1, bloomIntensidade = 1, nuvens = true, densidade = 1 },
		efeitos = {
			escala = 1, -- multiplica as taxas de partículas
			marcas = 240, -- pedaços de marca de pneu no chão
			alcance = 250, -- studs da câmera até o carro
			carros = 10, -- carros com efeito ao mesmo tempo (os mais perto)
			hz = 30, -- atualizações por segundo
			fumacaFim = 8.5, -- tamanho máximo da nuvem no fim da vida (studs)
			vida = { 1.3, 2.4 }, -- duração da nuvem (s)
			luz = true, -- luz das chamas
			calor = true, -- tremor de calor no escape
			nucleo = true, -- núcleo azul do turbo
		},
		exposicao = { hz = 0, alcance = 150 }, -- hz 0 = a cada quadro
	},
	medio = { -- o antigo nível 5 do Roblox (o que o automático dava)
		luz = { bloom = true, bloomTamanho = 0.5, bloomIntensidade = 0.6, nuvens = true, densidade = 0.8 },
		efeitos = {
			escala = 0.56,
			marcas = 128,
			alcance = 180,
			carros = 6,
			hz = 20,
			fumacaFim = 8.5,
			vida = { 1.3, 2.4 },
			luz = false,
			calor = false,
			nucleo = true,
		},
		exposicao = { hz = 30, alcance = 150 },
	},
	baixo = {
		luz = { bloom = false, bloomTamanho = 0.5, bloomIntensidade = 0.6, nuvens = false, densidade = 0.5 },
		efeitos = {
			escala = 0.35,
			marcas = 40,
			alcance = 120,
			carros = 3,
			hz = 15,
			fumacaFim = 4,
			vida = { 1.0, 1.4 },
			luz = false,
			calor = false,
			nucleo = false,
		},
		exposicao = { hz = 15, alcance = 150 },
	},
}

--- A opção salva (qualquer coisa) -> "auto" | "alto" | "medio" | "baixo".
function Graficos.opcao(prefs: any): string
	local v = type(prefs) == "table" and prefs[Graficos.PREF] or nil
	if v == "auto" or Graficos.PERFIS[v] then
		return v
	end
	return Graficos.PADRAO
end

--- Nível da qualidade gráfica do Roblox (0 = automático, 1..10) a partir de UserGameSettings.SavedQualityLevel
--- (o EnumItem, o texto dele ou um número).
function Graficos.nivelQualidade(valor: any): number
	if type(valor) == "number" then
		return math.clamp(math.floor(valor), 0, 10)
	end
	local texto = string.match(tostring(valor), "QualityLevel(%d+)")
	local n = texto and tonumber(texto)
	return n and math.clamp(n, 0, 10) or 0
end

--- O nível para a opção do jogador e o aparelho. Pura.
--- info = { touch, gamepad, tenFoot, telaMenor (px), qualidadeSalva (0..10) }.
--- "alto"/"medio"/"baixo" escolhidos no Diário valem como estão. No "auto":
---   1. qualidade do Roblox escolhida à mão (1..10): 1-3 baixo, 4-7 medio, 8-10 alto (o jogador já disse);
---   2. senão (automático do Roblox): tela de toque pequena (celular) -> baixo; outra tela de toque (tablet) ->
---      medio; TV/console (ten-foot) -> medio; computador -> alto.
function Graficos.resolver(pref: any, info: any): string
	if type(pref) == "string" and Graficos.PERFIS[pref] then
		return pref
	end
	info = type(info) == "table" and info or {}
	local A = Graficos.AUTO
	local q = Graficos.nivelQualidade(info.qualidadeSalva)
	if q >= 1 then
		if q <= A.QUALIDADE_BAIXA_ATE then
			return "baixo"
		elseif q <= A.QUALIDADE_MEDIA_ATE then
			return "medio"
		end
		return "alto"
	end
	if info.touch then
		local tela = tonumber(info.telaMenor) or 0
		if tela > 0 and tela < A.TELA_PEQUENA then
			return "baixo"
		end
		return "medio"
	end
	if info.tenFoot then
		return "medio"
	end
	return "alto"
end

--- Um nível válido a partir do atributo (nil/lixo -> NIVEL_PADRAO).
function Graficos.nivel(valor: any): string
	return Graficos.PERFIS[valor] and valor or Graficos.NIVEL_PADRAO
end

--- Valores da luz para um nível, a partir dos originais do mapa (cada campo pode faltar se o objeto não existe):
--- originais = { bloom = {Enabled, Size, Intensity}?, atmosfera = {Density}?, nuvens = {Enabled}? }.
function Graficos.valoresLuz(nivel: string, originais: any): any
	local P = Graficos.PERFIS[Graficos.nivel(nivel)].luz
	local out = {}
	if originais.bloom then
		local b = originais.bloom
		out.bloom = {
			Enabled = b.Enabled and P.bloom,
			Size = nivel == "alto" and b.Size or b.Size * P.bloomTamanho,
			Intensity = nivel == "alto" and b.Intensity or b.Intensity * P.bloomIntensidade,
		}
	end
	if originais.atmosfera then
		out.atmosfera = { Density = originais.atmosfera.Density * P.densidade }
	end
	if originais.nuvens then
		out.nuvens = { Enabled = originais.nuvens.Enabled and P.nuvens }
	end
	return out
end

--- O giro de um carro exposto deve ser atualizado agora? dist: câmera -> pivô (studs); naTela: o pivô (com
--- folga) está na tela; desde: segundos desde a última atualização dele.
function Graficos.girarAgora(nivel: string, dist: number, naTela: boolean, desde: number): boolean
	local P = Graficos.PERFIS[Graficos.nivel(nivel)].exposicao
	if dist > P.alcance or not naTela then
		return false
	end
	return P.hz <= 0 or desde + 1e-9 >= 1 / P.hz
end

return Graficos
