class_name Poderes
extends RefCounted
## O que cada companheiro sabe fazer numa batalha, uma vez (duas, se te for leal até ao fim).
## Só o faz por quem confia: três corações abrem o poder, quatro tornam-no mais forte, cinco dão-lhe segunda vez.

const ABRE := 50.0
const FORTE := 70.0
const DUAS := 90.0

const P := {
	"brites": {"nome": "Atrás de mim!", "ic": "sword-clash", "faz": "Durante 15 segundos, as tuas tropas batem muito mais forte."},
	"tome": {"nome": "Emboscada", "ic": "binoculars", "faz": "Assusta e baralha a unidade inimiga mais perto, ou a que estiver debaixo do rato."},
	"inacia": {"nome": "Ligaduras", "ic": "healing", "faz": "A tua unidade mais ferida recupera parte dos homens."},
	"baltasar": {"nome": "Estacas", "ic": "compass", "faz": "Durante 20 segundos, as tuas tropas aguentam muito melhor."},
	"leonor": {"nome": "Um saco de moedas", "ic": "two-coins", "faz": "A unidade inimiga menos disciplinada perde a vontade de lutar."},
	"gil": {"nome": "A balada", "ic": "lyre", "faz": "Toda a tua hoste ganha moral, e quem fugia volta a formar."},
	"zuleima": {"nome": "Chuva de setas", "ic": "ship-wheel", "faz": "Os teus arqueiros recebem setas e disparam a dobrar durante 14 segundos."},
	"ursel": {"nome": "O urro", "ic": "anvil", "faz": "Todos os inimigos que estão a lutar perdem moral."},
	"bento": {"nome": "Nem um passo atrás", "ic": "prayer", "faz": "Durante 15 segundos, nenhuma unidade tua quebra."},
	"xica": {"nome": "O punhal", "ic": "drama-masks", "faz": "Ataca a guarda do general inimigo. Toda a hoste dele o sente."},
}


## O que está escrito sobre um poder, seja de um companheiro ou dos magos.
static func ficha(id: String) -> Dictionary:
	return Magia.F[id] if Magia.e_um(id) else (Especiais.ficha(id) if Especiais.e_um(id) else P[id])


## Os poderes que levas para a batalha: [{id, forte, vezes}]
static func da_companhia(m: Mundo) -> Array:
	var out := []
	for id: String in P:
		if m.herois.has(id) and Herois.apto(m, id) and int(m.herois[id]["onde"]) < 0 and float(m.herois[id]["leal"]) >= ABRE:
			var l := float(m.herois[id]["leal"])
			out.append({"id": id, "forte": l >= FORTE, "vezes": 2 if l >= DUAS else 1})
	return out


static func _reforco(b: Batalha, campo: String, f: float, dura: float) -> void:
	for u in b.vivas:
		if u.lado == 0:
			u.set(campo, float(u.get(campo)) * f)
			b.reforcos.append({"u": u.id, "c": campo, "f": f, "ate": b.tempo + dura})


## Devolve false se não havia em quem o usar (e nesse caso não se gasta).
static func usar(b: Batalha, p: Dictionary, alvo: Unidade = null, onde: Vector2 = Vector2.INF) -> bool:
	if Especiais.e_um(String(p["id"])):
		return Especiais.usar(b, String(p["id"]), alvo, onde)
	if Magia.e_um(String(p["id"])):
		return Magia.usar(b, p, alvo, onde)
	if int(p["vezes"]) <= 0 or not b.comecou or b.acabou:
		return false
	var forte: bool = p["forte"]
	var x := b.larg / 2.0
	var y := b.alt / 2.0
	var meus: Array[Unidade] = []
	var deles: Array[Unidade] = []
	for u in b.vivas:
		if u.estado == Unidade.OK:
			(meus if u.lado == 0 else deles).append(u)
	if meus.is_empty() or (deles.is_empty() and p["id"] not in ["inacia", "gil"]):
		return false
	x = meus[0].x
	y = meus[0].y
	match String(p["id"]):
		"brites":
			_reforco(b, "mult_golpe", 1.5 if forte else 1.32, 15.0)
		"baltasar":
			_reforco(b, "mult_guarda", 1.6 if forte else 1.4, 20.0)
		"tome":
			var e := alvo
			if e == null or e.lado == 0 or e.estado != Unidade.OK:
				for d in deles:
					if e == null or e.lado == 0 or Batalha.dist(d, meus[0]) < Batalha.dist(e, meus[0]):
						e = d
			b._abalo(e, 40.0 if forte else 28.0, Lingua.t("Emboscada"))
			e.desordem = maxf(e.desordem, 5.0)
			x = e.x
			y = e.y
		"inacia":
			var pior: Unidade = null
			for u2 in meus:
				if not u2.e_general and u2.homens < u2.homens_max and (pior == null or u2.homens_max - u2.homens > pior.homens_max - pior.homens):
					pior = u2
			if pior == null:
				return false
			var volta := maxi(3, roundi((pior.homens_max - pior.homens) * (0.45 if forte else 0.3)))
			pior.homens = mini(pior.homens_max, pior.homens + volta)
			b.perdas[0] = maxi(0, b.perdas[0] - volta)
			b.forma(pior)
			x = pior.x
			y = pior.y
		"leonor":
			var mole: Unidade = null
			for d2 in deles:
				if not d2.e_general and (mole == null or d2.tipo.disciplina < mole.tipo.disciplina):
					mole = d2
			if mole == null:
				return false
			mole.moral -= 60.0 if forte else 42.0
			mole.motivo = Lingua.t("Compraram-nos")
			mole.t_motivo = b.tempo
			x = mole.x
			y = mole.y
		"gil":
			for u3 in b.vivas:
				if u3.lado != 0:
					continue
				u3.moral = minf(100.0, u3.moral + (22.0 if forte else 15.0))
				if u3.estado == Unidade.FUGA and not u3.desfeita:
					u3.prox_reagrupar = b.tempo
					u3.moral = maxf(u3.moral, 38.0)
		"zuleima":
			var ha := false
			for u4 in meus:
				if u4.atira:
					ha = true
					u4.flechas += 10 if forte else 6
					u4.recarga = 0.0
			if not ha:
				return false
			_reforco(b, "mult_tiro", 2.4 if forte else 1.9, 14.0)
		"ursel":
			var n := 0
			for d3 in deles:
				if d3.em_combate:
					n += 1
					b._abalo(d3, 24.0 if forte else 17.0, Lingua.t("Um urro medonho"))
			if n == 0:
				return false
		"bento":
			for u5 in meus:
				u5.firme_ate = b.tempo + (20.0 if forte else 14.0)
				u5.moral = maxf(u5.moral, 25.0)
		"xica":
			var g := b.generais[1]
			if g == null or g.estado != Unidade.OK:
				return false
			b._baixas(g, g.homens * (0.45 if forte else 0.3), Contacto.RETAGUARDA, null, "corpo")
			for d4 in deles:
				b._abalo(d4, 9.0 if forte else 6.0, Lingua.t("Alguém feriu o chefe deles"))
			x = g.x
			y = g.y
	p["vezes"] = int(p["vezes"]) - 1
	b._ev({"tipo": "poder", "id": p["id"], "lado": 0, "x": x, "y": y})
	return true


## Os reforços acabam-se.
static func passo(b: Batalha) -> void:
	for i in range(b.reforcos.size() - 1, -1, -1):
		var r: Dictionary = b.reforcos[i]
		if b.tempo >= float(r["ate"]):
			var u := b.unidades[int(r["u"])]
			u.set(r["c"], float(u.get(r["c"])) / float(r["f"]))
			b.reforcos.remove_at(i)
