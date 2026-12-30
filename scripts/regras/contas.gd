class_name Contas
extends RefCounted
## O livro de contas: de onde vem e para onde vai cada moeda da companhia.
## Quem mexe no ouro diz porquê com Contas.por("..."); a mudança em si é apanhada em Hoste.ouro.

const C := {
	"trabalhos": ["Trabalhos", "scroll-quill"], "despojos": ["Despojos", "crossed-swords"], "biscates": ["Biscates", "sprout"], "noticias": ["Notícias da estrada", "binoculars"],
	"rendas": ["Terras e rotas", "castle"], "mercado": ["Compras e vendas", "trade"], "soldos": ["Soldos", "person"], "gente": ["Contratar gente", "cavalry"],
	"obras": ["Obras e armas", "anvil"], "roubo": ["Levaram-te", "padlock"], "outras": ["Outras coisas", "two-coins"],
}
const GUARDA := 8                       ## quantos dias se lembra

static var hoje := {}
static var _motivo := ""


static func por(q: String) -> void:
	_motivo = q


static func mexeu(d: int) -> void:
	var q := _motivo if _motivo != "" else "outras"
	_motivo = ""
	if d == 0:
		return
	# compras e vendas ficam na mesma linha; o resto separa o que entra do que sai
	hoje[q] = int(hoje.get(q, 0)) + d


## Aponta para o dia de hoje deste mundo. Chama-se a cada volta do relógio.
static func ligar(m: Mundo) -> void:
	hoje = m.gloria.get_or_add("contas_hoje", {})


static func dia(m: Mundo) -> void:
	var l: Array = m.gloria.get_or_add("contas", [])
	l.append({"dia": m.dia() - 1, "c": hoje.duplicate()})
	while l.size() > GUARDA:
		l.pop_front()
	hoje.clear()


## Os dias guardados, do mais antigo para hoje: [{dia, c}]
static func dias(m: Mundo) -> Array:
	return (m.gloria.get("contas", []) as Array) + [{"dia": m.dia(), "c": m.gloria.get("contas_hoje", {})}]


## O que entra e sai por dia sem fazeres nada.
static func certo(m: Mundo) -> int:
	var eu := m.jogador()
	var s := -Comercio.soldos(eu, m) + ((30 + eu.homens()) * 2 if m.jurado > 0 else 0)
	for i in Cidades.minhas(m):
		s += Cidades.renda(m, i)
	for z in m.zonas:
		s += roundi(float(z["ganhas"]))
	return s


## Para quantos dias chega o que tens (-1: não se gasta).
static func chega(m: Mundo) -> int:
	var c := certo(m)
	return -1 if c >= 0 else int(m.jogador().ouro / float(-c))


static func resumo(m: Mundo) -> String:
	var n := chega(m)
	if m.dia() <= Comercio.FOLGA:
		return m.L("A companhia ainda não pediu soldo. O primeiro paga-se no dia %d: serão %d de ouro por dia.") % [Comercio.FOLGA + 1, Comercio.soldos(m.jogador(), m, true)]
	if n < 0:
		return m.L("O que entra todos os dias chega para os soldos.")
	if n <= 3:
		return m.L("Atenção: ao ritmo de hoje, o ouro acaba daqui a %d dias.") % n
	return m.L("Ao ritmo de hoje, tens ouro para %d dias.") % n
