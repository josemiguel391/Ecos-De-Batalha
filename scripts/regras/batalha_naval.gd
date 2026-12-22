class_name BatalhaNaval
extends RefCounted
## Uma batalha entre duas frotas: vento, remos, abalroar, abordar, flechas, rochedos e navios de fogo.
## Só regras: quem desenha é scripts/jogo/campo_naval.gd. Medidas em passos e segundos.

const LARG := 2600.0
const ALT := 1700.0
const ALCANCE := 270.0
const ESQUERDA := -1.0

class Navio:
	var id := 0
	var lado := 0
	var dono := 0                 ## de que lado era no princípio
	var tipo := "barca"
	var nome := ""
	var x := 0.0
	var y := 0.0
	var dir := 0.0
	var vel := 0.0
	var casco := 100.0
	var casco_max := 100.0
	var gente := 30.0
	var gente_ini := 30.0
	var meio := 22.0              ## metade do comprimento
	var modo := ""                ## como ataca: "abalroar", "abordar", "longe" ou "fogo"
	var alvo := -1
	var ponto := Vector2.INF
	var folego := 100.0           ## dos remadores
	var recarga := 0.0
	var fogo := 0.0               ## 0 a 100
	var preso := -1               ## agarrado a outro navio (id)
	var estado := "ok"            ## "ok", "a_afundar", "fundo", "fugiu"
	var t_fundo := 0.0
	var bateu := {}               ## id -> instante em que lhe bateu, para não contar duas vezes
	var remar := false
	var info: Dictionary = {}

	func vivo() -> bool:
		return estado == "ok"

	func p() -> Vector2:
		return Vector2(x, y)


var navios: Array[Navio] = []
var lacos: Array[Array] = []             ## pares de navios agarrados um ao outro
var pedras: Array[Dictionary] = []       ## {"x", "y", "r"}
var vento := 0.0                         ## para onde sopra
var forca_vento := 1.0
var ceu := "limpo"
var qual := [1.0, 1.0]                   ## quanto vale a gente de cada lado, corpo a corpo
var ia := [false, true]
var tempo := 0.0
var acabou := false
var vencedor := -1
var eventos: Array[Dictionary] = []
var salvas: Array[Dictionary] = []       ## {"x0","y0","x1","y1","t","d","n"}
var rng := RandomNumberGenerator.new()
var gente_ini := [0.0, 0.0]


## "frotas": duas listas de {"tipo", "casco", "nome", "gente"}. "op": semente, vento, ceu, qual, pedras.
static func criar(frotas: Array, op: Dictionary = {}) -> BatalhaNaval:
	var b := BatalhaNaval.new()
	b.rng.seed = int(op.get("semente", 1))
	b.vento = float(op.get("vento", 0.4))
	b.ceu = String(op.get("ceu", "limpo"))
	b.forca_vento = {"trovoada": 1.35, "chuva": 1.12, "nevoeiro": 0.55}.get(b.ceu, 1.0)
	b.qual = op.get("qual", [1.0, 1.0])
	for lado in 2:
		var lista: Array = frotas[lado]
		for i in lista.size():
			var d: Dictionary = lista[i]
			var t: Dictionary = Navios.TABELA[d["tipo"]]
			var n := Navio.new()
			n.id = b.navios.size()
			n.lado = lado
			n.dono = lado
			n.tipo = d["tipo"]
			n.nome = d["nome"]
			# dois navios com o mesmo nome confundem-se nos avisos
			var num := 1
			for o2 in b.navios:
				if o2.nome.begins_with(n.nome):
					num += 1
			if num > 1:
				n.nome += " " + ["II", "III", "IV", "V"][mini(num - 2, 3)]
			n.info = t
			n.casco = float(d["casco"])
			n.casco_max = float(t["casco"])
			n.gente = float(d["gente"])
			n.gente_ini = maxf(1.0, n.gente)
			n.meio = {"barca": 21.0, "dracar": 32.0, "gale": 38.0, "nau": 36.0, "brulote": 22.0}[n.tipo]
			n.x = 1300.0 + (i - (lista.size() - 1) / 2.0) * 165.0
			n.y = ALT - 330.0 if lado == 0 else 330.0
			n.dir = -PI / 2.0 if lado == 0 else PI / 2.0
			n.modo = {"barca": "abordar", "dracar": "abordar", "gale": "abalroar", "nau": "longe", "brulote": "fogo"}[n.tipo]
			b.navios.append(n)
			b.gente_ini[lado] += n.gente
	for _k in int(op.get("pedras", 0)):
		for _t in 20:
			var q := Vector2(b.rng.randf_range(300, LARG - 300), b.rng.randf_range(560, ALT - 560))
			var ok := true
			for o in b.pedras:
				ok = ok and q.distance_to(Vector2(o["x"], o["y"])) > 360.0
			if ok:
				b.pedras.append({"x": q.x, "y": q.y, "r": b.rng.randf_range(44.0, 62.0)})
				break
	return b


func navio(id: int) -> Navio:
	return navios[id] if id >= 0 and id < navios.size() else null


func _ev(tipo: String, n: Navio, texto: String = "", lado: int = -1) -> void:
	eventos.append({"tipo": tipo, "x": n.x, "y": n.y, "id": n.id, "texto": texto, "lado": lado if lado >= 0 else n.lado})


# ---------- ordens ----------

func ir(n: Navio, p: Vector2) -> void:
	n.ponto = p.clamp(Vector2(40, 40), Vector2(LARG - 40, ALT - 40))
	n.alvo = -1


func atacar(n: Navio, alvo: Navio, modo: String = "") -> void:
	n.alvo = alvo.id
	n.ponto = Vector2.INF
	if modo != "" and n.tipo != "brulote":
		n.modo = modo


func largar(n: Navio) -> void:
	for k in range(lacos.size() - 1, -1, -1):
		if n.id in lacos[k]:
			lacos.remove_at(k)
	n.preso = -1
	for o in navios:
		if o.preso >= 0:
			o.preso = -1
			for l in lacos:
				if o.id in l:
					o.preso = l[1] if l[0] == o.id else l[0]


func _presos_a(n: Navio) -> Array[Navio]:
	var out: Array[Navio] = []
	for l in lacos:
		if n.id in l:
			out.append(navios[l[1] if l[0] == n.id else l[0]])
	return out


# ---------- o tempo a passar ----------

## Quanto a vela dá, conforme o ângulo entre o rumo e o vento: 1 de vento em popa, quase nada contra ele.
func vela(dir: float) -> float:
	var c := cos(dir - vento)
	if c < -0.80:
		return 0.10 * forca_vento
	if c < -0.35:
		return 0.48 * forca_vento
	return minf(1.25, (0.90 + 0.10 * c) * forca_vento)


func passo(dt: float) -> void:
	if acabou:
		return
	tempo += dt
	for n in navios:
		if n.estado == "a_afundar":
			n.t_fundo += dt
			if n.t_fundo > 5.0:
				n.estado = "fundo"
		if not n.vivo():
			continue
		if ia[n.lado]:
			_pensar(n)
		_mover(n, dt)
		_disparar(n, dt)
		_arder(n, dt)
	_choques()
	_abordagens(dt)
	var k := salvas.size() - 1
	while k >= 0:
		salvas[k]["t"] = float(salvas[k]["t"]) + dt
		if float(salvas[k]["t"]) > float(salvas[k]["d"]):
			salvas.remove_at(k)
		k -= 1
	var vivos := [0, 0]
	for n2 in navios:
		if n2.vivo() and n2.tipo != "brulote":
			vivos[n2.lado] += 1
	if vivos[0] == 0 or vivos[1] == 0 or tempo > 900.0:
		acabou = true
		if tempo > 900.0 and vivos[0] > 0 and vivos[1] > 0:
			vencedor = 0 if _peso(0) >= _peso(1) else 1
		else:
			vencedor = 0 if vivos[0] > 0 else 1


func _peso(lado: int) -> float:
	var s := 0.0
	for n in navios:
		if n.vivo() and n.lado == lado:
			s += n.gente * float(qual[lado]) + n.casco * 0.3
	return s


func _mover(n: Navio, dt: float) -> void:
	if n.preso >= 0:
		n.vel = move_toward(n.vel, 0.0, 40.0 * dt)
		n.x += cos(vento) * 3.0 * dt
		n.y += sin(vento) * 3.0 * dt
		return
	var meta := n.ponto
	var perto := 30.0
	var alvo := navio(n.alvo)
	if alvo != null and not alvo.vivo() or (alvo != null and alvo.lado == n.lado):
		n.alvo = -1
		alvo = null
	if alvo != null:
		var d := n.p().distance_to(alvo.p())
		match n.modo:
			"abalroar":
				# aponta-se à frente do alvo, para lhe apanhar o flanco
				meta = alvo.p() + Vector2.from_angle(alvo.dir) * alvo.vel * clampf(d / 60.0, 0.0, 5.0)
				perto = 0.0
			"abordar", "fogo":
				meta = alvo.p() + Vector2.from_angle(alvo.dir) * alvo.vel * clampf(d / 70.0, 0.0, 4.0)
				perto = 0.0
			_:
				# à distância: anda à volta, de lado para o alvo
				var para := (n.p() - alvo.p()).normalized()
				var roda := 0.55 if sin((n.p() - alvo.p()).angle() - vento) > 0.0 else -0.55
				meta = alvo.p() + para.rotated(roda) * ALCANCE * 0.72
				perto = 24.0
	n.remar = false
	var quer := 0.0
	if meta != Vector2.INF:
		var v := meta - n.p()
		if v.length() > perto:
			var rumo := v.angle()
			# contra o vento só se vai aos bordos (ou a remos)
			var remos := float(n.info["remos"])
			if cos(rumo - vento) < -0.80 and (remos < 0.5 or n.folego < 12.0):
				var bordo := 1.0 if sin(n.dir - vento) >= 0.0 else -1.0
				rumo = vento + bordo * 2.3
			rumo = _desviar(n, rumo, alvo)
			var dif := wrapf(rumo - n.dir, -PI, PI)
			var gira := float(n.info["viragem"]) * (0.40 + 0.60 * clampf(n.vel / float(n.info["vel"]), 0.0, 1.0))
			n.dir = wrapf(n.dir + clampf(dif, -gira * dt, gira * dt), -PI, PI)
			quer = 1.0 if absf(dif) < 1.2 else 0.55
		elif n.alvo < 0:
			n.ponto = Vector2.INF
	var vmax := float(n.info["vel"]) * (0.55 + 0.45 * clampf(n.gente / n.gente_ini, 0.0, 1.0)) * (0.6 + 0.4 * n.casco / n.casco_max)
	var a := vela(n.dir)
	var r := float(n.info["remos"])
	if quer > 0.0 and r * 0.9 > a * 0.95 and n.folego > 3.0:
		n.remar = true
		n.folego = maxf(0.0, n.folego - 2.4 * dt)
		a = maxf(a, r * 0.9)
	elif quer > 0.0 and r > 0.0 and n.modo in ["abalroar", "abordar"] and alvo != null and n.p().distance_to(alvo.p()) < 300.0 and n.folego > 3.0:
		# a última arrancada: velas e remos
		n.remar = true
		n.folego = maxf(0.0, n.folego - 5.0 * dt)
		a += r * 0.55
	else:
		n.folego = minf(100.0, n.folego + 1.6 * dt)
	n.vel = move_toward(n.vel, vmax * a * quer * 1.15, (16.0 if quer > 0.0 else 9.0) * dt)
	n.x += cos(n.dir) * n.vel * dt
	n.y += sin(n.dir) * n.vel * dt
	if n.x < 10.0 or n.y < 10.0 or n.x > LARG - 10.0 or n.y > ALT - 10.0:
		n.x = clampf(n.x, 10.0, LARG - 10.0)
		n.y = clampf(n.y, 10.0, ALT - 10.0)
		n.vel *= 0.6
	for q in pedras:
		var c := Vector2(q["x"], q["y"])
		var dd := n.p().distance_to(c)
		var rr := float(q["r"]) + 14.0
		if dd < rr:
			if n.vel > 12.0:
				n.casco -= n.vel * 0.45
				_ev("rocha", n, Lingua.t("%s bateu nos rochedos!") % n.nome)
				_ver_casco(n)
			var f := (n.p() - c).normalized()
			n.x = c.x + f.x * rr
			n.y = c.y + f.y * rr
			n.vel *= 0.2


## Torce o rumo para não ir contra os rochedos nem contra os amigos.
func _desviar(n: Navio, rumo: float, alvo: Navio) -> float:
	var u := Vector2.from_angle(rumo)
	for q in pedras:
		var v := Vector2(q["x"], q["y"]) - n.p()
		var fr := v.dot(u)
		var la := u.cross(v)
		var folga := float(q["r"]) + 46.0
		if fr > 0.0 and fr < 260.0 and absf(la) < folga:
			rumo += -signf(la if la != 0.0 else 1.0) * (folga - absf(la)) / folga * (1.25 - fr / 260.0 * 0.6)
	for o in navios:
		if o == n or o == alvo or not o.vivo():
			continue
		var v2 := o.p() - n.p()
		if v2.length() < 120.0 and v2.dot(u) > 0.0 and (o.lado == n.lado or o.preso >= 0):
			rumo += -signf(u.cross(v2) + 0.001) * (1.0 - v2.length() / 120.0) * 0.9
	return rumo


func _disparar(n: Navio, dt: float) -> void:
	n.recarga -= dt
	var tiro := float(n.info["tiro"])
	if n.recarga > 0.0 or tiro <= 0.0 or n.gente < 3.0 or n.preso >= 0:
		return
	var melhor: Navio = null
	var dm := ALCANCE * float(Batalha.CEUS[ceu]["alcance"])
	for o in navios:
		if o.lado != n.lado and o.vivo():
			var d := n.p().distance_to(o.p())
			if d < dm:
				dm = d
				melhor = o
	if melhor == null:
		return
	n.recarga = rng.randf_range(4.2, 5.4)
	var k := tiro * minf(n.gente, 90.0) * 0.040 * (1.35 - dm / ALCANCE) * float(Batalha.CEUS[ceu]["tiro"]) * rng.randf_range(0.6, 1.4)
	if melhor.tipo == "nau":
		k *= 0.55
	melhor.gente = maxf(0.0, melhor.gente - k)
	if n.tipo == "nau":
		melhor.casco -= rng.randf_range(1.0, 4.0)      # balistas
	salvas.append({"x0": n.x, "y0": n.y, "x1": melhor.x + cos(melhor.dir) * melhor.vel, "y1": melhor.y + sin(melhor.dir) * melhor.vel, "t": 0.0, "d": 0.5 + dm / 320.0, "n": clampi(int(n.gente * tiro / 5.0), 3, 16)})
	_ev("tiro", n)
	_ver_casco(melhor)
	_ver_gente(melhor)


func _arder(n: Navio, dt: float) -> void:
	if n.fogo <= 0.0:
		return
	var apaga: float = minf(n.gente, 60.0) * 0.075 + float({"chuva": 5.0, "trovoada": 9.0}.get(ceu, 0.0))
	n.fogo = clampf(n.fogo + (4.6 - apaga) * dt, 0.0, 100.0)
	n.casco -= n.fogo * 0.055 * dt
	n.gente = maxf(0.0, n.gente - n.fogo * 0.006 * dt)
	for o in navios:
		if o != n and o.vivo() and o.fogo <= 0.0 and n.fogo > 35.0 and n.p().distance_to(o.p()) < 62.0 and rng.randf() < 0.22 * dt:
			o.fogo = 25.0
			_ev("fogo", o, Lingua.t("O fogo pegou-se a %s!") % o.nome)
	_ver_casco(n)
	_ver_gente(n)


func _ver_casco(n: Navio) -> void:
	if n.casco > 0.0 or not n.vivo():
		return
	n.casco = 0.0
	largar(n)
	n.estado = "a_afundar"
	# quem nada até um navio amigo salva-se
	for o in navios:
		if o.vivo() and o.lado == n.lado and o.tipo != "brulote" and o.p().distance_to(n.p()) < 260.0:
			o.gente += n.gente * 0.5
			n.gente *= 0.5
			break
	_ev("fundo", n, Lingua.t("%s foi ao fundo!") % n.nome)


func _ver_gente(n: Navio) -> void:
	if n.vivo() and n.preso < 0 and n.gente < 1.5 and n.tipo != "brulote":
		n.gente = 0.0
		n.estado = "fugiu"
		_ev("deriva", n, Lingua.t("%s ficou à deriva, sem ninguém a bordo.") % n.nome)


# ---------- choques ----------

func _choques() -> void:
	for i in navios.size():
		var a := navios[i]
		if not a.vivo():
			continue
		for j in range(i + 1, navios.size()):
			var c := navios[j]
			if not c.vivo() or [a.id, c.id] in lacos:
				continue
			var d := a.p().distance_to(c.p())
			if d > a.meio + c.meio:
				continue
			# três pontos ao longo de cada casco chegam para saber se se tocam
			var toca := false
			for ka: float in [-0.75, 0.0, 0.85]:
				for kc: float in [-0.75, 0.0, 0.75]:
					if (a.p() + Vector2.from_angle(a.dir) * a.meio * ka).distance_to(c.p() + Vector2.from_angle(c.dir) * c.meio * kc) < 17.0:
						toca = true
			if not toca:
				continue
			if a.lado != c.lado:
				_embate(a, c)
				_embate(c, a)
				_agarrar(a, c)
				if not a.vivo() or not c.vivo() or [a.id, c.id] in lacos:
					continue
			var f := (a.p() - c.p()).normalized()
			if f == Vector2.ZERO:
				f = Vector2.RIGHT
			a.x += f.x * 1.2
			a.y += f.y * 1.2
			c.x -= f.x * 1.2
			c.y -= f.y * 1.2
			a.vel *= 0.95
			c.vel *= 0.95


func _embate(a: Navio, c: Navio) -> void:
	if tempo - float(a.bateu.get(c.id, -99.0)) < 6.0:
		return
	var u := Vector2.from_angle(a.dir)
	var v := c.p() - a.p()
	if v.normalized().dot(u) < 0.55:
		return
	a.bateu[c.id] = tempo
	if a.tipo == "brulote":
		# o navio de fogo encosta, a gente salta para o bote e arde tudo
		c.fogo = maxf(c.fogo, 72.0)
		a.estado = "a_afundar"
		a.gente = 0.0
		_ev("fogo", c, Lingua.t("%s está a arder!") % c.nome)
		return
	var de_lado := absf(sin(a.dir - c.dir))
	var rel := a.vel - c.vel * cos(a.dir - c.dir)
	if rel < 7.0:
		return
	var dano := float(a.info["embate"]) * (rel / 36.0) * (0.35 + 1.05 * de_lado) * rng.randf_range(0.8, 1.25) * 1.35
	c.casco -= dano
	a.casco -= dano * (0.10 if a.tipo == "gale" else 0.32)
	c.gente = maxf(0.0, c.gente - dano * 0.05)
	a.vel *= 0.25
	_ev("embate", c, Lingua.t("%s abalroou %s!") % [a.nome, c.nome] if dano > 14.0 else "", a.lado)
	_ver_casco(c)
	_ver_casco(a)


func _agarrar(a: Navio, c: Navio) -> void:
	if not a.vivo() or not c.vivo():
		return
	var quer := (a.modo == "abordar" and a.alvo == c.id and a.preso < 0) or (c.modo == "abordar" and c.alvo == a.id and c.preso < 0)
	if not quer or a.tipo == "brulote" or c.tipo == "brulote" or absf(a.vel) + absf(c.vel) > 60.0:
		return
	lacos.append([mini(a.id, c.id), maxi(a.id, c.id)])
	a.preso = c.id
	c.preso = a.id
	_ev("abordagem", a, Lingua.t("Ganchos lançados! %s e %s lutam corpo a corpo.") % [a.nome, c.nome])


func _abordagens(dt: float) -> void:
	if lacos.is_empty():
		return
	var perdas := {}
	for n in navios:
		if n.preso < 0:
			continue
		var deles := 0.0
		var soma := 0.0
		var melhor: Navio = null
		for o in _presos_a(n):
			if not o.vivo() or o.lado == n.lado:
				largar(o)
				return
			var f := _forca(o)
			soma += f
			deles += f / maxf(1.0, _presos_a(o).size())
			if melhor == null or f > _forca(melhor):
				melhor = o
		if melhor == null:
			largar(n)
			return
		perdas[n] = [(0.3 + deles * 0.026) * rng.randf_range(0.5, 1.5) * dt, soma, melhor]
	for n2: Navio in perdas:
		n2.gente = maxf(0.0, n2.gente - float(perdas[n2][0]))
	for n3: Navio in perdas:
		if n3.gente >= 2.0 and _forca(n3) >= float(perdas[n3][1]) * 0.22:
			continue
		var ganha: Navio = perdas[n3][2]
		largar(n3)
		n3.lado = ganha.lado
		n3.gente = maxf(2.0, ganha.gente * 0.3)
		ganha.gente *= 0.7
		n3.alvo = -1
		n3.ponto = Vector2.INF
		n3.fogo *= 0.5
		_ev("tomado", n3, Lingua.t("%s foi tomado!") % n3.nome, ganha.lado)
		return


## Quanto vale a gente de um navio, corpo a corpo: os castelos da nau ajudam quem lá está.
func _forca(n: Navio) -> float:
	return n.gente * float(qual[n.lado]) * (1.25 if n.tipo == "nau" else 1.0)


# ---------- quem joga pelo computador ----------

func _pensar(n: Navio) -> void:
	if n.preso >= 0:
		return
	var alvo := navio(n.alvo)
	if alvo != null and alvo.vivo() and alvo.lado != n.lado and fmod(tempo + n.id * 0.7, 5.0) > 0.05:
		return
	var melhor: Navio = null
	var mm := -1e9
	for o in navios:
		if not o.vivo() or o.lado == n.lado or o.tipo == "brulote":
			continue
		var d := n.p().distance_to(o.p())
		var m := -d * 0.8
		match n.modo:
			"abordar":
				m += (n.gente * float(qual[n.lado]) - o.gente * float(qual[o.lado])) * 6.0
			"abalroar":
				m += o.casco_max * 0.8
			"fogo":
				m += o.casco_max * 3.0
		if o.preso >= 0:
			m += 120.0 if n.modo == "abordar" else -200.0
		if m > mm:
			mm = m
			melhor = o
	if melhor == null:
		return
	# quem tem pouca gente não se mete a abordar
	if n.modo == "abordar" and _peso(n.lado) < _peso(1 - n.lado) * 0.6:
		n.modo = "longe"
	n.alvo = melhor.id
	n.ponto = Vector2.INF


func gente_de(lado: int) -> float:
	var s := 0.0
	for n in navios:
		if n.lado == lado and n.vivo():
			s += n.gente
	return s


func navios_de(lado: int) -> int:
	var s := 0
	for n in navios:
		if n.lado == lado and n.vivo():
			s += 1
	return s


# ---------- ida e volta ao mapa ----------

## Reparte a gente de uma hoste pelos seus navios.
static func frota_de(h: Hoste) -> Array:
	var out := []
	var lug := maxf(1.0, h.lugares())
	var resto := float(h.homens())
	for v in h.navios:
		var g := minf(resto, ceilf(h.homens() * float(Navios.TABELA[v["tipo"]]["homens"]) / lug))
		resto -= g
		out.append({"tipo": v["tipo"], "casco": v["casco"], "nome": Lingua.t(String(v["nome"])), "gente": g})
	if out.is_empty():
		out.append({"tipo": "barca", "casco": 60, "nome": Lingua.t("Barca velha"), "gente": resto})
	return out


## Quanto vale a gente de uma hoste no convés (os corsários e os nórdicos estão em casa).
static func qualidade(h: Hoste) -> float:
	var s := 0.0
	for u in h.unidades:
		s += float(u["homens"]) * float(Hoste.PESO.get(u["tipo"], 1.0)) * (1.6 if u["tipo"] == "corsarios" else (1.2 if u["tipo"] == "machados" else (0.7 if u["tipo"] in ["cavalaria", "carros", "falange"] else 1.0)))
	return clampf(s / maxf(1.0, h.homens()), 0.5, 2.6)


static func de_encontro(m: Mundo, eu: Hoste, eles: Hoste, semente: int) -> BatalhaNaval:
	var estreito := false
	for ps: Dictionary in Mundo.PASSOS:
		if ps["tipo"] == "estreito" and Vector2(eu.x, eu.y).distance_to(Vector2(ps["x"], ps["y"])) < 700.0:
			estreito = true
	var np := 1 + (3 if estreito else 0) + (2 if TerrenoMundo.costa(eu.x, eu.y) > -220.0 else 0)
	return criar([frota_de(eu), frota_de(eles)], {"semente": semente, "vento": m.vento(), "ceu": m.tempo_em(eu.x, eu.y), "qual": [qualidade(eu), qualidade(eles)], "pedras": np})


## Passa para as hostes o que sobrou: gente, cascos e navios tomados.
func aplicar(eu: Hoste, eles: Hoste) -> void:
	for lado in 2:
		var h: Hoste = [eu, eles][lado]
		var ficou := 0.0
		h.navios.clear()
		for n in navios:
			if n.lado == lado and n.vivo() and n.tipo != "brulote" or (n.lado == lado and n.vivo() and n.dono == lado):
				h.navios.append({"tipo": n.tipo, "casco": maxi(5, int(n.casco)), "nome": n.nome})
				ficou += n.gente
		if vencedor == lado:
			ficou += (float(gente_ini[lado]) - ficou) * 0.2       # os feridos e os que foram pescados da água
		var f := clampf(ficou / maxf(1.0, float(gente_ini[lado])), 0.0, 1.0)
		for u in h.unidades:
			u["homens"] = roundi(int(u["homens"]) * f)
		while h.navios.size() > 6:
			h.navios.pop_back()
