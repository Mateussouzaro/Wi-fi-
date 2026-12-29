-- despejo.lua: CENA(nome[, câmera]) grava o mundo do simulador (peças do kit com posição, tamanho e cor) e a câmera em PASTA/nome.txt.
-- Usado por cenas.lua (o jogo sendo jogado), passeio.lua (câmeras soltas) e devorador.lua. Quem chama é foto.sh. Story: LASTBUS-FOTO
local PASTA, de_verdade = ARGS[1], dofile
local function n4(v) return string.format("%.4g", v) end
local function cf(c)
	local p, r, u, b = c.Position, c.RightVector, c.UpVector, c.LookVector
	return string.format("%.3f,%.3f,%.3f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f", p.X, p.Y, p.Z, r.X, u.X, -b.X, r.Y, u.Y, -b.Y, r.Z, u.Z, -b.Z)
end
function CENA(nome, cam)
	cam = cam or workspace.CurrentCamera.CFrame
	local fov = workspace.CurrentCamera.FieldOfView or 70
	local f = io.open(PASTA .. "/" .. nome .. ".txt", "w")
	f:write("CAM;", cf(cam), ";", fov, "\n")
	local n = 0
	-- no simulador as soldas não carregam as peças: a conta das juntas é feita aqui (Weld e Motor6D a partir do chassi)
	local certo, filhos = {}, {}
	local onibus = workspace:FindFirstChild("Onibus", true)
	if onibus and onibus.PrimaryPart then
		for _, j in ipairs(onibus:GetDescendants()) do
			if (j.ClassName == "Weld" or j.ClassName == "Motor6D") and j.Part0 and j.Part1 then
				filhos[j.Part0] = filhos[j.Part0] or {}
				table.insert(filhos[j.Part0], j)
			end
		end
		local function anda(p)
			for _, j in ipairs(filhos[p] or {}) do
				if not certo[j.Part1] then
					certo[j.Part1] = certo[p] * (j.C0 or CFrame.new())
					anda(j.Part1)
				end
			end
		end
		certo[onibus.PrimaryPart] = onibus.PrimaryPart.CFrame
		anda(onibus.PrimaryPart)
	end
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("BasePart") then
			local t = math.max(d.Transparency or 0, d.LocalTransparencyModifier or 0)
			local onde = certo[d] or d.CFrame
			local p = onde.Position
			if t < 0.98 and (p - cam.Position).Magnitude < 1500 + d.Size.Magnitude then
				n = n + 1
				local c = d.Color
				local k = d:GetAttribute("KPeca")
				local sa = d:FindFirstChildOfClass("SurfaceAppearance")
				local tinta = sa and sa.Color or nil
				f:write(k and "K;" .. k .. ";" .. (d:GetAttribute("KNome") or d.Name) or ("P;" .. d.ClassName .. ";" .. d.Name .. "/" .. (d.Parent and d.Parent.Name or "")), ";", cf(onde), ";", string.format("%.3f,%.3f,%.3f", d.Size.X, d.Size.Y, d.Size.Z), ";", n4(t), ";",
					tinta and string.format("%.4f,%.4f,%.4f", tinta.R, tinta.G, tinta.B) or "", ";", c and string.format("%.4f,%.4f,%.4f", c.R, c.G, c.B) or "", ";", tostring(d.Material and d.Material.Name or ""), ";", (d.ClassName == "Part" and tostring(d.Shape and d.Shape.Name or "") or ""), "\n")
			end
		end
	end
	f:close()
	print("cena", nome, n, "partes")
end
function dofile(arq)
	local r = de_verdade(arq)
	if arq == "tests/palco.lua" then
		local antes = PALCO.subir
		PALCO.subir = function(o)
			local Kit = require(MODS.Kit)
			local molde, feito = Kit.molde, {}
			Kit.molde = function(chave)
				local m = molde(chave)
				if m and not feito[chave] then
					feito[chave] = true
					for _, p in ipairs(m:GetChildren()) do
						if p:IsA("MeshPart") then
							p:SetAttribute("KPeca", chave)
							p:SetAttribute("KNome", p.Name)
							local sa = Instance.new("SurfaceAppearance")
							sa.Parent = p
						end
					end
				end
				return m
			end
			return antes(o)
		end
	elseif arq == "tests/ui_layout.lua" then
		local foto = FOTO
		FOTO = function(nome, tela)
			de_verdade("tests/raio.lua")
			local volta = RAIO_REAL()
			ANDAR(0.7)
			volta()
			CENA(nome)
			return foto(nome, tela)
		end
		FOTOS_IMPRIMIR = function() end
	end
	return r
end
