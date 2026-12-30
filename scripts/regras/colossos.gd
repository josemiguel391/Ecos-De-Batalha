class_name Colossos
extends RefCounted
## As criaturas grandes, os canhões de fogo e os magos. Cada um é uma unidade de um só corpo: os "homens" são a vida que lhe resta.
## O desenho está em imagens/colossos.png (uma linha por tipo, pela ordem de ORDEM; ver ferramentas/moldes/bichos.py).

const ORDEM := ["golem", "troll", "minotauro", "escorpiao", "leao", "grifo", "canhao", "magos", "lobo", "cogumelo"]
const DE := {1: "golem", 2: "troll", 3: "minotauro", 4: "escorpiao", 5: "leao", 6: "grifo", 7: "canhao", 8: "canhao"}
const BICHOS := ["golem", "troll", "minotauro", "escorpiao", "leao", "grifo", "lobo", "cogumelo"]
const VIDA := {"golem": 80, "troll": 70, "minotauro": 70, "escorpiao": 70, "leao": 75, "grifo": 60, "canhao": 40, "magos": 36, "lobo": 60, "cogumelo": 85}
const CUSTO := {"golem": 900, "troll": 800, "minotauro": 850, "escorpiao": 850, "leao": 900, "grifo": 900, "canhao": 600, "magos": 700, "lobo": 900, "cogumelo": 900}
const MEDO := 165.0                     ## até onde um bicho assusta
const LEVA := 2                         ## quantos cabem na companhia
const FAZ := {
	"golem": "Lento e duro. Deixa o chão a arder onde bate.",
	"troll": "Cada pancada apanha tudo o que estiver à frente. Cura-se enquanto luta.",
	"minotauro": "Carrega e desfaz paredes de escudos.",
	"escorpiao": "O veneno continua a matar depois da picada.",
	"leao": "Perto dele, as tuas tropas não fogem.",
	"grifo": "Rápido. Passa por cima de rios e apanha arqueiros.",
	"canhao": "Dispara bolas de fogo de muito longe. Protege-o: de perto não vale nada.",
	"magos": "Dão-te três feitiços por batalha: fogo, gelo e raio.",
	"lobo": "Rápido. Cura-se com cada dentada, e de noite bate mais forte.",
	"cogumelo": "Aguenta tudo. Os esporos dele põem o inimigo a dormir em pé.",
}


static func e_um(tipo: String) -> bool:
	return tipo in ORDEM


static func linha(tipo: String) -> int:
	return ORDEM.find(tipo)


static func spec(tipo: String) -> Dictionary:
	return {"tipo": tipo, "nome": Lingua.t(Tipos.de(tipo).nome), "homens": VIDA[tipo], "max": VIDA[tipo]}


## Os que a companhia leva.
static func meus(m: Mundo) -> Array:
	var eu := m.jogador()
	if eu == null:
		return []
	return eu.unidades.filter(func(u: Dictionary) -> bool: return e_um(String(u["tipo"])) and int(u["homens"]) > 0)


## O que se pode contratar nesta povoação: o da terra e, nas cidades dos reinos, os magos.
static func ha(m: Mundo, i: int) -> Array:
	var p := m.pov[i]
	var r := int(p.get("terra", p["lado"]))
	if p["tipo"] != "cidade" or not DE.has(r):
		return []
	# as bestas não se vendem: domam-se ou matam-se
	return ["magos", "canhao"] if r == 7 else (["magos"] if r < 7 else ["canhao"])


## O que falta para o levares ("" se nada).
static func falta(m: Mundo, i: int, tipo: String) -> String:
	var dono := int(m.pov[i]["lado"])
	var ja := meus(m)
	for u: Dictionary in ja:
		if u["tipo"] == tipo:
			return m.L("Já levas um igual.")
	if ja.size() >= LEVA:
		return m.L("Só cabem dois destes na companhia.")
	if m.jogador().unidades.size() >= 9:
		return m.L("Já tens nove unidades.")
	if dono > 0 and dono < m.relacao.size() and m.relacao[dono] < 10.0:
		return m.L("Precisas de 10 de amizade com este reino.")
	if m.jogador().ouro < CUSTO[tipo]:
		return m.L("Custa %d de ouro.") % CUSTO[tipo]
	return ""


static func levar(m: Mundo, i: int, tipo: String) -> void:
	if falta(m, i, tipo) != "":
		return
	Contas.por("gente")
	m.jogador().ouro -= CUSTO[tipo]
	m.jogador().unidades.append(spec(tipo))
	var vistos: Array = m.gloria.get_or_add("contos", [])
	if not tipo in vistos:
		vistos.append(tipo)
		m.gloria["conto"] = {"id": tipo, "dados": {}}
	m._ev({"tipo": "beira", "ic": "laurels", "texto": m.L("%s juntou-se à companhia.") % m.L(Tipos.de(tipo).nome)})


## Curam-se devagar.
static func dia(m: Mundo) -> void:
	for h in m.hostes:
		for u in h.unidades:
			if e_um(String(u["tipo"])) and int(u["homens"]) > 0:
				u["homens"] = mini(int(u["max"]), int(u["homens"]) + 9)


# ---------- na batalha ----------

static func passo(b: Batalha, dt: float) -> void:
	for u in b.vivas:
		if u.veneno > 0.0 and u.estado != Unidade.FORA:
			# o veneno do escorpião
			u.veneno -= dt
			u.gota += dt * 0.55
			if u.gota >= 1.0:
				u.gota -= 1.0
				b._baixas(u, 1.0, Contacto.FRENTE, null, "veneno")
		if not u.tipo.colosso or u.estado != Unidade.OK or u.a_dormir != 0.0:
			continue
		var ch := u.tipo.chave
		if Especiais.E.has(ch):
			if Especiais.ocupado(b, u):
				Especiais.passo(b, u)
				continue
			Especiais.pensar(b, u)
		u.pisa -= dt * (1.7 if u.furia_ate > b.tempo else 1.0)
		if ch == "troll" and u.homens < u.homens_max:
			u.gota += dt * 0.45
			if u.gota >= 1.0:
				u.gota -= 1.0
				u.homens += 1
		if ch in BICHOS:
			for e in b.vivas:
				if e == u or e.estado != Unidade.OK or e.tipo.colosso:
					continue
				var d := Batalha.dist(u, e)
				if e.lado != u.lado and d < MEDO:
					e.moral -= dt * (1.1 if u.cacado <= 1.0 else 0.4) * (1.35 - e.tipo.disciplina) * (1.0 - d / (MEDO * 1.25))
					if e.moral < 30.0 and b.tempo - e.t_motivo > 2.0:
						e.motivo = Lingua.t("Têm medo do bicho")
						e.t_motivo = b.tempo
				elif e.lado == u.lado and ch == "leao" and d < 210.0:
					e.moral = maxf(e.moral, 14.0)
		if u.pisa <= 0.0:
			_golpe(b, u)


## O inimigo que mais vale a pena acertar de longe.
static func _alvo(b: Batalha, u: Unidade, ate: float) -> Unidade:
	var alvo: Unidade = null
	for e in b.vivas:
		if e.lado != u.lado and e.estado == Unidade.OK and not e.oculta and Batalha.dist(e, u) < ate and (alvo == null or e.homens > alvo.homens):
			alvo = e
	return alvo


static func _golpe(b: Batalha, u: Unidade) -> void:
	var ch := u.tipo.chave
	if ch in ["canhao", "magos"]:
		u.pisa = 0.8
		if u.em_combate or u.vel > 2.0 or not b.comecou:
			return
		var alvo := _alvo(b, u, 520.0 if ch == "canhao" else 330.0)
		if alvo == null:
			return
		u.t_pisa = b.tempo
		if ch == "canhao":
			u.pisa = 7.5
			Magia.disparar(b, u, alvo)
			return
		u.pisa = 5.0
		if u.lado == 1 and u.feitos < 3 and b.tempo > 14.0 + 22.0 * u.feitos:
			# os magos do outro lado também têm os três feitiços
			Magia.lancar(b, 1, ["fogo", "raio", "gelo"][(u.id + u.feitos) % 3], alvo)
			u.feitos += 1
			return
		b._ev({"tipo": "faisca", "u": u.id, "lado": u.lado, "x": alvo.x, "y": alvo.y, "x0": u.x, "y0": u.y})
		b._baixas(alvo, b.rng.randf_range(1.5, 3.2), Contacto.FRENTE, u, "magia")
		return
	if not u.em_combate:
		u.pisa = minf(u.pisa, 0.0)
		return
	u.pisa = {"troll": 4.4, "golem": 4.2, "minotauro": 3.6, "grifo": 3.2, "leao": 3.8, "escorpiao": 3.8, "lobo": 2.8, "cogumelo": 4.8}.get(ch, 4.2) * b.rng.randf_range(0.85, 1.15)
	u.t_pisa = b.tempo
	var raio := 78.0 if ch == "troll" else 58.0
	var n := 0
	for e2 in b.vivas:
		if e2.lado == u.lado or e2.estado == Unidade.FORA or b.folga(u, e2) > raio * 0.45:
			continue
		n += 1
		var q: float = b.rng.randf_range(3.0, 6.0) * {"minotauro": 1.25, "golem": 1.15, "grifo": 0.9, "escorpiao": 0.7, "lobo": 1.25 if b.noite > 0.4 else 0.85, "cogumelo": 0.8}.get(ch, 0.9)
		b._baixas(e2, q * (0.8 if e2.tipo.colosso else 1.0), Contacto.FRENTE, u, "pisada")
		if ch == "escorpiao":
			e2.veneno = maxf(e2.veneno, 9.0 if u.cacado <= 1.0 else 3.0)
		elif ch == "lobo":
			u.homens = mini(u.homens_max, u.homens + 2)
		elif ch == "cogumelo":
			e2.gelado = maxf(e2.gelado, b.tempo + 3.5)
			e2.folego = maxf(0.0, e2.folego - 9.0)
		if not e2.tipo.colosso:
			b._abalo(e2, 7.0 if u.cacado <= 1.0 else 3.5, Lingua.t("O bicho acertou-lhes"))
			e2.desordem = maxf(e2.desordem, 2.2)
			if ch == "minotauro" and e2.parede:
				e2.parede = false
				b.forma(e2)
	if n > 0:
		b._ev({"tipo": "pisada", "u": u.id, "lado": u.lado, "x": u.x + cos(u.dir) * 34.0, "y": u.y + sin(u.dir) * 34.0, "bicho": ch})
