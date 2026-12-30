class_name Unidade
extends RefCounted
## O estado de uma unidade no campo. As regras estão em batalha.gd; isto é só o que ela é e como está.

const OK := 0     ## a combater
const FUGA := 1   ## quebrou e foge
const FORA := 2   ## destruída ou saiu do campo

# formações
const LINHA := 0
const PAREDE := 1     ## parede de escudos: aguenta flechas e a frente, anda devagar
const QUADRADO := 2   ## não tem flancos nem retaguarda e trava cavalos, mas quase não anda e bate pouco
const CUNHA := 3      ## cavalaria: carga mais forte, pior a aguentar depois

# posturas
const NORMAL := 0
const DEFENSIVA := 1  ## guarda o sítio: reage mais depressa e defende melhor, bate um pouco menos
const AGRESSIVA := 2  ## vai sozinha ao inimigo que estiver perto: bate mais, defende pior

var id := 0
var lado := 0                 ## 0 = jogador, 1 = inimigo
var tipo: TipoUnidade
var nome := ""
var x := 0.0
var y := 0.0
var dir := 0.0                ## para onde está virada, em radianos
var dir_espera := 0.0         ## para onde se vira quando não tem mais nada que fazer
var homens := 0
var homens_max := 0
var moral := 0.0
var moral_base := 0.0
var folego := 100.0
var lado_muro := 0             ## num assalto: 1 = fora das muralhas, -1 = lá dentro
var mult_golpe := 1.0         ## armas da forja e bênçãos
var mult_guarda := 1.0
var cacado := 1.0             ## uma besta sozinha no covil: apanha de todos os lados, e assusta menos
var mult_tiro := 1.0          ## quão depressa recarrega
var firme_ate := -1.0         ## até que momento não quebra (ver poderes.gd)
var flechas := 0
var estado := OK
var ordem: Ordem = null
var fila: Array[Ordem] = []
var formacao := LINHA
var parede := false           ## atalhos de leitura: formacao == PAREDE, etc.
var quadrado := false
var cunha := false
var postura := NORMAL
var suster_fogo := false
var correr := false           ## o jogador pediu para andarem sempre a correr

# movimento
var vel := 0.0
var vx := 0.0
var vy := 0.0
var dist_corrida := 0.0       ## quanto já correu de seguida (para a carga contar)
var parado := 5.0             ## há quantos segundos está parada
var a_carregar := false
var a_subir := false
var a_correr := false

# combate
var contactos: Array[Contacto] = []
var em_combate := false
var t_combate := 0.0
var t_golpe := -99.0          ## última vez que levou baixas
var t_tiro := -99.0           ## última salva que disparou
var t_flanco := -99.0         ## última vez que foi apanhada de lado ou por trás
var dado := 0.0               ## baixas que causou nos últimos segundos (vai esquecendo)
var sofrido := 0.0            ## baixas que sofreu nos últimos segundos (vai esquecendo)
var motivo := ""              ## porque é que a moral caiu da última vez (para mostrar ao jogador)
var t_motivo := -99.0
var cercada := false          ## pequena demais e apertada por gente muito mais numerosa
var zona_golpe := 0
var impeto := 0.0             ## segundos de bónus depois de uma carga
var desordem := 0.0
var aperto := 0.0             ## está sobreposta a uma unidade amiga
var baixas_acum := 0.0
var recarga := 0.0
var alvo_tiro := -1
var alvo_auto := -1
var mortes := 0

# fuga e reagrupar
var reagrupou := 0
var desfeita := false         ## já não volta a formar
var t_fuga := 0.0
var prox_fuga := 0.0
var dir_fuga := 0.0
var prox_reagrupar := 0.0
var descontrolo := 0.0        ## segundos a perseguir sem obedecer
var persegue := -1
var ameaca := -1
var t_ameaca := 0.0

var e_general := false
var general_vivo := true
var papel := ""
var atira := false
var reserva := false
var fugiu := false
var destruida := false
var sem_estandarte := false
var quebrou := false          ## quebrou pelo menos uma vez

# forma da formação (calculada em Batalha.forma)
var figuras := 0
var colunas := 0
var fileiras := 0
var meia_larg := 0.0
var meia_prof := 0.0
var raio := 0.0
var seg := 0.0

# terreno debaixo dos pés
var t_altura := 0.0
var t_floresta := false
var t_agua := 0               ## 0 = seco, 1 = vau, 2 = água funda
var t_eco := {}               ## vazio = nenhum

# lama, noite e gente com nome
var t_lama := 0.0             ## quanta lama tem debaixo dos pés
var atolada := 0.0            ## segundos que ainda está presa na lama (cavalos)
var tochas := true            ## de noite: com tochas vê-se e é-se visto
var oculta := false           ## de noite: o inimigo ainda não deu por ela
var acesa_ate := -99.0        ## até quando se vê, por ter disparado ou lutado
var sujo := 0.0               ## lama e sangue em cima (só se vê)
var pisa := 2.0               ## colossos: segundos até ao próximo golpe grande
var t_pisa := -99.0           ## quando foi o último
var t_esp := -99.0           ## ataque especial (ver Especiais): quando começou, quando acaba e quando pode outra vez
var esp_ate := -99.0
var esp_prox := 9.0
var esp_de := Vector2.ZERO
var esp_para := Vector2.ZERO
var esp_feito := true
var esp_alvo := -1
var esp_ja: Array = []        ## as que já apanharam com ele
var fora_ate := -1.0          ## no ar ou debaixo da terra: ninguém lhe chega
var furia_ate := -1.0
var gota := 0.0               ## o que o veneno tirou (ou o troll curou) e ainda não chega a um homem
var feitos := 0               ## feitiços que os magos do outro lado já gastaram
var veneno := 0.0             ## segundos que o veneno do escorpião ainda dura
var gelado := -1.0            ## até que momento está preso na geada
var queima := 0.0             ## o que o chão a arder já lhe fez
var a_dormir := 0.0           ## emboscada: segundos até acordar e pegar nas armas (-1 = só com o alarme)
var a_luz := false            ## de noite: está ao pé de uma fogueira, ou de alguém com tochas
var de_camisa := -1.0         ## até quando luta sem armadura, por ter sido acordada à pressa
var ref := -1                 ## que unidade da hoste é, no mapa
var vets: Array = []          ## os veteranos que vão com ela (ver Veteranos)
var travou_cavalos := false
var tomou_estandarte := false
