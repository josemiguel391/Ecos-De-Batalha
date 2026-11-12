class_name Tipos
extends RefCounted
## Tabela dos tipos de tropa. É aqui que se mexe nos números de cada um.
## Os nomes dos campos são os de tipo_unidade.gd.

const TABELA := {
	"lanceiros": {
		"nome": "Lanceiros", "papel": "linha", "homens": 96, "fileiras": 3, "esp_x": 9.0, "esp_y": 9.0,
		"passo": 15.0, "corrida": 25.0, "viragem": 1.9,
		"ataque": 10.0, "defesa": 14.0, "armadura": 0.35, "carga": 5.0, "anti_cav": 1.7, "trava_cargas": true,
		"moral": 70.0, "disciplina": 0.65, "parede": true, "quadrado": true,
		"descricao": "Linha firme. De frente, trava qualquer carga de cavalaria.",
	},
	"pesada": {
		"nome": "Infantaria pesada", "papel": "linha", "homens": 84, "fileiras": 3, "esp_x": 9.0, "esp_y": 9.0,
		"passo": 13.0, "corrida": 21.0, "viragem": 1.7,
		"ataque": 15.0, "defesa": 14.0, "armadura": 0.55, "carga": 8.0,
		"moral": 80.0, "disciplina": 0.75, "parede": true, "quadrado": true,
		"descricao": "Os melhores homens a pé. Lentos e difíceis de quebrar.",
	},
	"levas": {
		"nome": "Levas", "papel": "linha", "homens": 120, "fileiras": 4, "esp_x": 9.0, "esp_y": 9.0,
		"passo": 16.0, "corrida": 27.0, "viragem": 2.0,
		"ataque": 8.0, "defesa": 8.0, "armadura": 0.1, "carga": 6.0,
		"moral": 50.0, "disciplina": 0.3, "impetuoso": true,
		"descricao": "Camponeses armados. Muitos, mas quebram depressa e perseguem sem ordem.",
	},
	"arqueiros": {
		"nome": "Arqueiros", "papel": "tiro", "homens": 64, "fileiras": 2, "esp_x": 10.0, "esp_y": 10.0,
		"passo": 17.0, "corrida": 28.0, "viragem": 2.4,
		"ataque": 5.0, "defesa": 5.0, "armadura": 0.1, "carga": 1.0,
		"moral": 55.0, "disciplina": 0.5, "alcance": 320.0, "flechas": 22, "recarga": 3.4,
		"descricao": "Desgastam à distância. Corpo a corpo não aguentam nada.",
	},
	"cavalaria": {
		"nome": "Cavalaria", "papel": "cav", "cavalaria": true, "homens": 40, "fileiras": 2, "esp_x": 13.0, "esp_y": 17.0,
		"passo": 30.0, "corrida": 56.0, "viragem": 2.6,
		"ataque": 13.0, "defesa": 10.0, "armadura": 0.5, "carga": 26.0,
		"moral": 75.0, "disciplina": 0.6, "firmeza": 0.85, "cunha": true,
		"descricao": "A carga decide batalhas, pelo flanco ou pela retaguarda. Parada, morre.",
	},
	"general": {
		"nome": "General", "papel": "general", "cavalaria": true, "homens": 20, "fileiras": 2, "esp_x": 13.0, "esp_y": 17.0,
		"passo": 30.0, "corrida": 54.0, "viragem": 2.6,
		"ataque": 17.0, "defesa": 14.0, "armadura": 0.65, "carga": 22.0,
		"moral": 95.0, "disciplina": 0.9, "firmeza": 0.5, "aura": 240.0, "cunha": true,
		"descricao": "A guarda pessoal do general. Quem luta perto dele aguenta mais. Se ele cair, a hoste inteira sente.",
	},
}

static var _feitos := {}


## Devolve o tipo com esta chave ("lanceiros", "cavalaria", ...).
static func de(chave: String) -> TipoUnidade:
	if not _feitos.has(chave):
		var t := TipoUnidade.new()
		t.chave = chave
		var d: Dictionary = TABELA[chave]
		for k: String in d:
			assert(k in t, "Campo desconhecido na tabela de tipos: " + k)
			t.set(k, d[k])
		_feitos[chave] = t
	return _feitos[chave]
