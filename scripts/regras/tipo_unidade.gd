class_name TipoUnidade
extends RefCounted
## As características de um tipo de tropa. Os valores vêm da tabela em tipos.gd.

var chave := ""
var nome := ""
var papel := "linha"         ## "linha", "tiro", "cav" ou "general"
var cavalaria := false
var homens := 96
var por_figura := 2.0        ## quantos homens representa cada boneco desenhado
var fileiras := 3            ## filas de bonecos em profundidade
var esp_x := 9.0             ## espaço entre bonecos, de lado
var esp_y := 9.0             ## espaço entre bonecos, em profundidade
var passo := 16.0            ## velocidade a marchar
var corrida := 26.0          ## velocidade a correr ou a carregar
var viragem := 1.5           ## radianos por segundo
var ataque := 10.0
var defesa := 14.0
var armadura := 0.35         ## 0 = nenhuma, 1 = total
var carga := 5.0             ## força do impacto ao carregar
var anti_cav := 1.0          ## multiplica o ataque contra cavalaria que venha de frente
var trava_cargas := false    ## de frente, trava cargas de cavalaria
var moral := 70.0
var disciplina := 0.65       ## 0 a 1: resiste a abalos, vira-se depressa, volta a formar
var firmeza := 1.0           ## quanto cada baixa pesa na moral (menos é melhor)
var parede := false          ## sabe formar parede de escudos
var quadrado := false        ## sabe formar em quadrado
var cunha := false           ## sabe formar em cunha (cavalaria)
var impetuoso := false       ## persegue quem foge sem esperar ordens
var alcance := 0.0           ## 0 = não atira
var flechas := 0             ## salvas que traz
var perfura := 0.0           ## quanto do tiro passa pela armadura (bestas)
var recarga := 0.0           ## segundos entre salvas
var aura := 0.0              ## raio da presença do general
var colosso := false          ## uma criatura, um canhão ou os magos (ver colossos.gd): um corpo só, os "homens" são a vida
var descricao := ""
