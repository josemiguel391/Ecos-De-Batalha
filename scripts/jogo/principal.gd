class_name Jogo
extends Node
## O fio que liga tudo: menu → instruções → batalha → resultado, e a crónica das batalhas passadas.
##
## O Campo (scripts/jogo/campo.gd) mostra e faz andar a batalha; a Interface (interface.gd) são os painéis.
## Aqui só se decide em que ecrã estamos e guarda-se a crónica no disco.

const FICHEIRO := "user://cronica.json"
const CAMPANHA := "user://campanha.save"

@onready var campo: Campo = $Campo
@onready var interface: Interface = $Interface

var musica: Musica                ## a banda sonora (scripts/jogo/musica.gd)
var som: Som                      ## os sons (scripts/jogo/som.gd)
var mapa: Mapa                    ## o mapa do mundo (scripts/jogo/mapa.gd)
var mundo: Mundo                  ## a campanha em curso, ou null
var naval: CampoNaval             ## as batalhas no mar (scripts/jogo/campo_naval.gd)
var em_campanha := false          ## a batalha que está a decorrer nasceu no mapa

var cronica: Array = []           ## as últimas batalhas (ver _guardar_resultado)
var cen_i := 0                    ## campo escolhido no menu
var dif_i := 1                    ## dificuldade escolhida (0 Escudeiro, 1 Capitão, 2 Marechal)
var estado := "menu"              ## "menu", "instrucoes", "batalha", "fim" ou "mapa"
var _rng := RandomNumberGenerator.new()
var conto: Conto                  ## as cenas curtas (scripts/jogo/conto.gd)
var _fotos: Fotos                 ## só para quem desenvolve (ver scripts/testes/fotos.gd)


func _ready() -> void:
	var li := OS.get_cmdline_user_args().find("--lingua")
	if li >= 0 and li + 1 < OS.get_cmdline_user_args().size():
		Lingua.ler()
		Lingua.atual = OS.get_cmdline_user_args()[li + 1]
	get_window().title = Lingua.t("Ecos de Batalha")
	_rng.randomize()
	Tema.preparar()
	Figuras.preparar()
	_ler_cronica()
	if not OS.get_cmdline_user_args().has("--fotos"):
		mundo = _ler_campanha()
	if cronica.is_empty():
		dif_i = 0                 # primeira vez: começa-se pela dificuldade de aprender
	else:
		var ultima: Variant = cronica[cronica.size() - 1]
		if ultima is Dictionary:
			for d: Dictionary in Cenarios.DIFICULDADES:
				if String(d["nome"]) == String((ultima as Dictionary).get("dif", "")):
					dif_i = int(d["id"])
	musica = Musica.new()
	musica.jogo = self
	add_child(musica)
	som = Som.new()
	som.campo = campo
	add_child(som)
	mapa = Mapa.new()
	add_child(mapa)
	move_child(mapa, campo.get_index() + 1)
	_mostrar_mapa(false)
	mapa.governar.connect(func(i: int) -> void: interface.painel_mapa.cidade.abrir(i, true))
	mapa.aviso.connect(func(t: String, _l: int) -> void: interface._avisar(t))
	campo.som.connect(som.tocar_em)
	campo.golpe_dado.connect(som.golpe)
	interface.ligar(self, campo)
	naval = CampoNaval.new()
	add_child(naval)
	move_child(naval, mapa.get_index() + 1)
	naval.fazer(self)
	campo.batalha_acabou.connect(_ao_acabar)
	conto = Conto.new(self)
	add_child(conto)
	var args := OS.get_cmdline_user_args()
	var i := args.find("--fotos")
	if i >= 0 and i + 1 < args.size():
		var roteiro := "tudo"
		var j := args.find("--roteiro")
		if j >= 0 and j + 1 < args.size():
			roteiro = args[j + 1]
		_fotos = Fotos.new()
		_fotos.correr(self, args[i + 1], roteiro)
		return
	voltar_ao_menu()


func _unhandled_input(ev: InputEvent) -> void:
	if not (ev is InputEventKey) or not ev.pressed or ev.echo:
		return
	var tecla := (ev as InputEventKey).keycode
	if tecla == KEY_F11:
		var w := get_window()
		w.mode = Window.MODE_MAXIMIZED if w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
	elif tecla == KEY_M:
		som.alternar_mudo()
		musica.mudo = som.mudo


func cenario() -> Dictionary:
	return Cenarios.LISTA[cen_i]


# ---------- ecrãs ----------

func voltar_ao_menu() -> void:
	if mundo != null:
		_castigo_de_sair()
		guardar_campanha()
	estado = "menu"
	em_campanha = false
	_mostrar_mapa(false)
	_montra()
	interface.mostrar_menu()


## A batalha que passa atrás do menu: o computador joga pelos dois lados.
func _montra() -> void:
	var c := cenario()
	campo.preparar(c, {"dificuldade": 1, "semente": _rng.randi() % 1000000, "ia_jogador": c["ia_montra"], "ecos": ecos_do_campo(c["id"])}, true)
	campo.comecar()


func escolher_campo(i: int) -> void:
	if i != cen_i:
		cen_i = i
		_montra()
	interface.mostrar_menu()


func escolher_dificuldade(i: int) -> void:
	dif_i = i
	interface.mostrar_menu()


## Monta a batalha a sério e mostra o que há a saber antes de começar.
func ver_instrucoes() -> void:
	estado = "instrucoes"
	_nova_batalha()
	interface.mostrar_instrucoes()


func fechar_instrucoes() -> void:
	estado = "batalha"
	interface.mostrar_batalha(false)
	if not bool(campo.b.dif["ordens_em_pausa"]):
		campo.comecar()


## Recomeçar, ou lutar outra vez no mesmo campo, sem passar pelas instruções.
func comecar_batalha() -> void:
	if em_campanha:
		return
	estado = "batalha"
	_nova_batalha()
	interface.mostrar_batalha(true)
	if not bool(campo.b.dif["ordens_em_pausa"]):
		campo.comecar()


func _nova_batalha() -> void:
	var c := cenario()
	campo.preparar(c, {"dificuldade": dif_i, "semente": _rng.randi() % 1000000, "ecos": ecos_do_campo(c["id"])}, false)


func _ao_acabar(vencedor: int) -> void:
	if em_campanha and estado == "batalha":
		estado = "fim"
		som.tocar("vitoria" if vencedor == 0 else "derrota", 0.9)
		var d := _guardar_resultado(vencedor)
		d["campanha"] = true
		d["eco"] = ""
		var antes := mundo.vets.size()
		_resultado_no_mundo(vencedor)
		d["vets"] = _os_que_tem_nome(antes)
		interface.mostrar_fim(d)
		return
	if campo.montra:
		# a batalha do menu recomeça sozinha
		await get_tree().create_timer(5.0).timeout
		if estado == "menu" and campo.montra and campo.b.acabou:
			_montra()
		return
	if estado != "batalha":
		return
	estado = "fim"
	som.tocar("vitoria" if vencedor == 0 else "derrota", 0.9)
	interface.mostrar_fim(_guardar_resultado(vencedor))


# ---------- campanha: o mapa do mundo ----------

func comecar_campanha(quem: Dictionary = {}) -> void:
	mundo = Mundo.criar(_rng.randi() % 1000000, dif_i, quem)
	ir_para_mapa()


## Escreve a campanha no disco. É chamado sozinho: de vez em quando, antes e depois das batalhas e ao sair.
func guardar_campanha() -> bool:
	if mundo == null or _fotos != null:
		return false
	# primeiro para um ficheiro ao lado: se a luz for abaixo a meio, a campanha antiga continua inteira
	var f := FileAccess.open(CAMPANHA + ".novo", FileAccess.WRITE)
	if f == null:
		return false
	f.store_var(mundo.para_dic())
	var bem := f.get_error() == OK
	f.close()
	if bem:
		bem = DirAccess.rename_absolute(CAMPANHA + ".novo", CAMPANHA) == OK
	_desde_guardar = 0.0
	return bem


## A campanha acabou mesmo: já não há nada para continuar.
func apagar_campanha() -> void:
	mundo = null
	if FileAccess.file_exists(CAMPANHA):
		DirAccess.remove_absolute(CAMPANHA)


func _ler_campanha() -> Mundo:
	if not FileAccess.file_exists(CAMPANHA):
		return null
	var f := FileAccess.open(CAMPANHA, FileAccess.READ)
	if f == null:
		return null
	var d: Variant = f.get_var()
	return Mundo.de_dic(d) if d is Dictionary else null


## Em Marechal não vale sair a meio de uma batalha para a repetir: conta como uma retirada à pressa.
func _castigo_de_sair() -> void:
	if mundo.em_batalha:
		mundo.em_batalha = false
		if not mundo.encontro.is_empty():
			mundo.recuar(true)


var _desde_guardar := 0.0


func _process(delta: float) -> void:
	if estado == "mapa":
		_ver_conto()
		_desde_guardar += delta
		if _desde_guardar > 25.0:
			guardar_campanha()


func _notification(o_que: int) -> void:
	if o_que == NOTIFICATION_WM_CLOSE_REQUEST and estado == "mapa":
		guardar_campanha()


func continuar_campanha() -> void:
	if mundo == null:
		comecar_campanha()
	else:
		ir_para_mapa()


## A história de uma criatura, para ver quando se quiser.
func abrir_conto(id: String) -> void:
	conto.abrir(id)


## Uma cena à espera de ser contada? Só quando não há batalha nem janela de batalha à frente.
func _ver_conto() -> void:
	if mundo == null or conto.aberto() or not mundo.gloria.has("conto") or not mundo.encontro.is_empty():
		return
	var c: Dictionary = mundo.gloria["conto"]
	mundo.gloria.erase("conto")
	conto.abrir(String(c["id"]), func() -> void: interface.painel_mapa.boas_vindas(), c.get("dados", {}))


func ir_para_mapa() -> void:
	estado = "mapa"
	em_campanha = false
	_castigo_de_sair()
	guardar_campanha()
	_mostrar_mapa(true)
	Figuras.vestir_companhia(Brasao.de(mundo))
	mapa.preparar(mundo)
	interface.mostrar_mapa()
	if _fotos == null:
		interface.painel_mapa.boas_vindas()


## Mostra o mapa e esconde (e para) o campo de batalha, ou o contrário.
func _mostrar_mapa(sim: bool) -> void:
	if naval != null:
		naval.mostrar(false)
	mapa.visible = sim
	mapa.ativo = sim
	mapa.process_mode = Node.PROCESS_MODE_INHERIT if sim else Node.PROCESS_MODE_DISABLED
	campo.visible = not sim
	campo.process_mode = Node.PROCESS_MODE_DISABLED if sim else Node.PROCESS_MODE_INHERIT


## O encontro no mapa vira batalha: monta o campo a partir do sítio e das duas hostes.
func batalha_do_mapa() -> void:
	var eu := mundo.hoste(int(mundo.encontro["a"]))
	var eles := mundo.hoste(int(mundo.encontro["b"]))
	mundo.encontro["n"] = [eu.homens(), eles.homens()]
	var semente := _rng.randi() % 1000000
	if mundo.encontro.get("mar", false):
		_batalha_no_mar(eu, eles, semente)
		return
	var c := Cenarios.de_encontro(mundo, eu, eles, int(mundo.encontro["quem"]), semente)
	_mostrar_mapa(false)
	em_campanha = true
	mundo.em_batalha = mundo.dif == 2
	guardar_campanha()
	estado = "batalha"
	c["brasao"] = Brasao.de(mundo)
	campo.preparar(c, {"dificuldade": mundo.dif, "semente": semente}, false)
	interface.mostrar_batalha(true)
	if not bool(campo.b.dif["ordens_em_pausa"]):
		campo.comecar()


## Dois lados no mar: a batalha é entre navios.
func _batalha_no_mar(eu: Hoste, eles: Hoste, semente: int) -> void:
	_mostrar_mapa(false)
	campo.visible = false
	campo.process_mode = Node.PROCESS_MODE_DISABLED
	interface.painel_mapa.esconder()
	em_campanha = true
	estado = "mar"
	mundo.em_batalha = mundo.dif == 2
	guardar_campanha()
	var bn := BatalhaNaval.de_encontro(mundo, eu, eles, semente)
	naval.preparar(bn, [0, eles.lado], func() -> void:
		var vets_antes := Veteranos.contar(mundo)
		bn.aplicar(eu, eles)
		Veteranos.sem_ver(mundo, vets_antes, Lingua.t("Batalha no mar"))
		mundo.em_batalha = false
		mundo.depois_da_batalha(bn.vencedor)
		guardar_campanha()
		ir_para_mapa())


## Passa para as hostes do mapa os homens que sobraram da batalha.
func _resultado_no_mundo(vencedor: int) -> void:
	var b := campo.b
	var hostes := [mundo.hoste(int(mundo.encontro["a"])), mundo.hoste(int(mundo.encontro["b"]))]
	var exs: Array = campo.cen["exercitos"]
	var k := 0
	for lado in 2:
		var h: Hoste = hostes[lado]
		for spec: Dictionary in exs[lado]:
			var u := b.unidades[k]
			k += 1
			if h == null:
				continue
			var resta := u.homens
			if u.estado == Unidade.FUGA:
				resta = roundi(u.homens * 0.75)          # quem foge ainda volta, quase todos
			elif u.estado == Unidade.FORA:
				resta = 0 if u.destruida else roundi(u.homens * 0.6)
			h.unidades[int(spec["ref"])]["homens"] = maxi(0, resta)
	mundo.gloria["estandartes"] = int(mundo.gloria.get("estandartes", 0)) + int(b.estandartes[0])
	mundo.em_batalha = false
	if not b.fera.is_empty():
		mundo.encontro["dragao"] = float(b.fera["vida"])
	var contra := Lingua.t((hostes[1] as Hoste).nome) if hostes[1] != null else ""
	Veteranos.depois(mundo, b, vencedor == 0, contra)
	mundo.depois_da_batalha(vencedor)
	guardar_campanha()


## O que aconteceu hoje a quem tem nome, para a folha do resultado: [ficha, frase, mau].
func _os_que_tem_nome(antes: int) -> Array:
	var out := []
	for u in campo.b.unidades:
		for q: Dictionary in u.vets:
			var v := Veteranos.de(mundo, int(q["id"]))
			if not v.is_empty():
				out.append([v, Lingua.t({"morto": "não voltou", "ferido": "ferido"}.get(q["caiu"], "inteiro")), q["caiu"] != ""])
	for k in range(antes, mundo.vets.size()):
		out.append([mundo.vets[k], Lingua.t("fez-se notar"), false])
	return out


func voltar_ao_mapa() -> void:
	ir_para_mapa()


# ---------- resultado e crónica ----------

## O eco que a última batalha neste campo lá deixou (ou nada).
func ecos_do_campo(id: String) -> Array:
	for k in range(cronica.size() - 1, -1, -1):
		var r: Variant = cronica[k]
		if r is Dictionary and String((r as Dictionary).get("id", "")) == id and (r as Dictionary).get("eco", null) is Dictionary:
			return [(r as Dictionary)["eco"]]
	return []


## Faz as contas do fim, decide que eco fica no campo e escreve tudo na crónica.
func _guardar_resultado(vencedor: int) -> Dictionary:
	var b := campo.b
	var c := campo.cen
	var ganhou := vencedor == 0
	var perdas_a: int = b.perdas[0]
	var perdas_b: int = b.perdas[1]
	var pirrica := ganhou and float(perdas_a) / maxf(1.0, b.homens_inicio[0]) >= 0.4
	var general_deles_morto := b.generais[1] != null and not b.generais[1].general_vivo
	var meu_general_morto := b.generais[0] != null and not b.generais[0].general_vivo
	var duracao := _tempo(b.t_fim)

	var texto := ""
	if ganhou:
		texto = Lingua.t("O inimigo quebrou ao fim de %s.") % duracao
		if pirrica:
			texto += Lingua.t(" Ganhaste o campo, mas ficou lá quase metade dos teus.")
		if general_deles_morto:
			texto += Lingua.t(" O chefe deles não saiu de lá vivo.")
	else:
		texto = Lingua.t("A tua hoste debandou ao fim de %s.") % duracao
		if meu_general_morto:
			texto += Lingua.t(" O teu general ficou no campo.")

	var quebraram := [0, 0]
	var total := [0, 0]
	var unidades := []
	for u in b.unidades:
		total[u.lado] += 1
		if u.quebrou or u.estado != Unidade.OK:
			quebraram[u.lado] += 1
		if u.lado == 0:
			if u.estado == Unidade.FORA:
				unidades.append([u.nome, Lingua.t("destruídos") if u.destruida else Lingua.t("fugiram"), true])
			elif u.estado == Unidade.FUGA:
				unidades.append([u.nome, Lingua.t("em fuga"), true])
			else:
				unidades.append([u.nome, Lingua.t("%d de %d") % [u.homens, u.homens_max], false])

	# o eco: fica onde a hoste vencida quebrou, a favor de quem ganhou
	var eco: Variant = null
	var x := b.fim_x
	var y := b.fim_y
	for e in b.terreno.ecos:
		if not e["cronica"] and Vector2(x, y).distance_to(Vector2(e["x"], e["y"])) < float(e["r"]) + 70.0:
			x += 190.0 if x < b.larg / 2.0 else -190.0
	# só as vitórias de que se há de falar deixam eco: contra muito mais gente, e sem ficar lá metade dos nossos
	var forcas := [0.0, 0.0]
	for ub in b.unidades:
		forcas[ub.lado] += ub.homens_max * float(Hoste.PESO.get(ub.tipo.chave, 1.0))
	var lenda: bool = ganhou and forcas[1] >= forcas[0] * 1.2 and not pirrica
	if lenda and b.terreno.agua(x, y) == 0:
		var nome := Lingua.t("Onde Cedemos")
		var desc := Lingua.t("Quem se lembra é o inimigo: são as tropas deles que aguentam mais nesse sítio.")
		if ganhou:
			nome = Lingua.t("Onde Eles Quebraram")
			if general_deles_morto:
				nome = Lingua.t("Onde Caiu o Chefe Deles")
			elif pirrica:
				nome = Lingua.t("Campo do Sangue Caro")
			desc = Lingua.t("As tuas tropas lembram-se de ter vencido ali e quebram mais devagar nesse sítio.")
		eco = {"x": roundf(x), "y": roundf(y), "r": 86.0, "tipo": "bom", "lado": 0 if ganhou else 1, "nome": nome, "desc": desc}

	cronica.append({"id": c["id"], "nome": c["nome"], "dif": b.dif["nome"], "vitoria": ganhou, "duracao": b.t_fim,
		"perdas_a": perdas_a, "perdas_b": perdas_b, "eco": eco})
	if cronica.size() > 12:
		cronica = cronica.slice(cronica.size() - 12)
	_escrever_cronica()

	var texto_eco := ""
	if eco != null:
		texto_eco = Lingua.t("Este campo ganhou um eco: «%s». %s Conta da próxima vez que aqui lutares.") % [String(eco["nome"]), String(eco["desc"])]
	return {
		"vitoria": ganhou,
		"campo": "%s · %s" % [Lingua.t(String(c["nome"])), Lingua.t(String(b.dif["nome"]))],
		"titulo": (Lingua.t("Vitória pírrica") if pirrica else Lingua.t("Vitória")) if ganhou else Lingua.t("Derrota"),
		"texto": texto,
		"contas": [
			["", Lingua.t(String(c["lados"][0]["nome"])), Lingua.t(String(c["lados"][1]["nome"])), true],
			[Lingua.t("Homens no início"), str(b.homens_inicio[0]), str(b.homens_inicio[1]), false],
			[Lingua.t("Mortos e perdidos"), str(perdas_a), str(perdas_b), false],
			[Lingua.t("Unidades que quebraram"), Lingua.t("%d de %d") % [quebraram[0], total[0]], Lingua.t("%d de %d") % [quebraram[1], total[1]], false],
		],
		"unidades": unidades,
		"eco": texto_eco,
	}


static func _tempo(s: float) -> String:
	var t := int(s)
	@warning_ignore("integer_division")
	return "%d:%02d" % [t / 60, t % 60]


func _ler_cronica() -> void:
	cronica = []
	if not FileAccess.file_exists(FICHEIRO):
		return
	var f := FileAccess.open(FICHEIRO, FileAccess.READ)
	if f == null:
		return
	var dados: Variant = JSON.parse_string(f.get_as_text())
	if dados is Array:
		cronica = dados


func _escrever_cronica() -> void:
	var f := FileAccess.open(FICHEIRO, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(cronica, "  "))
