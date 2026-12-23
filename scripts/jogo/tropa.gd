class_name Tropa
extends RefCounted
## Os bonecos de uma unidade, um a um: onde está cada soldado, para onde olha, se anda ou dá um golpe.
##
## As regras tratam a unidade como um corpo só (ver Unidade e Batalha). Isto é apenas o que se vê:
## cada boneco procura o seu lugar na formação ao seu ritmo, quem está encostado ao inimigo bate-se,
## quem cai fica no chão, e quando a unidade quebra foge cada um por si.

const T_GOLPE := 0.34      ## quanto dura um golpe, em segundos

var u: Unidade
var tipo_i := 0
var cavalo := false
var n := 0                              ## bonecos de pé
var x := PackedFloat32Array()           ## onde está cada um (no campo)
var y := PackedFloat32Array()
var ox := PackedFloat32Array()          ## para onde olha (vetor)
var oy := PackedFloat32Array()
var fase := PackedFloat32Array()        ## passada: avança com a distância andada
var golpe := PackedFloat32Array()       ## > 0 enquanto dá um golpe
var prox := PackedFloat32Array()        ## segundos até ao próximo golpe
var gx := PackedFloat32Array()          ## para onde bate
var gy := PackedFloat32Array()
var jx := PackedFloat32Array()          ## desvio pessoal dentro da formação (-1 a 1)
var jy := PackedFloat32Array()
var ritmo := PackedFloat32Array()       ## uns andam mais depressa do que outros
var atraso := PackedFloat32Array()      ## uns reagem mais tarde do que outros (0 a 1)
var vari := PackedByteArray()           ## variante do boneco (pele, pelagem, chapéu)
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
	_rng.seed = semente * 7919 + u.id * 131 + 17
	n = u.figuras
	x.resize(n)
	y.resize(n)
	ox.resize(n)
	oy.resize(n)
	fase.resize(n)
	golpe.resize(n)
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
	_lugares()
	for i in n:
		x[i] = _sx[i] + jx[i] * 0.6
		y[i] = _sy[i] + jy[i] * 0.6
		ox[i] = _lx[i]
		oy[i] = _ly[i]


## Chamar uma vez por imagem. "dt" são os segundos de jogo que passaram.
func atualizar(dt: float) -> void:
	caidos.clear()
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
	var alcance := 21.0 if cavalo else 14.5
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
			fase[i] += andou * (0.22 if cavalo else 0.42)
		var rapido := andou / dt > 5.0
		anda[i] = 1 if rapido else 0
		if a_lutar:
			ox[i] = gx[i]
			oy[i] = gy[i]
			prox[i] -= dt
			if prox[i] <= 0.0 and abalo[i] <= 0.0:
				golpe[i] = T_GOLPE
				prox[i] = 0.4 + _rng.randf() * (0.9 if u.impeto > 0.0 else 1.1)
			# quem perde homens depressa leva encontrões e recua
			if golpe[i] <= 0.0 and abalo[i] <= 0.0 and _rng.randf() < dt * (0.25 + u.sofrido * 0.04):
				abalo[i] = 0.3
		elif perto < 90.0 and not foge:
			# atrás da primeira fila: virado para o inimigo, a brandir a arma de vez em quando
			ox[i] = gx[i]
			oy[i] = gy[i]
			if brande[i] <= 0.0 and _rng.randf() < dt * 0.45:
				brande[i] = 0.5
		elif rapido and d > 3.0:
			ox[i] = dx / d
			oy[i] = dy / d
		elif not rapido:
			ox[i] = _lx[i]
			oy[i] = _ly[i]
		if golpe[i] > 0.0:
			golpe[i] = maxf(0.0, golpe[i] - dt)
		if abalo[i] > 0.0:
			abalo[i] = maxf(0.0, abalo[i] - dt)
		if brande[i] > 0.0:
			brande[i] = maxf(0.0, brande[i] - dt)
	porta = mini(n - 1, maxi(0, u.colunas >> 1))


## Quem estiver a mais (a unidade perdeu homens) cai; se a unidade saiu do campo, desaparecem todos.
func _acertar_numero() -> void:
	var quer := u.figuras
	if u.estado == Unidade.FORA:
		quer = 0
		if not u.destruida:
			n = 0
			return
	while n > quer:
		_cair(_vitima())


func _vitima() -> int:
	if n <= 1:
		return 0
	if causa != "flechas" and u.em_combate:
		for _k in 6:
			var i := _rng.randi() % n
			if luta[i] == 1:
				return i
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
	caidos.append(float(vari[k]))
	var ult := n - 1
	if k != ult:
		# o último da formação vem ocupar o lugar de quem caiu (mas parte de onde está)
		x[k] = x[ult]
		y[k] = y[ult]
		ox[k] = ox[ult]
		oy[k] = oy[ult]
		fase[k] = fase[ult]
		golpe[k] = golpe[ult]
		abalo[k] = abalo[ult]
		brande[k] = brande[ult]
		prox[k] = prox[ult]
		jx[k] = jx[ult]
		jy[k] = jy[ult]
		ritmo[k] = ritmo[ult]
		atraso[k] = atraso[ult]
		vari[k] = vari[ult]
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
		var raio := 5.0 + sqrt(float(n)) * tp.esp_x * 0.8
		for i in n:
			var lat := jx[i] * raio
			var prof := jy[i] * raio * 1.2 - atraso[i] * raio * 1.3
			_sx[i] = u.x + rx * lat + fx * prof
			_sy[i] = u.y + ry * lat + fy * prof
			_lx[i] = fx
			_ly[i] = fy
		return
	if u.quadrado:
		var k := maxi(1, u.colunas)
		var filas := ceili(float(n) / k)
		var ex := tp.esp_x * 0.9
		var ey := tp.esp_y * 0.9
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
		var filas_c := maxi(1, u.fileiras)
		var passo_x := tp.esp_x * 0.66
		for i in n:
			var fila := floori((-1.0 + sqrt(1.0 + 4.0 * i)) / 2.0)
			var ini := fila * (fila + 1)
			var nesta := mini(2 * (fila + 1), n - ini)
			var lat := (i - ini - (nesta - 1) * 0.5) * passo_x
			var prof := ((filas_c - 1) * 0.5 - fila) * tp.esp_y
			_sx[i] = u.x + rx * lat + fx * prof
			_sy[i] = u.y + ry * lat + fy * prof
			_lx[i] = fx
			_ly[i] = fy
		return
	var cols := maxi(1, u.colunas)
	var filas_l := ceili(float(n) / cols)
	var ex2 := tp.esp_x * (0.84 if u.parede else 1.0)
	var ey2 := tp.esp_y * (0.9 if u.parede else 1.0)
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
