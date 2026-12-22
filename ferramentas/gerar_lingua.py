#!/usr/bin/env python3
"""Gera scripts/jogo/lingua.gd a partir de ferramentas/textos.py (pares português -> inglês)."""
import os, re, sys
aqui = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, aqui)
from textos import T

def q(s):
    return '"' + s.replace('\\', '\\\\').replace('"', '\\"') + '"'

vistos = {}
for pt, en in T:
    if re.findall(r'%[-0-9.]*[sdf]', pt) != re.findall(r'%[-0-9.]*[sdf]', en):
        print("formato diferente:", pt, "->", en)
    vistos[pt] = en

cab = '''class_name Lingua
extends RefCounted
## As línguas do jogo: inglês (a de origem) e português.
##
## O texto do jogo está escrito em português; Lingua.t("texto") devolve-o na língua escolhida.
## Se uma frase não estiver no dicionário, aparece como está.
## Este ficheiro é gerado por ferramentas/gerar_lingua.py a partir de ferramentas/textos.py.

const LINGUAS := ["en", "pt"]
const NOMES := {"pt": "Português", "en": "English"}
const FICHEIRO := "user://opcoes.cfg"

static var atual := "en"
static var _lido := false


## Traduz um texto escrito em português.
static func t(texto: String) -> String:
	if not _lido:
		ler()
	if atual == "pt" or texto == "":
		return texto
	return String(DICIONARIO.get(texto, texto))


static func ler() -> void:
	_lido = true
	var cfg := ConfigFile.new()
	if cfg.load(FICHEIRO) == OK:
		var l := String(cfg.get_value("jogo", "lingua_v2", "en"))
		atual = l if LINGUAS.has(l) else "en"


static func escolher(l: String) -> void:
	_lido = true
	atual = l
	var cfg := ConfigFile.new()
	cfg.load(FICHEIRO)
	cfg.set_value("jogo", "lingua_v2", l)
	cfg.save(FICHEIRO)


## Português -> inglês
const DICIONARIO := {
'''
with open(os.path.join(aqui, '..', 'scripts', 'jogo', 'lingua.gd'), 'w') as f:
    f.write(cab)
    for pt, en in vistos.items():
        f.write(f'\t{q(pt)}: {q(en)},\n')
    f.write('}\n')
print(len(vistos), "frases")
