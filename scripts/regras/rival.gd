class_name Rival
extends RefCounted
## Valdemar Corvo: um capitão como tu, com menos paciência. Cresce contigo, foge quando perde e volta com mais uma cicatriz.
## m.rival: {fase: nunca | longe | caca | morto | amigo, cic (0 a 2), prox (hora), hoste, eu (vezes que lhe ganhaste), ele}

const NOME := "Valdemar Corvo"
const HOMENS := "Os Corvos"


static func novo(m: Mundo) -> Dictionary:
	return {"fase": "nunca", "cic": 0, "prox": 24.0 * m.rng.randf_range(2.0, 3.5), "hoste": -1, "eu": 0, "ele": 0}


static func cara(m: Mundo) -> int:
	return 10 + clampi(int(m.rival.get("cic", 0)), 0, 2)


static func dia(m: Mundo) -> void:
	var r := m.rival
	var eu := m.jogador()
	if r.is_empty() or eu == null or r["fase"] in ["morto", "amigo"] or eu.no_mar or eu.em_pov >= 0 or not m.cena.is_empty() or not m.encontro.is_empty():
		return
	if r["fase"] == "caca":
		if m.hoste(int(r["hoste"])) == null:
			r["fase"] = "longe"
			r["prox"] = m.hora + 24.0 * 4.0
		return
	if m.hora < float(r["prox"]) or Vidas.rival_espera(m) or (Guia.a_ensinar(m) and m.vencidas < 1):
		return
	if r["fase"] == "nunca":
		r["fase"] = "longe"
		r["prox"] = m.hora + 24.0 * m.rng.randf_range(2.0, 3.0)
		m.cena = {"id": "rival_ola", "p": "ini"}
		return
	aparecer(m)


## Põe a hoste dele no encalço da companhia.
static func aparecer(m: Mundo) -> void:
	var eu := m.jogador()
	var s := Estrada.a_frente(m, eu, 1500.0)
	if s == Vector2.INF:
		return
	var k := int(m.rival["eu"])
	var n := clampi(roundi(eu.homens() * [0.75, 0.95, 1.1][mini(k, 2)]), 18, 420)
	var tr := [["general", 0, clampi(n / 9, 3, 16)], ["corsarios", 0, roundi(n * 0.35)], ["lanceiros", 0, roundi(n * 0.25)], ["arqueiros", 0, roundi(n * 0.15)]]
	tr.append(["cavalaria", 0, roundi(n * 0.15)] if k == 0 else ["pesada", 0, roundi(n * 0.2)])
	var h := m.nova_hoste(Mundo.BANDIDOS, HOMENS, s.x, s.y, tr)
	h.classe = "salteadores"
	h.ia_estado = "caca"
	h.casa = s
	h.ouro = 200 + 150 * k
	h.a_vista = true
	m.rival["hoste"] = h.id
	m.rival["fase"] = "caca"
	m.mandar_perseguir(h, eu)
	m._ev({"tipo": "rival", "ic": "skull-crossed-bones", "lado": 1, "texto": m.L("Bandeiras pretas na estrada. É o Valdemar Corvo, e vem direito a ti.")})


static func e_dele(m: Mundo, h: Hoste) -> bool:
	return h != null and int(m.rival.get("hoste", -1)) == h.id


## O que ele te grita antes da batalha.
static func grito(m: Mundo) -> String:
	return m.L(["«Dizem que és bom. Dizem isso de toda a gente que ainda não me conheceu.»",
		"«Vês esta cicatriz? É tua. Venho devolvê-la.»",
		"«Tiraste-me um olho. Com o outro vejo-te muito bem.»"][clampi(int(m.rival.get("cic", 0)), 0, 2)])


## Chamado depois de uma batalha contra a hoste dele.
static func depois(m: Mundo, ganhou: bool) -> void:
	var r := m.rival
	r["hoste"] = -1
	r["fase"] = "longe"
	r["prox"] = m.hora + 24.0 * m.rng.randf_range(3.5, 6.0)
	if ganhou:
		r["eu"] = int(r["eu"]) + 1
		m.cena = {"id": "rival_perdeu", "p": "ini"}
		if int(r["eu"]) < 3:
			r["cic"] = mini(2, int(r["cic"]) + 1)
	else:
		r["ele"] = int(r["ele"]) + 1
		m.cena = {"id": "rival_ganhou", "p": "ini"}


static func depois_do_duelo(m: Mundo, ganhou: bool) -> void:
	if ganhou:
		m.cena = {"id": "rival_fim", "p": "ini"}
	else:
		m.rival["prox"] = m.hora + 24.0 * 4.0
		m.rival["eu"] = 2
		Estrada._animo(m, -5.0)
		Estrada._fim(m, m.L("Podia ter acabado contigo. Em vez disso, limpa a espada na tua capa e vai-se embora. «Assim não tem graça. Treina.»"))
		m.cena["id"] = "rival_perdeu"


static func cena(m: Mundo) -> Dictionary:
	var c := m.cena
	var r := m.rival
	if c["p"] == "duelo":
		return Estrada._duelo(m)
	var q := {"cara": cara(m), "nome": m.L(NOME), "fala": "", "op": []}
	var o: Array = q["op"]
	if c["p"] == "fim":
		q["fala"] = c["txt"]
		o.append(Estrada._op(m.L("Seguir caminho"), func() -> void: m.cena = {}))
		return q
	match String(c["id"]):
		"rival_ola" when Vidas.tem(m, "mercenario"):
			q["fala"] = m.L("Olha quem ele é. Julguei que tinham ficado todos naquele campo. Não leves a mal: pagavam bem e vocês eram muitos.")
			o.append(Estrada._op(m.L("Vais devolver cada moeda."), func() -> void:
				Estrada._animo(m, 4.0)
				Estrada._fim(m, m.L("«Já a gastei», diz ele, e abre a capa para se ver o forro. É um bom forro."))))
			o.append(Estrada._op(m.L("Quanto valíamos?"), func() -> void: Estrada._fim(m, m.L("Pensa um bocado. «Trinta moedas cada um. Tu, trinta e duas.» Parece convencido de que isso te consola."))))
			o.append(Estrada._op(m.L("Deixar a Brites responder."), func() -> void:
				Vidas._leal(m, "brites", 6.0)
				r["prox"] = m.hora + 24.0
				Estrada._fim(m, m.L("A Brites não responde. Atira-lhe uma bota. Acerta."))))
		"rival_ola":
			q["fala"] = m.L("Então és tu a nova companhia de que toda a gente fala. Pensei que fosses mais alto. Chamo-me Valdemar Corvo. Decora o nome: vais precisar dele para as desculpas.")
			o.append(Estrada._op(m.L("E eu sou quem te vai ganhar."), func() -> void:
				Estrada._animo(m, 3.0)
				Estrada._fim(m, m.L("Ri-se com vontade. «Gosto de ti. É uma pena.» Afasta-se devagar, para se ver que não tem pressa."))))
			o.append(Estrada._op(m.L("Há estrada para os dois."), func() -> void: Estrada._fim(m, m.L("«Não há», diz ele, e olha para a estrada como quem a mede."))))
			o.append(Estrada._op(m.L("Desculpa, quem?"), func() -> void:
				Estrada._todos(m, 2.0)
				r["prox"] = m.hora + 24.0 * 1.5
				Estrada._fim(m, m.L("Fica vermelho até às orelhas. A companhia ainda se ri à noite. Ele, com certeza, não."))))
		"rival_perdeu":
			var k := int(r["eu"])
			if k >= 3:
				q["fala"] = m.L("Chega de homens. Já enterrei que chegue por causa disto. Só tu e eu, aqui, agora.")
				o.append(Estrada._op(m.L("Só tu e eu."), func() -> void: Estrada.desafiar(m, "rival", cara(m), m.L(NOME), 0.22)))
				o.append(Estrada._op(m.L("Vai para casa, Valdemar."), func() -> void:
					r["fase"] = "morto"
					Estrada._todos(m, 3.0)
					Cronica.nota(m, "paz", m.L("O homem que foi para casa"), m.L("Valdemar Corvo pousou a espada na estrada e foi-se embora a pé. Ninguém o seguiu."))
					Estrada._fim(m, m.L("Fica muito tempo a olhar para ti com o olho que lhe resta. Depois pousa a espada na estrada e vai-se embora a pé."))))
			else:
				q["fala"] = m.L(["Foge a cavalo com a cara aberta de cima a baixo. Vira-se só uma vez. «Vou guardar esta cicatriz», grita, «para saber onde te devolvo a tua!»",
					"Arrastam-no para cima de um cavalo com um pano a tapar-lhe o olho. Já não grita. Só olha. É pior."][clampi(k - 1, 0, 1)])
				o.append(Estrada._op(m.L("Que volte."), func() -> void:
					Estrada._animo(m, 4.0)
					m.cena = {}))
				o.append(Estrada._op(m.L("Persegui-lo e ficar-lhe com a bolsa."), func() -> void:
					Estrada._ouro(m, 120)
					r["prox"] = float(r["prox"]) - 72.0
					Estrada._fim(m, m.L("Não o apanhas, mas apanhas a bolsa. Tem 120 de ouro e uma lista com nomes. O teu é o primeiro.")), true, "+120"))
		"rival_ganhou":
			var leva := mini(roundi(m.jogador().ouro * 0.25), 600)
			q["fala"] = m.L("Tira-te %d de ouro da arca, conta-os, e devolve-te uma moeda. «Para o caminho. Quero que chegues inteiro à próxima.»") % leva
			o.append(Estrada._op(m.L("Vamos ver-nos outra vez."), func() -> void:
				Estrada._ouro(m, -leva)
				m.cena = {}))
		"rival_fim":
			q["fala"] = m.L("Está de joelhos, sem espada. Respira fundo. «Três anos a pensar neste dia», diz ele, «e nunca pensei no que vinha depois. Tu pensaste?»")
			o.append(Estrada._op(m.L("Vem connosco. Preciso de quem não desista."), func() -> void:
				r["fase"] = "amigo"
				Estrada._juntar(m, "pesada", 24)
				Estrada._todos(m, 4.0)
				Cronica.nota(m, "jura", m.L("O décimo primeiro"), m.L("Valdemar Corvo jurou-nos a espada no mesmo sítio onde a tinha perdido. A Brites não lhe falou durante uma semana."))
				Estrada._fim(m, m.L("Traz consigo vinte e quatro dos melhores que lhe restam. Nessa noite ninguém dorme muito, e ele menos do que todos.")), m.jogador().unidades.size() < 9))
			o.append(Estrada._op(m.L("Acabou aqui."), func() -> void:
				r["fase"] = "morto"
				Estrada._ouro(m, 800)
				Estrada._animo(m, 8.0)
				Cronica.nota(m, "morte", m.L("O fim do Corvo"), m.L("Valdemar Corvo ficou à beira da estrada, debaixo de um carvalho. Pusemos-lhe a espada em cima. O Gil não escreveu nenhuma rima."))
				Estrada._fim(m, m.L("Enterram-no debaixo de um carvalho, com a espada. Na arca dele há 800 de ouro. Ninguém festeja como tinha pensado festejar.")), true, "+800"))
	return q
