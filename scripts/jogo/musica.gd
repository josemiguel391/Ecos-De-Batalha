class_name Musica
extends Node
## A banda sonora: escolhe a peça conforme o sítio e o que se passa, e troca-as com jeito.
##
## Tema principal no menu; em cada terra o tema do povo que lá vive; na estrada, a da estrada, com silêncios pelo meio;
## fogueira à noite; e em batalha duas camadas iguais em comprimento: a de baixo toca sempre, a de cima sobe quando a luta aquece.
## As peças estão em musica/ (feitas em ferramentas/musica com amostras de domínio público).

const POVO := ["estrada", "korvath", "skjold", "helara", "rio", "harmonia", "aldermar", "serenna", "piratas"]
const VOL := {"tema": 0.9, "estrada": 0.62, "fogueira": 0.75}

var jogo: Jogo
var mudo := false
var agora := ""                        ## a peça que se está a ouvir
var forcada := ""                      ## uma cena pediu esta
var _a: Array[AudioStreamPlayer] = []  ## quatro leitores: dois pares (peça nova e peça velha), cada par com duas camadas
var _vol := [0.0, 0.0, 0.0, 0.0]
var _quer := [0.0, 0.0, 0.0, 0.0]
var _par := 0
var _pausa := 0.0                      ## segundos de silêncio que faltam
var _toca := 0.0                       ## há quanto tempo toca esta
var _regiao := -1
var _na_regiao := 0.0
var _ouvida := {}                      ## povo -> quando se ouviu pela última vez
var _t := 0.0
var _calor := 0.0
var _rng := RandomNumberGenerator.new()
static var _pecas := {}


func _ready() -> void:
	_rng.randomize()
	process_mode = Node.PROCESS_MODE_ALWAYS
	for _k in 4:
		var p := AudioStreamPlayer.new()
		p.volume_db = -80.0
		add_child(p)
		_a.append(p)


static func peca(nome: String) -> AudioStream:
	if not _pecas.has(nome):
		var cam := "res://musica/%s.ogg" % nome
		var s: AudioStream = load(cam) if ResourceLoader.exists(cam) else null
		if s is AudioStreamOggVorbis:
			(s as AudioStreamOggVorbis).loop = true
		_pecas[nome] = s
	return _pecas[nome]


## Que peça devia estar a tocar agora ("" = silêncio).
func _escolher(delta: float) -> String:
	if jogo == null:
		return ""
	if forcada != "":
		return forcada
	match jogo.estado:
		"menu", "instrucoes":
			return "tema"
		"batalha", "mar", "fim":
			if jogo.estado == "mar":
				return "batalha"
			if jogo.campo.b == null or jogo.estado == "fim":
				return agora if jogo.estado == "fim" else "batalha"
			# muralhas e dragões têm música mais pesada
			if jogo.campo.b.terreno.muralha or not jogo.campo.b.fera.is_empty():
				return "cerco"
			return "batalha"
		"mapa":
			return _no_mapa(delta)
	return ""


func _no_mapa(delta: float) -> String:
	var m := jogo.mundo
	var eu := m.jogador() if m != null else null
	if eu == null:
		return ""
	var id := String(m.cena.get("id", ""))
	if id == "acampar":
		return "fogueira"
	# a terra onde estás: é preciso lá ficar um bocado para a música mudar
	var r := -1
	if eu.em_pov >= 0:
		r = int(m.pov[eu.em_pov].get("terra", m.pov[eu.em_pov]["lado"]))
	elif not eu.no_mar:
		r = TerrenoMundo.regiao(eu.x, eu.y)
	if r < 1 or r > 8:
		r = 0
	if r != _regiao:
		_na_regiao += delta
		if _na_regiao > (0.6 if eu.em_pov >= 0 else 6.0):
			_regiao = r
			_na_regiao = 0.0
	else:
		_na_regiao = 0.0
	if _pausa > 0.0:
		_pausa -= delta
		# só uma terra que não se ouve há muito corta o silêncio
		if _regiao > 0 and _t - float(_ouvida.get(_regiao, -999.0)) > 260.0:
			_pausa = 0.0
			return POVO[_regiao]
		return ""
	if agora == "":
		return POVO[_regiao] if _regiao > 0 and _t - float(_ouvida.get(_regiao, -999.0)) > 260.0 else "estrada"
	if agora in POVO:
		var s := _a[_par * 2].stream
		if s != null and _toca > s.get_length() * (1.0 if s.get_length() > 100.0 else 2.0) - 4.0:
			_pausa = _rng.randf_range(35.0, 80.0)
			return ""
		# de um povo para outro muda logo; a estrada só cede a uma terra que não se ouve há muito
		if agora != "estrada" and _regiao > 0 and agora != POVO[_regiao]:
			return POVO[_regiao]
		if agora == "estrada" and _regiao > 0 and _t - float(_ouvida.get(_regiao, -999.0)) > 260.0:
			return POVO[_regiao]
		return agora
	return POVO[maxi(0, _regiao)]


func _mudar(nome: String) -> void:
	agora = nome
	_toca = 0.0
	_quer[_par * 2] = 0.0
	_quer[_par * 2 + 1] = 0.0
	_par = 1 - _par
	var duas := ResourceLoader.exists("res://musica/%s_b.ogg" % nome)
	for c in 2:
		var p := _a[_par * 2 + c]
		p.stop()
		_vol[_par * 2 + c] = 0.0
		p.stream = null
		if nome == "" or (c == 1 and not duas):
			_quer[_par * 2 + c] = 0.0
			continue
		p.stream = peca(nome + (["_a", "_b"][c] if duas else ""))
		if p.stream == null:
			continue
		p.volume_db = -80.0
		_quer[_par * 2 + c] = float(VOL.get(nome, 0.8)) if c == 0 else 0.0
	for c2 in 2:
		if _a[_par * 2 + c2].stream != null:
			_a[_par * 2 + c2].play()


func _process(delta: float) -> void:
	delta = minf(delta, 0.1)
	_t += delta
	_toca += delta
	var q := _escolher(delta)
	if q != agora:
		_mudar(q)
	if agora in POVO:
		_ouvida[POVO.find(agora)] = _t
	# a camada de cima acompanha a luta
	var c := 0.0
	if jogo != null and jogo.estado == "batalha" and jogo.campo.b != null:
		c = jogo.campo.luta
	elif jogo != null and jogo.estado == "mar":
		c = 0.7
	_calor = move_toward(_calor, c, delta * (0.35 if c > _calor else 0.12))
	if _a[_par * 2 + 1].stream != null:
		_quer[_par * 2 + 1] = 0.9 * _calor
	if jogo != null and jogo.estado == "fim":
		_quer[_par * 2] = 0.35
		_quer[_par * 2 + 1] = 0.0
	var geral := 0.0 if mudo else Opcoes.vol_geral * Opcoes.vol_musica
	for k in 4:
		var velho := k >> 1 != _par
		_vol[k] = move_toward(float(_vol[k]), float(_quer[k]), delta * (0.4 if velho else 0.55))
		var p := _a[k]
		p.volume_db = linear_to_db(maxf(0.0001, float(_vol[k]) * geral * 0.85))
		if velho and _vol[k] <= 0.0 and p.playing:
			p.stop()
