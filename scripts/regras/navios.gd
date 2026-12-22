class_name Navios
extends RefCounted
## Os navios: quanto levam, quanto aguentam, quanto custam e onde se compram.
##
## passo = no mapa, por hora · vel, viragem = na batalha naval · casco = quanto aguenta · embate = dano de abalroar

const TABELA := {
	"barca": {"nome": "Barca", "homens": 40, "carga": 60, "casco": 70, "passo": 105.0, "ouro": 120, "vel": 34.0, "viragem": 0.75, "embate": 10.0, "tiro": 0.6, "remos": 0.35, "reinos": [0, 1, 2, 3, 4, 5, 6, 7, 8],
		"descricao": "Pequena e barata. Chega para começar."},
	"dracar": {"nome": "Dracar", "homens": 60, "carga": 40, "casco": 90, "passo": 140.0, "ouro": 280, "vel": 46.0, "viragem": 0.85, "embate": 16.0, "tiro": 0.6, "remos": 0.8, "reinos": [2],
		"descricao": "Rápido, à vela ou a remos. Os nórdicos saltam dele para dentro dos outros."},
	"gale": {"nome": "Galé", "homens": 90, "carga": 80, "casco": 130, "passo": 118.0, "ouro": 430, "vel": 40.0, "viragem": 0.6, "embate": 42.0, "tiro": 1.0, "remos": 1.0, "reinos": [3, 4, 7],
		"descricao": "Tem esporão à proa e anda a remos contra o vento. Feita para abalroar."},
	"nau": {"nome": "Nau", "homens": 130, "carga": 260, "casco": 220, "passo": 100.0, "ouro": 760, "vel": 36.0, "viragem": 0.38, "embate": 26.0, "tiro": 1.8, "remos": 0.0, "reinos": [5, 6, 7],
		"descricao": "Alta e pesada, com castelos cheios de besteiros. Precisa de bom vento."},
	"brulote": {"nome": "Navio de fogo", "homens": 6, "carga": 0, "casco": 40, "passo": 110.0, "ouro": 90, "vel": 44.0, "viragem": 0.7, "embate": 6.0, "tiro": 0.0, "remos": 0.3, "reinos": [1, 7, 8],
		"descricao": "Velho, cheio de pez e lenha. Encosta-se ao inimigo e arde com ele."},
}

const NOMES := ["Andorinha", "Gaivota", "Estrela do Mar", "Sereia", "Viúva Negra", "Cavalo-Marinho", "Boa Hora", "Lança do Rei", "Maré Alta", "Falcão", "Raia", "Tormenta", "Santelmo", "Corvo Branco", "Dona Rita", "Lobo do Mar"]


const NOMES_PIRATAS := ["Vingança", "Dente Podre", "Afogado", "Ratazana", "Boca do Inferno", "Osso Velho", "Maldita", "Sem Perdão", "Tubarão", "Noiva Morta"]


static func novo(tipo: String, r: RandomNumberGenerator, nomes: Array = NOMES) -> Dictionary:
	return {"tipo": tipo, "casco": int(TABELA[tipo]["casco"]), "nome": nomes[r.randi() % nomes.size()]}
