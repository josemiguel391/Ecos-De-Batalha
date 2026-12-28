class_name IA
extends RefCounted
## Quem comanda uma hoste quando não é o jogador.
##
## Pensa de 0,4 em 0,4 segundos (pensar()). Cada tipo de tropa tem o seu papel:
## a linha avança junta e escolhe a quem atacar, os arqueiros ficam atrás e fogem de quem os ameaça,
## a cavalaria espera nas alas e entra pelo flanco de quem já está preso, o general fica atrás a segurar a moral.
## A postura "defender" guarda os postos e usa as reservas onde a pressão for maior.

var b: Batalha
var lado := 1
var postura := "atacar"       ## "atacar" ou "defender"
var nivel := 1                ## 0 fácil, 1 normal, 2 difícil
var prox := 0.25              ## quando volta a pensar
var avanco := 1.0             ## +1 se a hoste avança para baixo no mapa, -1 se para cima
var lugares := {}             ## id -> onde cada unidade começou e quanto fica atrás da frente
var cav := {}                 ## id -> o que cada cavalaria anda a fazer
var desvio_x := 0.0
var frente_y := 0.0
var lugar_cx := 0.0
var fase := "avancar"         ## "avancar", "combater" ou "aguentar"
var t_flechas := 0.0
var ult_perdas := 0
var t_nada := 0.0             ## há quanto tempo ninguém perde um homem
var _perdas_todas := -1
var _tudo := false            ## já não há linha: vai toda a gente

# quadro da situação, refeito cada vez que pensa
var meus: Array[Unidade] = []
var inimigos: Array[Unidade] = []
var fugitivos: Array[Unidade] = []
var linha: Array[Unidade] = []
var meus_homens := 0
var ini_homens := 0
var ini_cx := 0.0
var ini_cy := 0.0
var linha_cx := 0.0
var linha_y := 0.0
var em_luta := false
var atribuidos := {}          ## id do alvo -> quantos dos meus já vão para ele
var apoio := {}
var folga_min := INF
var escondidos: Array[Unidade] = []   ## de noite: os que não se veem
var _palpite := Vector2(900, 475)     ## por onde se julga que eles andam
var _prox_palpite := 0.0


func _init(batalha: Batalha, o_lado: int, a_postura: String, o_nivel: int) -> void:
	b = batalha
	lado = o_lado
	postura = a_postura
	nivel = o_nivel
	prox = 0.25 + lado * 0.2
	avanco = -1.0 if lado == 0 else 1.0
	var todos: Array[Unidade] = []
	var ref: Array[Unidade] = []
	for u in b.unidades:
		if u.lado == lado:
			todos.append(u)
			if u.papel == "linha" and not u.reserva:
				ref.append(u)
	if ref.is_empty():
		ref = todos
	frente_y = ref[0].y
	var sx := 0.0
	for u2 in ref:
		frente_y = minf(frente_y, u2.y) if lado == 0 else maxf(frente_y, u2.y)
		sx += u2.x
	lugar_cx = sx / ref.size()
	for u3 in todos:
		lugares[u3.id] = {"x": u3.x, "y": u3.y, "rec": (u3.y - frente_y) * avanco}
	fase = "avancar" if postura == "atacar" else "aguentar"


# ---------- pequenas ajudas ----------

func _dist_pt(u: Unidade, x: float, y: float) -> float:
	var dx := u.x - x
	var dy := u.y - y
	return sqrt(dx * dx + dy * dy)


func _mover(u: Unidade, x: float, y: float, a_correr: bool, tem_frente: bool = false, frente: float = 0.0) -> void:
	var o := u.ordem
	x = clampf(x, 30.0, b.larg - 30.0)
	y = clampf(y, 30.0, b.alt - 30.0)
	if o != null and o.tipo == Ordem.MOVER and absf(o.x - x) < 6.0 and absf(o.y - y) < 6.0 and o.correr == a_correr:
		return
	if o == null and absf(u.x - x) < 6.0 and absf(u.y - y) < 6.0:
		return
	b.mandar_mover(u, x, y, tem_frente, frente, a_correr)


func _atacar(u: Unidade, e: Unidade, a_correr: bool) -> void:
	var o := u.ordem
	if o != null and o.tipo == Ordem.ATACAR and o.alvo == e.id:
		return
	if u.parede:
		b.por_parede(u, false)
	b.mandar_atacar(u, e.id, a_correr)


func _livre(e: Unidade) -> bool:
	return not b.presa_com(e, lado)


## Consegue fazer estrago corpo a corpo? (arqueiros com flechas não contam)
func _ameaca(e: Unidade) -> bool:
	return not e.atira or e.flechas <= 0


func _frente() -> float:
	return Batalha.frente_do_lado(lado)


func _lugar(u: Unidade) -> Vector2:
	var s: Dictionary = lugares[u.id]
	if postura == "defender":
		return Vector2(s["x"], s["y"])
	return Vector2(float(s["x"]) + desvio_x, frente_y + float(s["rec"]) * avanco)


func _melhor_contacto(u: Unidade) -> Unidade:
	var melhor: Unidade = null
	var zona := -1
	for c in u.contactos:
		if c.o.estado != Unidade.OK:
			continue
		if u.ordem != null and u.ordem.tipo == Ordem.ATACAR and u.ordem.alvo == c.o.id:
			return c.o
		if melhor == null or (c.zona_em_mim == Contacto.FRENTE and zona != Contacto.FRENTE):
			melhor = c.o
			zona = c.zona_em_mim
	return melhor


## O inimigo já está do nosso lado (passou o rio, ou chegou à nossa linha)?
func _do_nosso_lado(e: Unidade) -> bool:
	if e.t_agua > 0:
		return false
	if b.terreno.tem_rio:
		return (e.y - b.terreno.rio_y(e.x)) * avanco < 0.0
	return (e.y - frente_y) * avanco < 130.0


## Em vez de bater de frente em quem já está preso, dá a volta e entra de lado (ou por trás, se "fundo").
func _atacar_contornando(u: Unidade, e: Unidade, fundo: bool) -> void:
	var d := b.lado_de_ataque(e, u.x, u.y)
	if d > 0.15:
		var f := b.ponto_flanco(u, e, fundo)
		_mover(u, f["x"], f["y"], Batalha.dist(u, e) < 420.0)
		return
	if fundo and d > -0.7:
		var g := b.ponto_flanco(u, e, true)
		var gx: float = g["rx"]
		var gy: float = g["ry"]
		if _dist_pt(u, gx, gy) > 50.0 and gx > 40.0 and gx < b.larg - 40.0 and gy > 40.0 and gy < b.alt - 40.0:
			_mover(u, gx, gy, true)
			return
	_atacar(u, e, false)


# ---------- pensar ----------

func pensar() -> void:
	meus.clear()
	inimigos.clear()
	fugitivos.clear()
	linha.clear()
	escondidos.clear()
	for u in b.vivas:
		if u.lado == lado:
			if u.estado == Unidade.OK and u.a_dormir == 0.0:
				meus.append(u)
		elif u.oculta:
			escondidos.append(u)
		elif u.estado == Unidade.OK:
			inimigos.append(u)
		elif u.estado == Unidade.FUGA:
			fugitivos.append(u)
	if meus.is_empty():
		return
	if inimigos.is_empty():
		if escondidos.is_empty() or postura != "atacar":
			_sem_inimigos()
		else:
			_as_escuras()
		return

	meus_homens = 0
	ini_homens = 0
	ini_cx = 0.0
	ini_cy = 0.0
	linha_cx = 0.0
	linha_y = 0.0
	em_luta = false
	atribuidos.clear()
	apoio.clear()
	folga_min = INF
	for m in meus:
		meus_homens += m.homens
		if m.papel == "linha" and not m.reserva:
			linha.append(m)
		if not m.contactos.is_empty():
			em_luta = true
	for e in inimigos:
		ini_homens += e.homens
		ini_cx += e.x * e.homens
		ini_cy += e.y * e.homens
	ini_cx /= ini_homens
	ini_cy /= ini_homens
	var ref := linha if not linha.is_empty() else meus
	var atraso := INF
	for r in ref:
		linha_cx += r.x
		linha_y += r.y
		for e2 in inimigos:
			var g := Batalha.dist(r, e2) - e2.meia_larg * 0.6
			if g < folga_min:
				folga_min = g
		var prog: float = (r.y - frente_y) * avanco - float(lugares[r.id]["rec"])
		if prog < atraso:
			atraso = prog
	linha_cx /= ref.size()
	linha_y /= ref.size()

	if postura == "defender":
		var tiro_ini := 0
		var tiro_meu := 0
		for f in inimigos:
			if f.atira:
				tiro_ini += f.flechas * f.homens
		for m2 in meus:
			if m2.atira:
				tiro_meu += m2.flechas * m2.homens
		var perdas_agora: int = b.perdas[lado]
		if perdas_agora > ult_perdas and not em_luta:
			t_flechas += Batalha.DT_IA
		elif em_luta:
			t_flechas = maxf(0.0, t_flechas - Batalha.DT_IA)
		ult_perdas = perdas_agora
		# sai dos postos se o inimigo já está fraco, ou se está a ser alvejado sem poder responder
		if (ini_homens < meus_homens * 0.45 and b.tempo > 20.0) or (t_flechas > 22.0 and tiro_meu == 0 and tiro_ini > 0):
			postura = "atacar"
			fase = "combater"
			for m3 in meus:
				if m3.parede:
					b.por_parede(m3, false)

	if postura == "atacar" and fase == "avancar":
		if folga_min < 150.0:
			fase = "combater"
		else:
			if atraso > -50.0:
				frente_y += avanco * 14.0 * Batalha.DT_IA      # a frente anda ao passo do mais lento
			var quer := clampf(ini_cx - lugar_cx, -500.0, 500.0)
			desvio_x += clampf(quer - desvio_x, -2.4, 2.4)

	if postura == "atacar" and _ficou_parado():
		return
	for u2 in meus:
		if u2.descontrolo > 0.0:
			continue
		if u2.e_general:
			_general(u2)
		elif u2.papel == "cav":
			_cavalaria(u2)
		elif u2.papel == "tiro":
			_arqueiros(u2)
		elif u2.reserva and postura == "defender":
			_reserva(u2)
		else:
			_linha(u2)


## Um ataque em que já ninguém morre há muito tempo: ou vai toda a gente, ou vai tudo para casa. Devolve true se já tratou de todos.
func _ficou_parado() -> bool:
	var p: int = b.perdas[0] + b.perdas[1]
	t_nada = 0.0 if p != _perdas_todas or em_luta else t_nada + Batalha.DT_IA
	_perdas_todas = p
	if t_nada > 50.0 and not _tudo:
		_tudo = true
		t_nada = 0.0
		if meus_homens < ini_homens * 0.9:
			for u in meus.duplicate():
				u.desfeita = true
				b._quebrar(u)
			return true
	if not _tudo:
		return false
	for u2 in meus:
		var perto: Unidade = null
		for e in inimigos:
			if perto == null or Batalha.dist(u2, e) < Batalha.dist(u2, perto):
				perto = e
		if perto != null and (u2.ordem == null or u2.ordem.tipo != Ordem.ATACAR):
			b.mandar_atacar(u2, perto.id)
	if t_nada > 70.0:                    # nem assim lá chegaram
		for u3 in meus.duplicate():
			u3.desfeita = true
			b._quebrar(u3)
	return true


## Não se vê ninguém: avança-se com tochas para onde se julga ter ouvido barulho.
func _as_escuras() -> void:
	if b.tempo >= _prox_palpite:
		_prox_palpite = b.tempo + 7.0
		var c := Vector2.ZERO
		for e in escondidos:
			c += Vector2(e.x, e.y) / escondidos.size()
		_palpite = c + Vector2(b.rng.randf_range(-190, 190), b.rng.randf_range(-130, 130))
	for u in meus:
		if u.descontrolo > 0.0 or u.reserva:
			continue
		var lg: Dictionary = lugares.get(u.id, {})
		var dx := clampf(u.x - _palpite.x, -330.0, 330.0)
		var tras := 110.0 if u.e_general or u.papel == "tiro" else 0.0
		if not lg.is_empty() and Vector2(u.x, u.y).distance_to(_palpite) > 170.0:
			_mover(u, clampf(_palpite.x + dx, 60.0, b.larg - 60.0), clampf(_palpite.y - avanco * tras, 60.0, b.alt - 60.0), false)


func _sem_inimigos() -> void:
	for u in meus:
		if u.descontrolo > 0.0:
			continue
		if u.tipo.cavalaria and not u.e_general and not fugitivos.is_empty():
			var alvo: Unidade = null
			var nd := 500.0
			for r in fugitivos:
				var d := Batalha.dist(u, r)
				if d < nd:
					nd = d
					alvo = r
			if alvo != null:
				_atacar(u, alvo, true)
			elif u.ordem != null:
				b.mandar_parar(u)
		elif u.ordem != null:
			b.mandar_parar(u)


# ---------- a linha ----------

func _alvo_linha(u: Unidade, max_d: float) -> Unidade:
	var melhor: Unidade = null
	var bc := INF
	for e in inimigos:
		var d := Batalha.dist(u, e)
		if d > max_d:
			continue
		var custo := d + 0.7 * absf(e.x - u.x) + 80.0 * int(atribuidos.get(e.id, 0))
		if e.atira and e.flechas > 0:
			custo -= 40.0
		if e.tipo.cavalaria:
			custo += 40.0 if u.tipo.trava_cargas else 90.0
		if custo < bc:
			bc = custo
			melhor = e
	return melhor


func _linha(u: Unidade) -> void:
	var c := _melhor_contacto(u)
	var sp := _lugar(u)
	if postura == "defender":
		if c != null:
			if u.parede and not u.tipo.trava_cargas:
				b.por_parede(u, false)
			return
		var intruso: Unidade = null
		var bd := 150.0
		for e in inimigos:
			var d := b.folga(u, e)
			var de_lado := b.zona_de(u, e.x, e.y) != Contacto.FRENTE
			var em_seco := e.t_agua == 0
			if d < bd and (de_lado or (em_seco and d < 60.0) or (e.atira and e.flechas > 0 and d < 120.0 and em_seco)):
				bd = d
				intruso = e
		if intruso != null and _dist_pt(u, sp.x, sp.y) < 230.0:
			_atacar(u, intruso, false)
			return
		if u.ordem != null and u.ordem.tipo == Ordem.ATACAR:
			b.mandar_parar(u)
		if _dist_pt(u, sp.x, sp.y) > 22.0:
			if u.parede:
				b.por_parede(u, false)
			_mover(u, sp.x, sp.y, false, true, _frente())
			return
		var ha_arqueiros := false
		for e2 in inimigos:
			if e2.atira and e2.flechas > 0:
				ha_arqueiros = true
				break
		if u.tipo.parede and u.ordem == null and u.parede != ha_arqueiros:
			b.por_parede(u, ha_arqueiros)
		return

	if c != null:
		atribuidos[c.id] = int(atribuidos.get(c.id, 0)) + 1
		_atacar(u, c, false)
		return
	var alvo := _alvo_linha(u, 1e9 if fase == "combater" else 175.0)
	if alvo == null:
		_mover(u, sp.x, sp.y, false, true, _frente())
		return
	var n := int(atribuidos.get(alvo.id, 0))
	atribuidos[alvo.id] = n + 1
	# se já vai alguém de frente a este alvo, o segundo dá a volta
	if n >= 1 and nivel >= 1 and not alvo.tipo.cavalaria and not alvo.atira and b.lado_de_ataque(alvo, u.x, u.y) > 0.15 and Batalha.dist(u, alvo) < 400.0:
		_atacar_contornando(u, alvo, false)
		return
	_atacar(u, alvo, false)


func _reserva(u: Unidade) -> void:
	if u.papel == "cav":
		_cavalaria(u)
		return
	var c := _melhor_contacto(u)
	if c != null:
		_atacar(u, c, false)
		return
	var s: Dictionary = lugares[u.id]
	var sx: float = s["x"]
	var sy: float = s["y"]
	var alvo: Unidade = null
	var bd := 340.0
	if _dist_pt(u, sx, sy) < 560.0:
		for e in inimigos:
			if not _do_nosso_lado(e):
				continue
			var presa := b.presa_com(e, lado)
			var d := Batalha.dist(u, e)
			if e.tipo.cavalaria and not presa and d > 90.0:
				continue          # infantaria não anda atrás de cavalos
			var custo := d + int(atribuidos.get(e.id, 0)) * 90.0
			if custo < bd:
				bd = custo
				alvo = e
	if alvo != null:
		atribuidos[alvo.id] = int(atribuidos.get(alvo.id, 0)) + 1
		if b.lado_de_ataque(alvo, u.x, u.y) > 0.15 and b.presa_com(alvo, lado) and nivel >= 1:
			_atacar_contornando(u, alvo, false)
		else:
			_atacar(u, alvo, false)
		return
	if u.ordem != null and u.ordem.tipo == Ordem.ATACAR:
		b.mandar_parar(u)
	# apoia o posto mais pressionado
	var posto: Unidade = null
	var pp := 0.0
	for m in linha:
		var pr := 0.0
		for e2 in inimigos:
			if Batalha.dist(m, e2) < 300.0:
				pr += e2.homens
		pr -= int(apoio.get(m.id, 0)) * 120.0
		if pr > pp:
			pp = pr
			posto = m
	var tx := sx
	var ty := sy
	if posto != null:
		apoio[posto.id] = int(apoio.get(posto.id, 0)) + 1
		tx = posto.x + (-40.0 if sx < posto.x else 40.0)
		ty = posto.y - avanco * 62.0
	if absf(tx - u.x) > 45.0 or absf(ty - u.y) > 30.0:
		_mover(u, tx, ty, _dist_pt(u, tx, ty) > 220.0, true, _frente())


# ---------- os arqueiros ----------

func _arqueiros(u: Unidade) -> void:
	if b._tem_contacto_ok(u):
		return
	var sp := _lugar(u)
	if u.tipo.colosso:
		# canhões e magos: ficam atrás da linha, mas ao alcance
		var perto := INF
		for ep in inimigos:
			perto = minf(perto, Batalha.dist(u, ep))
		if perto > (470.0 if u.tipo.chave == "canhao" else 290.0) and postura == "atacar":
			_mover(u, u.x, u.y + avanco * 60.0, false, true, _frente())
		elif postura != "atacar" and _dist_pt(u, sp.x, sp.y) > 22.0:
			_mover(u, sp.x, sp.y, false, true, _frente())
		elif u.ordem != null:
			b.mandar_parar(u)
		return
	if nivel >= 1:
		var perigo: Unidade = null
		var td := INF
		for e in inimigos:
			if not _ameaca(e) or not _livre(e):
				continue
			var d := Batalha.dist(u, e) - e.meia_larg * 0.5
			if d < (175.0 if e.tipo.cavalaria else 105.0) and d < td:
				td = d
				perigo = e
		if perigo != null:
			var ax := u.x - perigo.x
			var ay := u.y - perigo.y
			var al := sqrt(ax * ax + ay * ay)
			if al == 0.0:
				al = 1.0
			_mover(u, u.x + ax / al * 130.0, u.y + ay / al * 130.0 - avanco * 70.0, true)
			return
	if u.flechas <= 0:
		if _dist_pt(u, sp.x, sp.y) > 40.0 and fase != "combater":
			_mover(u, sp.x, sp.y, false, true, _frente())
		return
	var tem_alvo := false
	var perto: Unidade = null
	var nd := INF
	for e2 in inimigos:
		if not _livre(e2):
			continue
		var de := Batalha.dist(u, e2)
		if de <= b.alcance(u, e2):
			tem_alvo = true
			break
		if de < nd:
			nd = de
			perto = e2
	if tem_alvo:
		if u.ordem != null and u.ordem.tipo == Ordem.MOVER:
			b.mandar_parar(u)       # pára para atirar
		return
	if postura == "defender":
		if _dist_pt(u, sp.x, sp.y) > 30.0:
			_mover(u, sp.x, sp.y, false, true, _frente())
		return
	if fase == "avancar" or perto == null:
		if fase == "combater":
			sp = Vector2(linha_cx + (float(lugares[u.id]["x"]) - lugar_cx) * 0.6, linha_y - avanco * 95.0)
		if _dist_pt(u, sp.x, sp.y) > 25.0:
			_mover(u, sp.x, sp.y, false, true, _frente())
		return
	# aproxima-se do alvo livre mais próximo, se o sítio for seguro
	var alc := b.alcance(u, perto) * 0.82
	var vx := u.x - perto.x
	var vy := u.y - perto.y
	var vl := sqrt(vx * vx + vy * vy)
	if vl == 0.0:
		vl = 1.0
	var dx := perto.x + vx / vl * alc
	var dy := perto.y + vy / vl * alc
	var seguro := true
	for e3 in inimigos:
		if _ameaca(e3) and _livre(e3) and _dist_pt(e3, dx, dy) < 150.0:
			seguro = false
			break
	if seguro:
		_mover(u, dx, dy, false)


# ---------- a cavalaria ----------

## Quanto vale carregar sobre "e": arqueiros e unidades já presas valem muito, lanças frescas quase nada.
func _valor_cav(u: Unidade, e: Unidade) -> float:
	var s := 0.0
	var presa := b.presa_com(e, lado)
	if e.tipo.chave == "arqueiros":
		s = 3.2 if e.flechas > 0 else 2.0
	elif e.tipo.cavalaria:
		s = 2.3 if presa else 1.4
		if e.e_general:
			s += 0.8 if e.homens <= u.homens else -0.2
	elif presa:
		s = 2.6 + (0.6 if e.moral < 40.0 else 0.0)
	elif e.tipo.chave == "levas":
		s = 1.1
	elif e.tipo.chave == "pesada":
		s = 0.45
	else:
		s = 0.15
	s -= Batalha.dist(u, e) / 700.0
	var guardas := 0
	for f in inimigos:
		if f != e and _ameaca(f) and _livre(f) and Batalha.dist(f, e) < 150.0:
			guardas += 1
	s -= guardas * 0.5
	if postura == "defender":
		var sl: Dictionary = lugares[u.id]
		if not _do_nosso_lado(e):
			s -= 3.0
		if _dist_pt(e, sl["x"], sl["y"]) > 650.0:
			s -= 2.0
	return s


func _cavalaria(u: Unidade) -> void:
	if not cav.has(u.id):
		cav[u.id] = {"modo": "ala", "t": 0.0, "alvo": -1, "t_luta": 0.0, "espera": 2.0 + b.rng.randf() * 5.0, "wx": 0.0, "wy": 0.0}
	var c: Dictionary = cav[u.id]
	c["t"] = float(c["t"]) + Batalha.DT_IA
	var em_luta_u := b._tem_contacto_ok(u)
	c["t_luta"] = float(c["t_luta"]) + Batalha.DT_IA if em_luta_u else 0.0
	var nd := INF
	for e in inimigos:
		nd = minf(nd, Batalha.dist(u, e))
	if c["modo"] == "recuar":
		if (nd > 190.0 and float(c["t"]) > 2.5) or float(c["t"]) > 9.0:
			c["modo"] = "descansar" if u.folego < 30.0 else "golpe"
			c["t"] = 0.0
			c["alvo"] = -1
		else:
			_mover(u, c["wx"], c["wy"], true)
			return
	if c["modo"] == "descansar":
		if u.folego > 55.0 or float(c["t"]) > 12.0 or nd < 170.0:
			c["modo"] = "golpe"
			c["t"] = 0.0
		else:
			if u.ordem != null:
				b.mandar_parar(u)
			return
	var melhor: Unidade = null
	var bs := -INF
	for e2 in inimigos:
		var s := _valor_cav(u, e2)
		if e2.id == int(c["alvo"]):
			s += 0.6
		if s > bs:
			bs = s
			melhor = e2
	if melhor == null or bs < 0.4:
		melhor = null
		if not fugitivos.is_empty() and postura == "atacar":
			var rd := 380.0
			var presa_f: Unidade = null
			for r in fugitivos:
				var d1 := Batalha.dist(u, r)
				if d1 < rd and not r.desfeita:
					rd = d1
					presa_f = r
			if presa_f != null and not em_luta_u:
				_atacar(u, presa_f, true)      # não deixa quem fugiu voltar a formar
				return
	var sp := _lugar(u)
	if c["modo"] == "ala":
		var espera: float = float(c["espera"]) + (14.0 if nivel == 0 else 0.0)
		var vai := melhor != null and ((em_luta and float(c["t"]) > espera) or (nivel >= 1 and bs >= 2.4) \
				or (postura == "atacar" and b.tempo > (140.0 if nivel == 0 else 80.0)))
		if not vai:
			if not em_luta_u:
				if _dist_pt(u, sp.x, sp.y) > 25.0:
					_mover(u, sp.x, sp.y, false, true, _frente())
				elif u.ordem != null and u.ordem.tipo == Ordem.ATACAR:
					b.mandar_parar(u)
			return
		c["modo"] = "golpe"
		c["t"] = 0.0
	if em_luta_u:
		var principal: Contacto = null
		for ct in u.contactos:
			if ct.o.estado == Unidade.OK and (principal == null or ct.o.homens > principal.o.homens):
				principal = ct
		# presa num corpo a corpo que não está a ganhar: sai para voltar a carregar
		if principal != null and nivel >= 1 and float(c["t_luta"]) > 7.0 and (principal.zona_nele == Contacto.FRENTE or u.moral < 36.0 or u.folego < 20.0):
			var ax := 0.0
			var ay := -avanco * 0.5
			for e3 in inimigos:
				var dd := Batalha.dist(u, e3)
				if dd < 260.0:
					var dn := dd if dd > 0.0 else 1.0
					ax += (u.x - e3.x) / dn
					ay += (u.y - e3.y) / dn
			var al := sqrt(ax * ax + ay * ay)
			if al == 0.0:
				al = 1.0
			c["wx"] = clampf(u.x + ax / al * 250.0, 50.0, b.larg - 50.0)
			c["wy"] = clampf(u.y + ay / al * 250.0, 50.0, b.alt - 50.0)
			c["modo"] = "recuar"
			c["t"] = 0.0
			_mover(u, c["wx"], c["wy"], true)
			return
		var mc := _melhor_contacto(u)
		if mc != null:
			_atacar(u, mc, false)
		return
	if melhor == null:
		c["modo"] = "ala"
		c["t"] = 0.0
		return
	c["alvo"] = melhor.id
	var contornar := nivel >= 1 and melhor.tipo.chave != "arqueiros" and (melhor.tipo.trava_cargas or melhor.tipo.chave == "pesada" or b.presa_com(melhor, lado) or melhor.e_general)
	if contornar:
		_atacar_contornando(u, melhor, nivel >= 2)
	else:
		_atacar(u, melhor, false)


# ---------- o general ----------

func _general(u: Unidade) -> void:
	if b._tem_contacto_ok(u):
		var mc := _melhor_contacto(u)
		if mc != null:
			_atacar(u, mc, false)
		return
	# com a batalha ganha, o general também carrega
	var tarde := u.homens >= 14 and (ini_homens < meus_homens * 0.5 or (linha.is_empty() and postura == "atacar"))
	if tarde and nivel >= 1:
		_cavalaria(u)
		return
	var perigo: Unidade = null
	var td := 190.0
	for e in inimigos:
		if not _ameaca(e) or not _livre(e):
			continue
		var d := Batalha.dist(u, e)
		if d < td:
			td = d
			perigo = e
	if perigo != null:
		if perigo.homens * perigo.tipo.ataque > u.homens * u.tipo.ataque * 2.2 and nivel >= 1:
			var ax := u.x - perigo.x
			var ay := u.y - perigo.y
			var al := sqrt(ax * ax + ay * ay)
			if al == 0.0:
				al = 1.0
			_mover(u, u.x + ax / al * 160.0, u.y + ay / al * 160.0 - avanco * 60.0, true)
		else:
			_atacar(u, perigo, false)
		return
	# vai para trás de quem estiver a vacilar, se lá não houver perigo
	var fraco: Unidade = null
	for f in meus:
		if f != u and f.moral < 38.0 and (f.em_combate or b.tempo - f.t_golpe < 4.0):
			if fraco == null or Batalha.dist(u, f) < Batalha.dist(u, fraco):
				fraco = f
	var dx := 0.0
	var dy := 0.0
	if fraco != null and nivel >= 1:
		dx = fraco.x
		dy = fraco.y - avanco * 95.0
		for e2 in inimigos:
			if _ameaca(e2) and _livre(e2) and _dist_pt(e2, dx, dy) < 210.0:
				fraco = null
				break
	if fraco == null or nivel < 1:
		if postura == "defender":
			var s: Dictionary = lugares[u.id]
			dx = s["x"]
			dy = s["y"]
		else:
			dx = linha_cx
			dy = linha_y - avanco * 135.0
	if u.ordem != null and u.ordem.tipo == Ordem.ATACAR:
		b.mandar_parar(u)
	if _dist_pt(u, dx, dy) > 30.0:
		_mover(u, dx, dy, false, true, _frente())
