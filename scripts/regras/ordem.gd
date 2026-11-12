class_name Ordem
extends RefCounted
## Uma ordem dada a uma unidade: ir para um sítio ou atacar alguém.

const MOVER := 0
const ATACAR := 1

var tipo := MOVER
var x := 0.0
var y := 0.0
var tem_frente := false   ## se ao chegar deve ficar virada para "frente"
var frente := 0.0
var correr := false
var alvo := -1            ## id da unidade a atacar
var perseguir := false    ## continuar atrás do alvo mesmo que ele fuja
var automatica := false   ## ninguém a deu: foi a unidade (postura agressiva) que decidiu


static func mover(px: float, py: float, com_frente: bool, ang: float, a_correr: bool) -> Ordem:
	var o := Ordem.new()
	o.tipo = MOVER
	o.x = px
	o.y = py
	o.tem_frente = com_frente
	o.frente = ang
	o.correr = a_correr
	return o


static func atacar(id_alvo: int, a_correr: bool, persegue: bool) -> Ordem:
	var o := Ordem.new()
	o.tipo = ATACAR
	o.alvo = id_alvo
	o.correr = a_correr
	o.perseguir = persegue
	return o
