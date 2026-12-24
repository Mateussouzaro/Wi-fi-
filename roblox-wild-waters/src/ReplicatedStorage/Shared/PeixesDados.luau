-- GERADO pelo build.py a partir de assets/exportado/<peixe>_info.json (WILD-PEIXES). NÃO EDITAR: rode python3 build.py.
-- Chave = Ids.modelos (peixe_<chave>). comprimento cm / peso kg = faixas reais da espécie; raridade = classe do design;
-- comprimentoStuds = comprimento do modelo; nado = onda do NadoPeixe (freq Hz, fase rad, amp rad por osso).
return {
	peixe_bagre = {
		nome = "Bagre (catfish)", raridade = "Comum", regiao = nil,
		comprimento = { 30.0, 120.0 }, peso = { 0.5, 25.0 },
		comprimentoStuds = 2.7, emissivo = false, ossos = { "Root", "Head", "Spine1", "Spine2", "Spine3", "Spine4", "Tail" },
		nado = { freq = 0.8, fase = 0.95, eixo = "Z", amp = { Head = -0.05, Spine1 = 0.05, Spine2 = 0.08, Spine3 = 0.12, Spine4 = 0.16, Tail = 0.22 } },
	},
	peixe_black_bass = {
		nome = "Black bass (achigã)", raridade = "Incomum", regiao = nil,
		comprimento = { 25.0, 70.0 }, peso = { 0.3, 8.0 },
		comprimentoStuds = 1.6, emissivo = false, ossos = { "Root", "Head", "Spine1", "Spine2", "Spine3", "Spine4", "Tail" },
		nado = { freq = 1.1, fase = 0.85, eixo = "Z", amp = { Head = -0.05, Spine1 = 0.04, Spine2 = 0.07, Spine3 = 0.11, Spine4 = 0.15, Tail = 0.22 } },
	},
	peixe_carpa = {
		nome = "Carpa comum", raridade = "Comum", regiao = nil,
		comprimento = { 30.0, 100.0 }, peso = { 1.0, 30.0 },
		comprimentoStuds = 2.2, emissivo = false, ossos = { "Root", "Head", "Spine1", "Spine2", "Spine3", "Spine4", "Tail" },
		nado = { freq = 1.0, fase = 0.85, eixo = "Z", amp = { Head = -0.05, Spine1 = 0.04, Spine2 = 0.07, Spine3 = 0.11, Spine4 = 0.15, Tail = 0.22 } },
	},
	peixe_esturjao_ancestral = {
		nome = "Esturjão Ancestral", raridade = "Mítico", regiao = "Deep Waters",
		comprimento = { 150.0, 400.0 }, peso = { 40.0, 400.0 },
		comprimentoStuds = 7.8, emissivo = false, ossos = { "Root", "Head", "Spine1", "Spine2", "Spine3", "Spine4", "Tail" },
		nado = { freq = 0.6, fase = 0.95, eixo = "Z", amp = { Head = -0.03, Spine1 = 0.035, Spine2 = 0.06, Spine3 = 0.09, Spine4 = 0.13, Tail = 0.2 } },
	},
	peixe_koi_dourada = {
		nome = "Carpa koi dourada", raridade = "Lendário", regiao = nil,
		comprimento = { 30.0, 90.0 }, peso = { 1.0, 16.0 },
		comprimentoStuds = 2.2, emissivo = false, ossos = { "Root", "Head", "Spine1", "Spine2", "Spine3", "Spine4", "Tail" },
		nado = { freq = 1.0, fase = 0.85, eixo = "Z", amp = { Head = -0.05, Spine1 = 0.04, Spine2 = 0.07, Spine3 = 0.11, Spine4 = 0.15, Tail = 0.22 } },
	},
	peixe_lucio = {
		nome = "Lúcio", raridade = "Raro", regiao = nil,
		comprimento = { 40.0, 130.0 }, peso = { 0.5, 25.0 },
		comprimentoStuds = 3.2, emissivo = false, ossos = { "Root", "Head", "Spine1", "Spine2", "Spine3", "Spine4", "Tail" },
		nado = { freq = 0.85, fase = 0.9, eixo = "Z", amp = { Head = -0.035, Spine1 = 0.035, Spine2 = 0.06, Spine3 = 0.1, Spine4 = 0.16, Tail = 0.26 } },
	},
	peixe_lucio_musgoso = {
		nome = "Lúcio Musgoso", raridade = "Mítico", regiao = "Wild Forest",
		comprimento = { 90.0, 160.0 }, peso = { 8.0, 35.0 },
		comprimentoStuds = 4.3, emissivo = false, ossos = { "Root", "Head", "Spine1", "Spine2", "Spine3", "Spine4", "Tail" },
		nado = { freq = 0.85, fase = 0.9, eixo = "Z", amp = { Head = -0.035, Spine1 = 0.035, Spine2 = 0.06, Spine3 = 0.1, Spine4 = 0.16, Tail = 0.26 } },
	},
	peixe_peixe_aurora = {
		nome = "Peixe Aurora", raridade = "Secreto", regiao = nil,
		comprimento = { 30.0, 60.0 }, peso = { 0.5, 4.0 },
		comprimentoStuds = 1.7, emissivo = true, ossos = { "Root", "Head", "Spine1", "Spine2", "Spine3", "Spine4", "Tail" },
		nado = { freq = 1.0, fase = 0.85, eixo = "Z", amp = { Head = -0.05, Spine1 = 0.04, Spine2 = 0.07, Spine3 = 0.11, Spine4 = 0.15, Tail = 0.24 } },
	},
	peixe_salmao = {
		nome = "Salmão do Atlântico", raridade = "Raro", regiao = nil,
		comprimento = { 50.0, 120.0 }, peso = { 2.0, 30.0 },
		comprimentoStuds = 2.85, emissivo = false, ossos = { "Root", "Head", "Spine1", "Spine2", "Spine3", "Spine4", "Tail" },
		nado = { freq = 1.0, fase = 0.9, eixo = "Z", amp = { Head = -0.04, Spine1 = 0.035, Spine2 = 0.065, Spine3 = 0.1, Spine4 = 0.15, Tail = 0.23 } },
	},
	peixe_truta = {
		nome = "Truta arco-íris", raridade = "Incomum", regiao = nil,
		comprimento = { 25.0, 76.0 }, peso = { 0.2, 7.0 },
		comprimentoStuds = 1.8, emissivo = false, ossos = { "Root", "Head", "Spine1", "Spine2", "Spine3", "Spine4", "Tail" },
		nado = { freq = 1.2, fase = 0.9, eixo = "Z", amp = { Head = -0.045, Spine1 = 0.04, Spine2 = 0.07, Spine3 = 0.11, Spine4 = 0.16, Tail = 0.24 } },
	},
	peixe_truta_espectral = {
		nome = "Truta Espectral", raridade = "Mítico", regiao = "Misty Lake",
		comprimento = { 40.0, 90.0 }, peso = { 1.0, 9.0 },
		comprimentoStuds = 2.3, emissivo = true, ossos = { "Root", "Head", "Spine1", "Spine2", "Spine3", "Spine4", "Tail" },
		nado = { freq = 1.2, fase = 0.9, eixo = "Z", amp = { Head = -0.045, Spine1 = 0.04, Spine2 = 0.07, Spine3 = 0.11, Spine4 = 0.16, Tail = 0.24 } },
	},
}
