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
	# ---- as tropas próprias de cada reino ----
	"machados": {
		"nome": "Machados do Norte", "papel": "linha", "homens": 72, "fileiras": 3, "esp_x": 10.0, "esp_y": 9.0,
		"passo": 16.0, "corrida": 29.0, "viragem": 2.0,
		"ataque": 20.0, "defesa": 9.0, "armadura": 0.25, "carga": 16.0,
		"moral": 88.0, "disciplina": 0.45, "impetuoso": true,
		"descricao": "Skjold. Batem como trovões e não esperam por ordens. Uma linha de lanças ou uma chuva de flechas trava-os.",
	},
	"falange": {
		"nome": "Falange", "papel": "linha", "homens": 112, "fileiras": 4, "esp_x": 8.0, "esp_y": 8.0,
		"passo": 11.0, "corrida": 16.0, "viragem": 1.0,
		"ataque": 11.0, "defesa": 20.0, "armadura": 0.5, "carga": 6.0, "anti_cav": 2.0, "trava_cargas": true,
		"moral": 76.0, "disciplina": 0.8, "parede": true, "quadrado": true,
		"descricao": "Helara. De frente é um muro de lanças. Vira-se devagar: pelo flanco desfaz-se.",
	},
	"carros": {
		"nome": "Carros de guerra", "papel": "cav", "cavalaria": true, "homens": 28, "fileiras": 2, "esp_x": 20.0, "esp_y": 24.0,
		"passo": 28.0, "corrida": 58.0, "viragem": 1.5,
		"ataque": 15.0, "defesa": 11.0, "armadura": 0.45, "carga": 36.0,
		"moral": 74.0, "disciplina": 0.55, "firmeza": 0.7,
		"descricao": "Rio Dourado. A carga abre linhas inteiras em campo aberto. Na mata, na lama e nos vaus não valem nada.",
	},
	"retentores": {
		"nome": "Retentores", "papel": "linha", "homens": 72, "fileiras": 3, "esp_x": 10.0, "esp_y": 9.0,
		"passo": 15.0, "corrida": 26.0, "viragem": 2.3,
		"ataque": 18.0, "defesa": 13.0, "armadura": 0.45, "carga": 10.0,
		"moral": 92.0, "disciplina": 0.9,
		"descricao": "Harmonia Eterna. Poucos, com honra e muito treino. Quase nunca fogem.",
	},
	"arqcav": {
		"nome": "Arqueiros a cavalo", "papel": "tiro", "cavalaria": true, "homens": 36, "fileiras": 2, "esp_x": 14.0, "esp_y": 17.0,
		"passo": 32.0, "corrida": 60.0, "viragem": 2.8,
		"ataque": 7.0, "defesa": 6.0, "armadura": 0.2, "carga": 8.0,
		"moral": 64.0, "disciplina": 0.6, "alcance": 230.0, "flechas": 26, "recarga": 3.0,
		"descricao": "Harmonia Eterna. Disparam e afastam-se. Não os deixes ser apanhados.",
	},
	"besteiros": {
		"nome": "Besteiros", "papel": "tiro", "homens": 60, "fileiras": 2, "esp_x": 10.0, "esp_y": 10.0,
		"passo": 14.0, "corrida": 22.0, "viragem": 2.0,
		"ataque": 7.0, "defesa": 9.0, "armadura": 0.35, "carga": 1.0,
		"moral": 62.0, "disciplina": 0.7, "alcance": 350.0, "flechas": 18, "recarga": 5.6, "perfura": 0.55,
		"descricao": "Serenna. Disparam devagar, mas o virote fura qualquer couraça. A chuva não lhes faz bem.",
	},
	"corsarios": {
		"nome": "Corsários", "papel": "linha", "homens": 80, "fileiras": 3, "esp_x": 10.0, "esp_y": 9.0,
		"passo": 18.0, "corrida": 31.0, "viragem": 2.4,
		"ataque": 14.0, "defesa": 8.0, "armadura": 0.12, "carga": 11.0,
		"moral": 60.0, "disciplina": 0.35, "impetuoso": true,
		"descricao": "Piratas. Rápidos, sem ordem nenhuma. No convés de um navio valem o dobro.",
	},
	# ---- criaturas, canhões de fogo e magos (ver colossos.gd) ----
	"golem": {
		"nome": "Golem de brasa", "papel": "linha", "homens": 80, "por_figura": 12.0, "fileiras": 2, "esp_x": 18.0, "esp_y": 18.0, "colosso": true, "moral": 100.0,
		"passo": 12.0, "corrida": 20.0, "viragem": 1.4,
		"ataque": 30.0, "defesa": 24.0, "armadura": 0.7, "carga": 24.0, "firmeza": 0.45, "disciplina": 0.8,
		"descricao": "Korvath. Lento e muito duro. Deixa o chão a arder onde bate.",
	},
	"troll": {
		"nome": "Troll da neve", "papel": "linha", "homens": 70, "por_figura": 12.0, "fileiras": 2, "esp_x": 18.0, "esp_y": 18.0, "colosso": true, "moral": 100.0,
		"passo": 16.0, "corrida": 28.0, "viragem": 1.6,
		"ataque": 34.0, "defesa": 16.0, "armadura": 0.3, "carga": 26.0, "firmeza": 0.5, "disciplina": 0.6,
		"descricao": "Skjold. Cada pancada apanha tudo à frente dele. Cura-se a lutar, mas as flechas doem-lhe.",
	},
	"minotauro": {
		"nome": "Minotauro", "papel": "linha", "homens": 70, "por_figura": 12.0, "fileiras": 2, "esp_x": 18.0, "esp_y": 18.0, "colosso": true, "moral": 100.0,
		"passo": 19.0, "corrida": 36.0, "viragem": 2.0,
		"ataque": 36.0, "defesa": 16.0, "armadura": 0.4, "carga": 38.0, "firmeza": 0.5, "disciplina": 0.55, "impetuoso": true,
		"descricao": "Helara. A carga dele desfaz paredes de escudos.",
	},
	"escorpiao": {
		"nome": "Escorpião da areia", "papel": "linha", "homens": 70, "por_figura": 12.0, "fileiras": 2, "esp_x": 18.0, "esp_y": 18.0, "colosso": true, "moral": 100.0,
		"passo": 17.0, "corrida": 30.0, "viragem": 1.8,
		"ataque": 26.0, "defesa": 24.0, "armadura": 0.7, "carga": 20.0, "firmeza": 0.45, "disciplina": 0.8,
		"descricao": "Rio Dourado. Quem ele pica continua a perder homens durante uns segundos.",
	},
	"leao": {
		"nome": "Leão de jade", "papel": "linha", "homens": 75, "por_figura": 12.0, "fileiras": 2, "esp_x": 18.0, "esp_y": 18.0, "colosso": true, "moral": 100.0,
		"passo": 18.0, "corrida": 34.0, "viragem": 2.0,
		"ataque": 28.0, "defesa": 22.0, "armadura": 0.6, "carga": 26.0, "firmeza": 0.4, "disciplina": 0.95,
		"descricao": "Harmonia Eterna. Perto dele, as tuas tropas não fogem.",
	},
	"grifo": {
		"nome": "Grifo", "papel": "cav", "homens": 60, "por_figura": 12.0, "fileiras": 2, "esp_x": 18.0, "esp_y": 18.0, "colosso": true, "moral": 100.0,
		"passo": 34.0, "corrida": 66.0, "viragem": 2.8,
		"ataque": 26.0, "defesa": 15.0, "armadura": 0.3, "carga": 34.0, "firmeza": 0.6, "disciplina": 0.7,
		"descricao": "Aldermar. Muito rápido. Passa por cima de rios e apanha arqueiros.",
	},
	"canhao": {
		"nome": "Canhão de fogo", "papel": "tiro", "homens": 40, "por_figura": 12.0, "fileiras": 2, "esp_x": 18.0, "esp_y": 18.0, "colosso": true, "moral": 100.0,
		"passo": 10.0, "corrida": 14.0, "viragem": 1.2,
		"ataque": 6.0, "defesa": 6.0, "armadura": 0.3, "carga": 2.0, "firmeza": 0.6, "disciplina": 0.7,
		"descricao": "Serenna e corsários. Dispara bolas de fogo de muito longe. Se lhe chegarem perto, está perdido.",
	},
	"magos": {
		"nome": "Círculo de magos", "papel": "tiro", "homens": 36, "por_figura": 12.0, "fileiras": 2, "esp_x": 18.0, "esp_y": 18.0, "colosso": true, "moral": 100.0,
		"passo": 15.0, "corrida": 24.0, "viragem": 2.0,
		"ataque": 8.0, "defesa": 8.0, "armadura": 0.1, "carga": 2.0, "firmeza": 0.6, "disciplina": 0.8,
		"descricao": "Atiram faíscas de longe e dão-te três feitiços por batalha: meteoro, geada e raio.",
	},
	"lobo": {
		"nome": "Lobisomem", "papel": "linha", "homens": 60, "por_figura": 12.0, "fileiras": 2, "esp_x": 18.0, "esp_y": 18.0, "colosso": true, "moral": 100.0,
		"passo": 22.0, "corrida": 46.0, "viragem": 2.6,
		"ataque": 34.0, "defesa": 15.0, "armadura": 0.25, "carga": 30.0, "firmeza": 0.5, "disciplina": 0.5, "impetuoso": true,
		"descricao": "Mata da Penumbra. Cura-se com cada dentada e de noite bate mais forte.",
	},
	"cogumelo": {
		"nome": "Cogumelo ancião", "papel": "linha", "homens": 85, "por_figura": 12.0, "fileiras": 2, "esp_x": 18.0, "esp_y": 18.0, "colosso": true, "moral": 100.0,
		"passo": 11.0, "corrida": 18.0, "viragem": 1.4,
		"ataque": 24.0, "defesa": 26.0, "armadura": 0.55, "carga": 16.0, "firmeza": 0.4, "disciplina": 0.9,
		"descricao": "Bosque Lilás. Muito duro. Os esporos deixam o inimigo a dormir em pé.",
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
