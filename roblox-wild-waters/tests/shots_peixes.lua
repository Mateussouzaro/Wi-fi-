-- WILD-PEIXES: fotos do cartão da captura de 4 espécies (Comum, Lendário, Mítico, Secreto) para o gui_render.js.
-- A vista 3D (ViewportFrame) vira a imagem "1" do render: passe o render Blender da espécie em IMAGENS=1=... (um por foto).
dofile("tests/comum.lua")
dofile("tests/ui_layout.lua")
local Config = require(SHARED.Config)
local Pesca = require(SHARED.Pesca)
local UIF = Instance.new("Folder")
local L = "tests/_lua/StarterPlayer/StarterPlayerScripts/PescaUI/"
MODULE(UIF, "Interface", L .. "Interface.lua")
local Interface = require(UIF.Interface)
local plr = NOVO_JOGADOR(5, "Foto")
PG = Instance.new("Folder")
PG.Name = "PlayerGui"
PG.Parent = plr
local cam = Instance.new("Camera")
cam.Parent = workspace
function TELA(w, h)
	rawget(cam, "_p").ViewportSize = Vector2.new(w, h)
	local s = rawget(cam, "_p")["_pc_ViewportSize"]
	if s then FIRE(s) end
end
TELA(780, 360)
local ui = Interface.criar(PG, Config, require(SHARED.TextosPesca), cam)
FOTO_TAM = { celular = { 780, 360 } }
for _, c in ipairs({ { "carpa", 6.4 }, { "koi_dourada", 9.4 }, { "truta_espectral", 4.2 }, { "peixe_aurora", 1.6 } }) do
	local e = Pesca.especie(c[1])
	local p = { especie = e.id, raridade = e.raridade, peso = c[2], comp = Pesca.comprimento(e, c[2]) }
	p.preco = Pesca.preco(p)
	ui:cartao(p)
	if e.raridade >= Config.PEIXES.ANUNCIO_MIN then
		local txt, _, cor = Interface.textoAnuncio({ nome = "Ana", especie = e.id, raridade = e.raridade, peso = c[2] }, Config, require(SHARED.TextosPesca))
		ui:anuncio(txt, cor)
	else
		ui:anuncio(nil)
	end
	ui:passoCartao(0.3)
	FOTO("captura-" .. c[1])
end
FOTOS_IMPRIMIR()
FIM()
