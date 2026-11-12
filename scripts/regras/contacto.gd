class_name Contacto
extends RefCounted
## Duas unidades inimigas encostadas uma à outra. Cada uma guarda o seu lado do contacto.

const FRENTE := 0
const FLANCO := 1
const RETAGUARDA := 2

var o: Unidade            ## a outra unidade
var nx := 0.0             ## direção de mim para ela
var ny := 0.0
var zona_em_mim := FRENTE ## por onde ela me apanha
var zona_nele := FRENTE   ## por onde eu a apanho
var px := 0.0             ## ponto do choque
var py := 0.0
var frac := 0.0           ## que parte da minha frente ela ocupa
var parte := 1.0          ## frac depois de dividir a frente pelos vários inimigos
