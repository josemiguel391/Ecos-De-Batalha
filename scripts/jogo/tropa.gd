class_name Tropa
extends RefCounted
## Os bonecos de uma unidade, um a um: onde está cada soldado, para onde olha, se anda ou dá um golpe.
##
## As regras tratam a unidade como um corpo só (ver Unidade e Batalha). Isto é apenas o que se vê:
## cada boneco procura o seu lugar na formação ao seu ritmo, quem está encostado ao inimigo bate-se,
## quem cai fica no chão, e quando a unidade quebra foge cada um por si.

const BATE := 0.46         ## em que altura do golpe (0 a 1) é que a arma chega
## Quanto dura o golpe de cada tropa, em segundos: um machado a duas mãos é lento, uma espada nem tanto.
const DURA := {"lanceiros": 0.62, "pesada": 0.66, "levas": 0.7, "arqueiros": 0.55, "cavalaria": 0.6, "general": 0.55, "machados": 0.92, "falange": 0.7, "carros": 0.6,
	"retentores": 0.7, "arqcav": 0.6, "besteiros": 0.55, "corsarios": 0.52}

## Quantos homens vale cada boneco. Num bando pequeno vê-se cada um; numa hoste grande são menos, com espaço para se bater.
static var razao := 2.0
var esx := 9.0                          ## espaço entre bonecos (de lado e em profundidade)
var esy := 9.0
var u: Unidade
var tipo_i := 0
var cavalo := false
var n := 0                              ## bonecos de pé
var x := PackedFloat32Array()           ## onde está cada um (no campo)
var y := PackedFloat32Array()
var ox := PackedFloat32Array()          ## para onde olha (vetor)
var oy := PackedFloat32Array()
var fase := PackedFloat32Array()        ## passada: avança com a distância andada
var golpe := PackedFloat32Array()       ## de 1 a 0 enquanto dá um golpe
var estilo := PackedByteArray()         ## qual dos dois golpes da sua arma está a dar
var apara := PackedFloat32Array()       ## > 0 enquanto apara
var par := PackedInt32Array()           ## o adversário de cada um: número na tropa inimiga (-1 = ninguém)
var par_t := PackedByteArray()          ## em qual dos contactos ele está
var todas: Array[Tropa] = []            ## as tropas da batalha, por número de unidade
var impactos := PackedFloat32Array()    ## golpes que chegaram agora: x, y, para onde (x, y), o que foi
const IMP_PASSO := 5
const ACERTOU := 0
const APAROU := 1
const NO_ESCUDO := 2
var dura := 0.6
var tem_escudo := false
var _et: Array[Tropa] = [null, null, null, null]
var prox := PackedFloat32Array()        ## segundos até ao próximo golpe
var gx := PackedFloat32Array()          ## para onde bate
var gy := PackedFloat32Array()
var jx := PackedFloat32Array()          ## desvio pessoal dentro da formação (-1 a 1)
var jy := PackedFloat32Array()
var ritmo := PackedFloat32Array()       ## uns andam mais depressa do que outros
var atraso := PackedFloat32Array()      ## uns reagem mais tarde do que outros (0 a 1)
var vari := PackedByteArray()           ## variante do boneco (pele, pelagem, chapéu)
var vet := PackedInt32Array()           ## qual dos veteranos da unidade é este boneco (-1 = nenhum)
var anda := PackedByteArray()           ## 1 se está a andar
var luta := PackedByteArray()           ## 1 se está encostado ao inimigo
var abalo := PackedFloat32Array()       ## > 0 enquanto recua por levar um golpe ou um encontrão
var brande := PackedFloat32Array()      ## > 0 enquanto quem está atrás levanta a arma e grita
var caidos := PackedFloat32Array()      ## de quem caiu neste instante: x, y, para onde é atirado (x, y), variante
const CAI_PASSO := 5
var causa := ""                         ## de que foram as últimas baixas ("flechas" ou "corpo")
var porta := 0                          ## quem leva o estandarte

var _sx := PackedFloat32Array()         ## o lugar de cada um na formação
var _sy := PackedFloat32Array()
var _lx := PackedFloat32Array()         ## para onde olha quem está no seu lugar
var _ly := PackedFloat32Array()
var _ex := PackedFloat32Array()         ## inimigos encostados: centro, frente e meias medidas
var _ey := PackedFloat32Array()
var _efx := PackedFloat32Array()
var _efy := PackedFloat32Array()
var _ew := PackedFloat32Array()
var _ed := PackedFloat32Array()
var _epq := PackedByteArray()           ## 1 se o inimigo encostado é pouca gente (dá para o cercar)
var _ecg := PackedByteArray()           ## 1 se o inimigo encostado é cavalaria a carregar
var _rng := RandomNumberGenerator.new()
var _relogio := 0.0


func _init(unidade: Unidade, semente: int) -> void:
	u = unidade
	tipo_i = Figuras.indice_tipo(u.tipo.chave)
	cavalo = u.tipo.cavalaria
	dura = float(DURA.get(u.tipo.chave, 0.6))
	tem_escudo = u.tipo.chave in ["lanceiros", "pesada", "falange"]
	_rng.seed = semente * 7919 + u.id * 131 + 17
	var esc := sqrt(razao / u.tipo.por_figura)
	esx = maxf(u.tipo.esp_x * esc, 16.0 if cavalo else 10.4)
	esy = maxf(u.tipo.esp_y * esc, 18.0 if cavalo else 10.0)
	n = _quantos()
	x.resize(n)
	y.resize(n)
	ox.resize(n)
	oy.resize(n)
	fase.resize(n)
	golpe.resize(n)
	estilo.resize(n)
	apara.resize(n)
	par.resize(n)
	par.fill(-1)
	par_t.resize(n)
	prox.resize(n)
	gx.resize(n)
	gy.resize(n)
	jx.resize(n)
	jy.resize(n)
	ritmo.resize(n)
	atraso.resize(n)
	_sx.resize(n)
	_sy.resize(n)
	_lx.resize(n)
	_ly.resize(n)
	_ex.resize(4)
	_ey.resize(4)
	_efx.resize(4)
	_efy.resize(4)
	_ew.resize(4)
	_ed.resize(4)
	_epq.resize(4)
	_ecg.resize(4)
	abalo.resize(n)
	brande.resize(n)
	vari.resize(n)
	anda.resize(n)
	luta.resize(n)
	for i in n:
		jx[i] = _rng.randf() * 2.0 - 1.0
		jy[i] = _rng.randf() * 2.0 - 1.0
		ritmo[i] = 0.86 + _rng.randf() * 0.3
		atraso[i] = _rng.randf()
		fase[i] = _rng.randf() * 4.0
		prox[i] = _rng.randf() * 1.5
		vari[i] = _rng.randi() % Figuras.N_VAR
	vet.resize(n)
	vet.fill(-1)
	# os que têm nome vão à frente, ao lado do estandarte
	var meio := maxi(0, roundi(u.colunas * u.tipo.esp_x / esx) >> 1)
	var abre := maxi(1, roundi(meio * 0.62))
	for q in u.vets.size():
		var onde := clampi(meio + [abre, -abre, 1][q % 3], 0, n - 1)
		if n > q and vet[onde] < 0:
			vet[onde] = q
	_lugares()
	for i in n:
		x[i] = _sx[i] + jx[i] * 0.6
		y[i] = _sy[i] + jy[i] * 0.6
		ox[i] = _lx[i]
		oy[i] = _ly[i]


## Chamar uma vez por imagem. "dt" são os segundos de jogo que passaram.
func atualizar(dt: float) -> void:
	caidos.clear()
	impactos.clear()
	_acertar_numero()
	if n == 0 or dt <= 0.0:
		return
	_relogio += dt
	_lugares()
	var tp := u.tipo
	var fx := cos(u.dir)
	var fy := sin(u.dir)
	var rx := -fy
	var ry := fx
	var foge := u.estado == Unidade.FUGA
	var solto := 1.25 - tp.disciplina
	var folga := 0.5 + solto * 1.5
	if u.parede:
		folga *= 0.4
	if u.desordem > 0.0 or u.aperto > 0.0:
		folga += 2.0
	if u.moral < 30.0:
		folga += 1.3
	if u.t_floresta:
		folga += 1.5
	if foge:
		folga = 0.0
	var arrasto := solto * 0.9
	var m := 0
	if u.em_combate:
		m = _ler_inimigos()
	var alcance := 26.0 if cavalo else (22.0 if u.tipo.chave in ["lanceiros", "falange"] else 17.5)
	var v_base := maxf(u.vel, 0.0) + (30.0 if cavalo else 16.0)
	for i in n:
		var ax := _sx[i] + (rx * jx[i] + fx * jy[i]) * folga - u.vx * atraso[i] * arrasto
		var ay := _sy[i] + (ry * jx[i] + fy * jy[i]) * folga - u.vy * atraso[i] * arrasto
		var px := x[i]
		var py := y[i]
		var a_lutar := false
		var perto := 1e9
		var cerca := false
		var choque := false
		var qual := 0
		if m > 0:
			# a que distância está do inimigo mais próximo, e para que lado ele fica
			var melhor := 1e9
			var bx := 0.0
			var by := 0.0
			for k in m:
				var dx0 := px - _ex[k]
				var dy0 := py - _ey[k]
				var lf := dx0 * _efx[k] + dy0 * _efy[k]
				var ll := -dx0 * _efy[k] + dy0 * _efx[k]
				var cl := clampf(ll, -_ew[k], _ew[k])
				var cf := clampf(lf, -_ed[k], _ed[k])
				var vl := cl - ll
				var vf := cf - lf
				var dd := sqrt(vl * vl + vf * vf)
				if dd < melhor:
					melhor = dd
					cerca = _epq[k] == 1
					choque = _ecg[k] == 1
					qual = k
					if dd > 0.01:
						bx = (-_efy[k] * vl + _efx[k] * vf) / dd
						by = (_efx[k] * vl + _efy[k] * vf) / dd
					else:
						var dc := sqrt(dx0 * dx0 + dy0 * dy0) + 0.001
						bx = -dx0 / dc
						by = -dy0 / dc
			perto = melhor
			if melhor < alcance:
				a_lutar = true
				if melhor > 5.0:
					var aperta := minf(melhor - 5.0, 3.5)
					ax += bx * aperta
					ay += by * aperta
				# ninguém luta parado: avança, mede, recua
				var danca := sin(_relogio * (1.5 + ritmo[i]) + atraso[i] * 40.0) * 2.6
				ax += bx * danca + rx * sin(_relogio * 0.9 + jx[i] * 30.0) * 1.3
				ay += by * danca + ry * sin(_relogio * 0.9 + jx[i] * 30.0) * 1.3
				if choque and abalo[i] <= 0.0 and _rng.randf() < dt * 3.0:
					# a cavalaria entra a galope: quem está à frente é atirado para trás
					abalo[i] = 0.45
			elif cerca and melhor < 90.0:
				# o inimigo é pouca gente: quem não chega lá dá a volta e fecha-o num anel
				var anel := alcance * 0.55
				ax = px + bx * (melhor - anel) + rx * jx[i] * 2.0
				ay = py + by * (melhor - anel) + ry * jx[i] * 2.0
			elif melhor < 70.0:
				# os de trás empurram para a frente, à espera de vez
				ax += bx * minf(melhor * 0.25, 5.0)
				ay += by * minf(melhor * 0.25, 5.0)
			if a_lutar and par[i] >= 0 and par_t[i] == qual and _et[qual] != null and par[i] < _et[qual].n:
				# tem adversário: vira-se para ele e guarda a distância da sua arma
				var ax2 := _et[qual].x[par[i]] - px
				var ay2 := _et[qual].y[par[i]] - py
				var da := sqrt(ax2 * ax2 + ay2 * ay2) + 0.001
				if da < alcance + 14.0:
					bx = ax2 / da
					by = ay2 / da
					var falta := clampf(da - (18.0 if cavalo else (17.0 if alcance > 20.0 else 13.0)), -3.0, 4.0)
					ax += bx * falta
					ay += by * falta
			if melhor < 90.0:
				gx[i] = bx
				gy[i] = by
		luta[i] = 1 if a_lutar else 0
		if abalo[i] > 0.0:
			# recua um passo, aos tropeções
			var q := abalo[i]
			ax -= gx[i] * 6.0 * q
			ay -= gy[i] * 6.0 * q
		var dx := ax - px
		var dy := ay - py
		var d := sqrt(dx * dx + dy * dy)
		var andou := 0.0
		if d > 0.25:
			var vmax := (v_base + 26.0 * minf(d / 40.0, 1.0)) * ritmo[i]
			# depressa quando está longe do seu lugar, a travar quando chega
			vmax = minf(vmax, 3.0 + d * 5.5)
			andou = minf(d, vmax * dt)
			x[i] = px + dx / d * andou
			y[i] = py + dy / d * andou
			fase[i] += andou * ((0.2 if u.vel > 45.0 else 0.4) if cavalo else (0.4 if u.vel > 34.0 or foge else 0.62))
		var rapido := andou / dt > 5.0
		anda[i] = 1 if rapido else 0
		if a_lutar:
			ox[i] = gx[i]
			oy[i] = gy[i]
			prox[i] -= dt
			if prox[i] <= 0.0 and abalo[i] <= 0.0 and apara[i] <= 0.0:
				_escolher_par(i, qual, alcance + 9.0)
				golpe[i] = 1.0
				estilo[i] = 1 if _rng.randf() < 0.4 else 0
				prox[i] = dura + 0.15 + _rng.randf() * (0.5 if u.impeto > 0.0 else 0.95)
			if golpe[i] > 0.0:
				var antes := golpe[i]
				# um instante parado quando a arma chega: é o que dá peso ao golpe
				var vel_g := 1.0 if absf(1.0 - antes - BATE - 0.05) > 0.06 else 0.45
				golpe[i] = maxf(0.0, antes - dt / dura * vel_g)
				if 1.0 - antes < BATE and 1.0 - golpe[i] >= BATE:
					_bater(i, qual)
		elif perto < 90.0 and not foge:
			# atrás da primeira fila: virado para o inimigo, a brandir a arma de vez em quando
			ox[i] = gx[i]
			oy[i] = gy[i]
			if brande[i] <= 0.0 and _rng.randf() < dt * 0.45:
				brande[i] = 0.7
		elif rapido and d > 3.0:
			ox[i] = dx / d
			oy[i] = dy / d
		elif not rapido:
			ox[i] = _lx[i]
			oy[i] = _ly[i]
		if golpe[i] > 0.0 and not a_lutar:
			golpe[i] = maxf(0.0, golpe[i] - dt / dura)
		if apara[i] > 0.0:
			apara[i] = maxf(0.0, apara[i] - dt)
		if abalo[i] > 0.0:
			abalo[i] = maxf(0.0, abalo[i] - dt)
		if brande[i] > 0.0:
			brande[i] = maxf(0.0, brande[i] - dt)
	porta = mini(n - 1, maxi(0, roundi(u.colunas * tp.esp_x / esx) >> 1))


## Procura, na unidade inimiga encostada, quem está mais perto e com menos gente em cima.
func _escolher_par(i: int, k: int, ate: float) -> void:
	var t := _et[k]
	par[i] = -1
	if t == null:
		return
	par_t[i] = k
	var melhor := ate * ate
	var px := x[i]
	var py := y[i]
	for j in t.n:
		var dx := t.x[j] - px
		var dy := t.y[j] - py
		var d := dx * dx + dy * dy
		if d < melhor * (0.7 if t.abalo[j] > 0.0 else 1.0):
			melhor = d
			par[i] = j


## A arma chegou: o outro apara, segura com o escudo, ou leva com ela.
func _bater(i: int, k: int) -> void:
	var t := _et[k]
	var j := par[i]
	if t == null or j < 0 or j >= t.n:
		return
	var o_que := ACERTOU
	var de_frente := t.ox[j] * gx[i] + t.oy[j] * gy[i] < -0.25
	if de_frente and t.abalo[j] <= 0.0 and t.u.estado == Unidade.OK:
		var hip := 0.62 if t.tem_escudo else 0.42
		if t.u.folego < 30.0:
			hip -= 0.15
		if u.impeto > 0.0:
			hip -= 0.3
		if _rng.randf() < hip:
			o_que = NO_ESCUDO if t.tem_escudo and _rng.randf() < 0.65 else APAROU
	if o_que == ACERTOU:
		t.abalo[j] = 0.5 if (cavalo or dura > 0.8) else 0.36
		t.golpe[j] = 0.0
		t.gx[j] = -gx[i]
		t.gy[j] = -gy[i]
	else:
		t.apara[j] = 0.32
		if t.golpe[j] > 1.0 - BATE:
			t.golpe[j] = 0.0
	if impactos.size() < 120:
		impactos.append(lerpf(x[i], t.x[j], 0.62))
		impactos.append(lerpf(y[i], t.y[j], 0.62))
		impactos.append(gx[i])
		impactos.append(gy[i])
		impactos.append(float(o_que))


## Quem estiver a mais (a unidade perdeu homens) cai; se a unidade saiu do campo, desaparecem todos.
func _acertar_numero() -> void:
	var quer := _quantos()
	if u.estado == Unidade.FORA:
		quer = 0
		if not u.destruida:
			n = 0
			return
	while n > quer:
		_cair(_vitima())


func _quantos() -> int:
	if u.tipo.colosso:
		return 1 if u.homens > 0 else 0
	return ceili(u.homens / razao) if u.homens > 0 else 0


func _vitima() -> int:
	if n <= 1:
		return 0
	if not u.vets.is_empty():
		# se as regras dizem que um veterano caiu, é ele que cai; e quem elas não derrubaram fica de pé até ao fim
		for i0 in n:
			if vet[i0] >= 0 and u.vets[vet[i0]]["caiu"] != "":
				return i0
		for _k in 6:
			var c := _sorteia()
			if vet[c] < 0:
				return c
	return _sorteia()


func _sorteia() -> int:
	if causa != "flechas" and u.em_combate:
		# cai quem acabou de levar um golpe; à falta disso, alguém da frente
		var frente := -1
		var ini := _rng.randi() % n
		for q in n:
			var i := (ini + q) % n
			if abalo[i] > 0.12 and luta[i] == 1:
				return i
			if frente < 0 and luta[i] == 1:
				frente = i
		if frente >= 0:
			return frente
	return _rng.randi() % n


func _cair(k: int) -> void:
	caidos.append(x[k])
	caidos.append(y[k])
	# para onde vai o corpo: para trás de quem lhe bateu, ou para um lado qualquer
	if luta[k] == 1 or causa != "flechas":
		caidos.append(-gx[k])
		caidos.append(-gy[k])
	else:
		var a := _rng.randf() * TAU
		caidos.append(cos(a) * 0.4)
		caidos.append(sin(a) * 0.4)
	caidos.append(float(vari[k] + 10 * (vet[k] + 1)))
	var ult := n - 1
	if k != ult:
		# o último da formação vem ocupar o lugar de quem caiu (mas parte de onde está)
		x[k] = x[ult]
		y[k] = y[ult]
		ox[k] = ox[ult]
		oy[k] = oy[ult]
		fase[k] = fase[ult]
		golpe[k] = golpe[ult]
		estilo[k] = estilo[ult]
		apara[k] = apara[ult]
		par[k] = -1
		abalo[k] = abalo[ult]
		brande[k] = brande[ult]
		prox[k] = prox[ult]
		jx[k] = jx[ult]
		jy[k] = jy[ult]
		ritmo[k] = ritmo[ult]
		atraso[k] = atraso[ult]
		vari[k] = vari[ult]
		vet[k] = vet[ult]
		anda[k] = anda[ult]
		luta[k] = 0
		gx[k] = gx[ult]
		gy[k] = gy[ult]
	n = ult


func _ler_inimigos() -> int:
	var m := mini(4, u.contactos.size())
	var k := 0
	for c in u.contactos:
		if k >= m:
			break
		var e := c.o
		if e.estado == Unidade.FORA:
			continue
		_et[k] = todas[e.id] if e.id < todas.size() else null
		_ex[k] = e.x
		_ey[k] = e.y
		_efx[k] = cos(e.dir)
		_efy[k] = sin(e.dir)
		if e.estado == Unidade.FUGA:
			_ew[k] = e.raio
			_ed[k] = e.raio
		else:
			_ew[k] = e.meia_larg
			_ed[k] = e.meia_prof
		# poucos e apertados: os de trás vêm à volta deles
		_epq[k] = 1 if (e.cercada or (e.figuras <= 12 and u.figuras >= e.figuras * 2)) else 0
		_ecg[k] = 1 if (e.tipo.cavalaria and e.impeto > 0.0 and c.zona_em_mim != Contacto.RETAGUARDA) else 0
		k += 1
	return k


## Calcula o lugar de cada boneco na formação em que a unidade está agora.
@warning_ignore("integer_division")
func _lugares() -> void:
	var tp := u.tipo
	var fx := cos(u.dir)
	var fy := sin(u.dir)
	var rx := -fy
	var ry := fx
	if u.estado == Unidade.FUGA:
		# cada um por si: uma mancha solta, com os mais lentos a ficar para trás
		var raio := 5.0 + sqrt(float(n)) * esx * 0.8
		for i in n:
			var lat := jx[i] * raio
			var prof := jy[i] * raio * 1.2 - atraso[i] * raio * 1.3
			_sx[i] = u.x + rx * lat + fx * prof
			_sy[i] = u.y + ry * lat + fy * prof
			_lx[i] = fx
			_ly[i] = fy
		return
	if u.quadrado:
		var k := maxi(1, roundi(u.colunas * tp.esp_x / esx))
		var filas := ceili(float(n) / k)
		var ex := esx * 0.9
		var ey := esy * 0.9
		var mw := maxf(1.0, (k - 1) * 0.5 * ex)
		var md := maxf(1.0, (filas - 1) * 0.5 * ey)
		for i in n:
			var fila := i / k
			var col := i % k
			var nesta := k if fila < filas - 1 else n - k * (filas - 1)
			var lat := (col - (nesta - 1) * 0.5) * ex
			var prof := ((filas - 1) * 0.5 - fila) * ey
			_sx[i] = u.x + rx * lat + fx * prof
			_sy[i] = u.y + ry * lat + fy * prof
			# cada lado do quadrado olha para fora
			if absf(lat) / mw > absf(prof) / md:
				var s := signf(lat)
				_lx[i] = rx * s
				_ly[i] = ry * s
			else:
				var s2 := 1.0 if prof >= 0.0 else -1.0
				_lx[i] = fx * s2
				_ly[i] = fy * s2
		return
	if u.cunha:
		var filas_c := maxi(1, floori((-1.0 + sqrt(1.0 + 4.0 * maxi(0, n - 1))) / 2.0) + 1)
		var passo_x := esx * 0.66
		for i in n:
			var fila := floori((-1.0 + sqrt(1.0 + 4.0 * i)) / 2.0)
			var ini := fila * (fila + 1)
			var nesta := mini(2 * (fila + 1), n - ini)
			var lat := (i - ini - (nesta - 1) * 0.5) * passo_x
			var prof := ((filas_c - 1) * 0.5 - fila) * esy
			_sx[i] = u.x + rx * lat + fx * prof
			_sy[i] = u.y + ry * lat + fy * prof
			_lx[i] = fx
			_ly[i] = fy
		return
	var cols := maxi(1, roundi(u.colunas * tp.esp_x / esx))
	var filas_l := ceili(float(n) / cols)
	var ex2 := esx * (0.84 if u.parede else 1.0)
	var ey2 := esy * (0.9 if u.parede else 1.0)
	for i in n:
		var fila := i / cols
		var col := i % cols
		var nesta := cols if fila < filas_l - 1 else n - cols * (filas_l - 1)
		var lat := (col - (nesta - 1) * 0.5) * ex2
		var prof := ((filas_l - 1) * 0.5 - fila) * ey2
		_sx[i] = u.x + rx * lat + fx * prof
		_sy[i] = u.y + ry * lat + fy * prof
		_lx[i] = fx
		_ly[i] = fy


## Que desenho tem agora o boneco "i" (ver as poses em Lutador). "tempo" é o do ecrã, para respirar.
func pose_de(i: int, tempo: float, tempo_b: float) -> int:
	var foge := u.estado == Unidade.FUGA
	if foge:
		return Lutador.FUGA + (int(fase[i]) & 3) if anda[i] == 1 else Lutador.SOFRE
	if abalo[i] > 0.0:
		return Lutador.SOFRE
	if apara[i] > 0.0:
		return Lutador.APARAR
	var g := golpe[i]
	if g > 0.0:
		var pg := 1.0 - g
		if estilo[i] == 0:
			return Lutador.GOLPE_A + (0 if pg < 0.34 else (1 if pg < BATE else (2 if pg < 0.76 else 3)))
		return Lutador.GOLPE_B + (0 if pg < BATE else (1 if pg < 0.76 else 2))
	if brande[i] > 0.0:
		return Lutador.BRADO + (int(brande[i] * 7.0) & 1)
	if anda[i] == 1 and luta[i] == 0:
		if u.vel > (45.0 if cavalo else 34.0):
			return Lutador.CORRER + int(fase[i]) % 6
		return Lutador.ANDAR + int(fase[i]) % 6
	if u.atira and u.flechas > 0 and not u.suster_fogo and u.contactos.is_empty():
		var seu := atraso[i] * 0.35
		var passou := tempo_b - u.t_tiro - seu
		if passou >= 0.0 and passou < 0.22:
			return Lutador.GOLPE_A + 2
		if passou >= 0.22 and passou < 0.95:
			return Lutador.GOLPE_A + 3
		if passou < 6.0 or u.alvo_tiro >= 0:
			var falta := u.recarga / maxf(0.1, u.mult_tiro) + seu
			return Lutador.GOLPE_A + (1 if falta < 0.9 else 0)
	if luta[i] == 1 or u.parede or u.em_combate:
		return Lutador.GUARDA + (int(tempo * 1.7 + atraso[i] * 9.0) & 1)
	if u.folego < 28.0:
		return Lutador.CANSADO
	return Lutador.PARADO + (int(tempo * 0.9 + atraso[i] * 11.0) & 1)


## Antes de a batalha começar o tempo está parado, mas a hoste pode gritar.
func bradar_parado(dt: float) -> void:
	for i in n:
		if brande[i] > 0.0:
			brande[i] = maxf(0.0, brande[i] - dt)
