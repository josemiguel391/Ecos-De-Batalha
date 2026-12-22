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
var visto := Vector2(-1, -1)            ## onde foi vista pela última vez
var visto_h := -999.0                   ## a que horas
var visto_n := 0                        ## quantos homens parecia ter

const GUARDAR := ["id", "lado", "nome", "x", "y", "unidades", "caminho", "alvo_hoste", "destino_pov", "em_pov", "dir",
	"a_andar", "descanso", "ia_estado", "ia_alvo", "ia_espera", "vitorias", "a_vista", "visto", "visto_h", "visto_n"]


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


const PESO := {"lanceiros": 1.0, "pesada": 1.45, "levas": 0.6, "arqueiros": 0.85, "cavalaria": 1.8, "general": 2.2}


## Passos por hora no mapa: vai ao ritmo da tropa mais lenta.
func velocidade() -> float:
	var lenta := 99.0
	for u in unidades:
		if int(u["homens"]) <= 0:
			continue
		var t := Tipos.de(String(u["tipo"]))
		lenta = minf(lenta, t.passo)
	if lenta > 90.0:
		return 60.0
	# lanceiros (15) andam 60 passos por hora; cavalaria (30) quase o dobro
	return 60.0 * pow(lenta / 15.0, 0.7)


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
