class_name Vitoria
extends RefCounted
## Como se ganha a campanha: pela conquista, pelo comércio, pela cultura ou como doge. Depois de ganhar, podes continuar.

const CIDADES := 5
const COMERCIO := 500.0
const MARAVILHAS := 3
const DOGE := 3
const M := {
	"conquista": {"nome": "Conquistador", "ic": "castle", "faz": "Ter 5 das 9 grandes cidades.", "fim": "Cinco grandes cidades abrem as portas quando chegas. Os mapas novos já trazem o teu nome."},
	"comercio": {"nome": "Senhor das rotas", "ic": "trade", "faz": "Ganhar 500 de ouro por dia nas zonas de comércio.", "fim": "Não há saco de trigo nem fardo de seda que mude de mãos sem te deixar uma moeda."},
	"cultura": {"nome": "Idade de ouro", "ic": "lyre", "faz": "Aprender «Idade de ouro» e ter 3 maravilhas de pé.", "fim": "Vêm de longe só para ver. Daqui a mil anos ainda se há de falar destes dias."},
	"doge": {"nome": "Doge de Serenna", "ic": "vote", "faz": "Ganhar 3 eleições em Serenna.", "fim": "Três mandatos. Serenna já não se lembra de como era antes de ti."},
}


static func medida(m: Mundo, id: String) -> Array:
	match id:
		"conquista":
			var n := 0
			for p in m.pov:
				if p["tipo"] == "cidade" and int(p["lado"]) == 0:
					n += 1
			return [n, CIDADES]
		"comercio":
			var g := 0.0
			for z in m.zonas:
				g += float(z["ganhas"])
			return [roundi(g), int(COMERCIO)]
		"cultura":
			var w := 0
			for p2 in m.pov:
				if int(p2["marav"]) == 1 and int(p2["lado"]) == 0:
					w += 1
			return [mini(w, MARAVILHAS) + (1 if "idade_ouro" in m.sabidos else 0), MARAVILHAS + 1]
		_:
			return [int(m.gloria.get("doge", 0)), DOGE]


static func dia(m: Mundo) -> void:
	if String(m.gloria.get("ganhou", "")) != "":
		return
	for id: String in M:
		var q := medida(m, id)
		if int(q[0]) >= int(q[1]):
			m.gloria["ganhou"] = id
			m.gloria["dia"] = m.dia()
			m._ev({"tipo": "vitoria", "ic": M[id]["ic"], "texto": m.L("Ganhaste a campanha: %s!") % m.L(M[id]["nome"])})
			return
