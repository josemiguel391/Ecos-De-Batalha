class_name Hoste
extends RefCounted
## Um exército no mapa: onde está, para onde vai e que tropas leva.
##
## Cada tropa é {"tipo", "nome", "homens", "max"}: "max" é o tamanho cheio da unidade (para recrutar até lá).

var id := 0
var lado := 0
var nome := ""
var x := 0.0
var y := 0.0
var unidades: Array[Dictionary] = []
var caminho := PackedVector2Array()     ## pontos que ainda faltam percorrer
var alvo_hoste := -1                    ## a perseguir outra hoste (id), ou -1
var destino_pov := -1                   ## a caminho de uma povoação (índice), ou -1
var em_pov := -1                        ## parada dentro de uma povoação (índice), ou -1
var dir := 0.0                          ## para onde está virada (radianos)
var a_andar := false
var descanso := 0.0                     ## horas em que ainda não pode lutar (depois de perder ou recuar)
var ia_estado := ""                     ## só para as hostes do computador: "guarda", "saque", "caca", "fuga", "volta"
var ia_alvo := -1                       ## povoação ou hoste em que a IA está a pensar
var ia_espera := 0.0                    ## horas que fica parada antes de repensar
var vitorias := 0
var a_vista := true                     ## a tua gente está a vê-la agora (as tuas estão sempre)
var classe := "hoste"                   ## "bando" (tu), "hoste", "salteadores", "caravana", "mercante" ou "frota" (piratas)
var navios: Array[Dictionary] = []      ## {"tipo", "casco", "nome"}: seguem a hoste ao largo e embarcam-na em qualquer praia
var no_mar := false
var ouro := 0:                          ## o que leva na arca (fica para quem a vencer)
	set(v):
		if classe == "bando" and lado == 0:
			Contas.mexeu(v - ouro)
		ouro = v
var carga := {}                         ## mercadorias: nome -> quantidade
var comboio := {}                       ## o que a companhia leva atrás: {"cavalos", "mulas", "bombardas"}
var rota := -1                          ## caravanas e navios: que rota fazem
var passo_rota := 0
var casa := Vector2.ZERO                ## salteadores e piratas: à volta de onde andam
var visto := Vector2(-1, -1)            ## onde foi vista pela última vez
var visto_h := -999.0                   ## a que horas
var visto_n := 0                        ## quantos homens parecia ter

const GUARDAR := ["id", "lado", "nome", "x", "y", "unidades", "caminho", "alvo_hoste", "destino_pov", "em_pov", "dir",
	"a_andar", "descanso", "ia_estado", "ia_alvo", "ia_espera", "vitorias", "a_vista", "visto", "visto_h", "visto_n",
	"classe", "navios", "no_mar", "ouro", "carga", "comboio", "rota", "passo_rota", "casa"]


func para_dic() -> Dictionary:
	var d := {}
	for k: String in GUARDAR:
		d[k] = get(k)
	return d


static func de_dic(d: Dictionary) -> Hoste:
	var h := Hoste.new()
	for k: String in GUARDAR:
		if k == "unidades":
			for u: Dictionary in d["unidades"]:
				h.unidades.append(u)
		elif k == "navios":
			for n: Dictionary in d.get("navios", []):
				h.navios.append(n)
		elif d.has(k):
			h.set(k, d[k])
	return h


func homens() -> int:
	var n := 0
	for u in unidades:
		n += int(u["homens"])
	return n


func homens_max() -> int:
	var n := 0
	for u in unidades:
		n += int(u["max"])
	return n


## Uma conta simples de quão perigosa é a hoste (homens pesados pelo valor de cada tropa).
func forca() -> float:
	var f := 0.0
	for u in unidades:
		f += float(u["homens"]) * float(PESO.get(u["tipo"], 1.0))
	return f


const PESO := {"machados": 1.5, "falange": 1.25, "carros": 2.1, "retentores": 1.6, "besteiros": 1.05, "corsarios": 1.1, "arqcav": 1.5, "lanceiros": 1.0, "pesada": 1.45, "levas": 0.6, "arqueiros": 0.85, "cavalaria": 1.8, "general": 2.2,
	"golem": 4.2, "troll": 4.2, "minotauro": 4.2, "escorpiao": 4.2, "leao": 4.2, "grifo": 4.4, "canhao": 5.0, "magos": 6.0, "lobo": 5.0, "cogumelo": 4.0}


## Quantos homens cabem nos navios, e quanta carga leva a hoste (a pé, cada homem carrega pouco).
func lugares() -> int:
	var n := 0
	for v in navios:
		n += int(Navios.TABELA[v["tipo"]]["homens"])
	return n


func porao() -> int:
	var n := 20 + homens() * 2 + int(comboio.get("mulas", 0)) * MULA
	for v in navios:
		n += int(Navios.TABELA[v["tipo"]]["carga"])
	return n


func carregado() -> int:
	var n := 0
	for k: String in carga:
		n += int(carga[k])
	return n


func vel_mar() -> float:
	var v := 200.0
	for n in navios:
		v = minf(v, float(Navios.TABELA[n["tipo"]]["passo"]))
	return v if v < 200.0 else 90.0


const MULA := 30                        ## quanto carrega uma mula


## Passos por hora no mapa. A companhia vai ao ritmo de quem anda pior: cavalos ajudam, carga e bombardas atrasam.
func velocidade() -> float:
	var v := 60.0
	for p: Array in passada():
		v *= 1.0 + float(p[1])
	return v


## De que é feita a velocidade: [porquê, quanto muda (-0,2 = menos um quinto)].
func passada() -> Array:
	var out := []
	var lenta := 99.0
	var a_pe := 0
	for u in unidades:
		if int(u["homens"]) <= 0:
			continue
		var t := Tipos.de(String(u["tipo"]))
		lenta = minf(lenta, t.passo)
		if not t.cavalaria:
			a_pe += int(u["homens"])
	if lenta > 90.0:
		return out
	# lanceiros (15) andam 60 passos por hora; cavalaria (30) quase o dobro
	var base := pow(lenta / 15.0, 0.7) - 1.0
	if absf(base) > 0.01:
		out.append(["Todos a cavalo" if a_pe == 0 else ("Tropa ligeira" if base > 0.0 else "Tropa pesada"), base])
	var cav := int(comboio.get("cavalos", 0))
	if cav > 0 and a_pe > 0:
		out.append(["Cavalos para quem vai a pé", 0.45 * minf(1.0, float(cav) / a_pe)])
	var cheio := float(carregado()) / maxf(1.0, porao())
	if cheio > 0.4:
		out.append(["Carga", -0.35 * clampf((cheio - 0.4) / 0.6, 0.0, 1.0)])
	var mu := int(comboio.get("mulas", 0))
	if mu > 0:
		out.append(["Mulas", -minf(0.3, 0.06 + 0.02 * mu)])
	var bo := int(comboio.get("bombardas", 0))
	if bo > 0:
		out.append(["Bombardas", -minf(0.6, 0.32 + 0.09 * bo)])
	if homens() > 150:
		out.append(["Muita gente na estrada", -minf(0.25, (homens() - 150) * 0.0006)])
	return out


## Que tropa domina a hoste (para escolher os bonecos que a mostram no mapa).
func tipos_por_homens() -> Array[String]:
	var conta := {}
	for u in unidades:
		if int(u["homens"]) > 0:
			conta[u["tipo"]] = int(conta.get(u["tipo"], 0)) + int(u["homens"]) * (3 if u["tipo"] == "general" else 1)
	var tipos: Array[String] = []
	for k: String in conta:
		tipos.append(k)
	tipos.sort_custom(func(a: String, b: String) -> bool: return int(conta[a]) > int(conta[b]))
	return tipos


func viva() -> bool:
	return homens() > 0
