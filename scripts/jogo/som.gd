class_name Som
extends Node
## Os sons do jogo: o ambiente, o barulho da luta, as trompas e os cliques.
##
## Os ficheiros estão em sons/ e foram feitos por síntese (ver ferramentas/gerar_sons.py).
## Para trocar um som, põe na pasta um .wav com o mesmo nome. O volume de cada coisa depende de estar
## ou não à vista: o que se passa fora do ecrã ouve-se ao longe.

const CICLOS := ["ambiente", "refrega", "gritaria", "marcha", "cascos"]
## O ar de cada sítio das cenas curtas (feitos em ferramentas/sons_cenas.py).
const CENAS := ["c_vento", "c_deserto", "c_neve", "c_chuva", "c_fogo", "c_forja", "c_mar", "c_campo", "c_noite", "c_sala", "c_encanto"]
const SOLTOS := ["tambor", "flechas_caem", "trabuco", "estrondo", "trompa_inicio", "trompa_carga", "trompa_longe", "carga", "fuga", "brado",
	"vitoria", "derrota", "clique", "ordem", "pagina", "lacre", "feito", "rugido", "fogo", "asas", "estrondo_ferro",
	"x_golem", "x_troll", "x_minotauro", "x_escorpiao", "x_leao", "x_grifo", "x_lobo", "x_cogumelo", "x_mula", "x_porta", "x_magia", "x_pesado", "x_passo", "x_moedas", "x_sino", "x_estala"]
## Sons com várias versões, para nunca se ouvir duas vezes seguidas o mesmo.
const VARIOS := {"lamina": 12, "escudo": 7, "carne": 6, "grito": 10, "silvo": 6, "tomba": 5, "salva": 2}

var campo: Campo
## Os volumes vêm das Opções (geral, ambiente, efeitos).
var mudo := false

var _sons := {}                   ## nome -> AudioStream
var _vozes: Array[AudioStreamPlayer] = []
var _vez := 0
var _ciclos := {}                 ## nome -> AudioStreamPlayer
var _alvo := {"ambiente": 0.0, "refrega": 0.0, "gritaria": 0.0, "marcha": 0.0, "cascos": 0.0}
var _agora := {"ambiente": 0.0, "refrega": 0.0, "gritaria": 0.0, "marcha": 0.0, "cascos": 0.0}
var _prox := 0.0
var _cena: Array = []             ## os ciclos da cena curta que está aberta (vazio: não há)
var na_cena := false
var _versao := {}
var _ultimo := {}                 ## nome -> quando tocou pela última vez (para não repetir em catadupa)
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	Opcoes.ler()
	_rng.randomize()
	for q: String in CENAS:
		_alvo[q] = 0.0
		_agora[q] = 0.0
	var ciclos := CICLOS + CENAS
	var todos := ciclos + SOLTOS
	for v: String in VARIOS:
		for k in int(VARIOS[v]):
			todos.append("%s_%d" % [v, k + 1])
	for nome: String in todos:
		var caminho := "res://sons/%s.wav" % nome
		if not ResourceLoader.exists(caminho):
			continue
		var s: AudioStream = load(caminho)
		if nome in ciclos and s is AudioStreamWAV:
			var w := s as AudioStreamWAV
			w.loop_mode = AudioStreamWAV.LOOP_FORWARD
			w.loop_begin = 0
			w.loop_end = int(w.get_length() * w.mix_rate)
		_sons[nome] = s
	for i in 20:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_vozes.append(p)
	for nome: String in ciclos:
		var c := AudioStreamPlayer.new()
		add_child(c)
		_ciclos[nome] = c
		if _sons.has(nome):
			c.stream = _sons[nome]
			c.volume_db = -80.0
			c.play()


## Abre ou muda o ar de uma cena curta. Enquanto houver cena, o mapa e a batalha calam-se.
func cena(ciclos: Array) -> void:
	na_cena = true
	_cena = ciclos
	for q: String in CENAS:
		_alvo[q] = 1.0 if q in ciclos else 0.0


func fim_da_cena() -> void:
	na_cena = false
	cena_calada()


func cena_calada() -> void:
	_cena = []
	for q: String in CENAS:
		_alvo[q] = 0.0


## Toca um som uma vez. "vol" de 0 a 1; "tom" muda a altura (1 = como está).
func tocar(nome: String, vol: float = 1.0, tom: float = 1.0) -> void:
	if VARIOS.has(nome):
		var k := _rng.randi_range(1, int(VARIOS[nome]) - 1)          # nunca a mesma versão duas vezes seguidas
		if k >= int(_versao.get(nome, 99)):
			k += 1
		_versao[nome] = k
		nome = "%s_%d" % [nome, k]
	if mudo or not _sons.has(nome) or vol <= 0.01:
		return
	var p := _vozes[_vez]
	for i in _vozes.size():
		var q := _vozes[(_vez + i) % _vozes.size()]
		if not q.playing:
			p = q
			break
	_vez = (_vez + 1) % _vozes.size()
	p.stream = _sons[nome]
	p.volume_db = linear_to_db(clampf(vol * Opcoes.vol_geral * Opcoes.vol_efeitos, 0.0001, 1.0))
	p.pitch_scale = tom
	p.play()


## Toca um som que acontece num sítio do campo: mais baixo se estiver fora do ecrã ou visto de longe.
func tocar_em(nome: String, wx: float, wy: float, vol: float = 1.0) -> void:
	if campo == null or campo.b == null or na_cena:
		return
	var agora := Time.get_ticks_msec() / 1000.0
	if agora - float(_ultimo.get(nome, -9.0)) < 0.18:
		return
	_ultimo[nome] = agora
	var v := vol * campo.ouvir(wx, wy) * (0.4 if campo.montra else 1.0)
	tocar(nome, v, _rng.randf_range(0.92, 1.08))


## Um golpe que se vê: o som sai no instante em que a arma chega. Nunca mais de uns quinze por segundo.
var _prox_golpe := 0.0
func golpe(nome: String, wx: float, wy: float, vol: float) -> void:
	var agora := Time.get_ticks_msec() / 1000.0
	if agora < _prox_golpe or campo == null or na_cena:
		return
	_prox_golpe = agora + _rng.randf_range(0.045, 0.1)
	var v := vol * campo.ouvir(wx, wy) * (0.4 if campo.montra else 1.0) * _rng.randf_range(0.6, 1.0)
	tocar(nome, v, _rng.randf_range(0.88, 1.12))
	if nome != "tomba" and _rng.randf() < 0.45:
		tocar("silvo", v * 0.55, _rng.randf_range(0.8, 1.2))
	if nome == "carne" and _rng.randf() < 0.3:
		tocar("grito", v * 0.8, _rng.randf_range(0.85, 1.15))


func alternar_mudo() -> void:
	mudo = not mudo
	if mudo:
		for v in _vozes:
			v.stop()


func _process(delta: float) -> void:
	_prox -= delta
	if _prox <= 0.0:
		_prox = 0.1
		_escutar()
	for nome: String in _alvo:
		if float(_alvo[nome]) <= 0.0 and float(_agora[nome]) < 0.0005:
			continue
		var a := lerpf(float(_agora[nome]), 0.0 if mudo else float(_alvo[nome]), 1.0 - exp(-4.0 * delta))
		_agora[nome] = a
		var c: AudioStreamPlayer = _ciclos[nome]
		var canal := Opcoes.vol_ambiente if nome == "ambiente" or nome.begins_with("c_") else Opcoes.vol_efeitos
		c.volume_db = linear_to_db(clampf(a * Opcoes.vol_geral * canal, 0.0001, 1.0))


## Dez vezes por segundo: quanta luta, marcha e galope há à vista, e que golpes soltos se ouvem.
func _escutar() -> void:
	_alvo["ambiente"] = 0.0 if na_cena else 0.7
	if na_cena or campo == null or campo.b == null or not campo.visible:
		_alvo["refrega"] = 0.0
		_alvo["gritaria"] = 0.0
		_alvo["marcha"] = 0.0
		_alvo["cascos"] = 0.0
		return
	var b := campo.b
	var parado := campo.pausa or not b.comecou
	var fundo := 0.4 if campo.montra else 1.0
	var luta := 0.0
	var marcha := 0.0
	var cascos := 0.0
	for u in b.unidades:
		if u.estado == Unidade.FORA:
			continue
		var perto := campo.ouvir(u.x, u.y)
		var peso := perto * clampf(u.homens / 90.0, 0.2, 1.2)
		if u.em_combate:
			luta += peso
		if u.vel > 4.0:
			if u.tipo.cavalaria:
				cascos += peso * clampf(u.vel / 50.0, 0.3, 1.0) * 2.2
			else:
				marcha += peso
	_alvo["refrega"] = 0.0 if parado else clampf(luta * 0.2, 0.0, 0.85) * fundo
	_alvo["gritaria"] = 0.0 if parado else clampf(luta * 0.16, 0.0, 0.7) * fundo
	_alvo["marcha"] = 0.0 if parado else clampf(marcha * 0.11, 0.0, 0.5) * fundo
	_alvo["cascos"] = 0.0 if parado else clampf(cascos * 0.22, 0.0, 0.7) * fundo
	# salvas de flechas acabadas de sair
	for v: Dictionary in b.salvas:
		if not v.has("ouvida"):
			v["ouvida"] = true
			tocar_em("salva", float(v["sx"]), float(v["sy"]), 0.6)
