class_name Acampamento
extends RefCounted
## A noite à volta da fogueira: os companheiros conversam, discutem e pedem coisas. De manhã a tropa está descansada.
## Cada conversa: quem fala, quem responde, o que dizem, e as tuas respostas [texto, quem ganha lealdade e quanta, o que acontece].

const NOITES := [
	{"id": "guarda", "a": "brites", "b": "tome", "fala": "Quem fica de vigia?", "volta": "Eu. Vejo no escuro.", "mais": "Vês no escuro e ressonas no escuro.",
		"op": [["Fica a Brites.", {"brites": 4.0, "tome": -2.0}, "A Brites não prega olho. O Tomé também não: está a contar as vezes que ela boceja."], ["Fica o Tomé.", {"tome": 4.0, "brites": -1.0}, "De manhã há três pegadas de lobo à volta do acampamento e um Tomé muito satisfeito."], ["Ficam os dois.", {"brites": 1.0, "tome": 1.0}, "Passam a noite a discutir baixinho. Nenhum lobo se aproxima."]]},
	{"id": "rima", "a": "gil", "b": "ursel", "fala": "Compus uma balada sobre ti, Ursel. Chama-se «O Homem Montanha».", "volta": "Tem galinha?", "mais": "Tem três versos de galinha.",
		"op": [["Canta, Gil.", {"gil": 5.0, "ursel": 2.0}, "O Ursel chora no segundo verso e pede para repetirem o da galinha."], ["Hoje não, Gil.", {"gil": -3.0, "tome": 2.0}, "O Gil guarda o alaúde. O silêncio é bom durante dez minutos. Depois já faz falta."]]},
	{"id": "contas", "a": "leonor", "b": "bento", "fala": "Gastámos doze moedas em velas. Doze!", "volta": "As almas também precisam de luz.", "mais": "As almas que paguem.",
		"op": [["A Leonor tem razão: poupem.", {"leonor": 4.0, "bento": -3.0}, "Nessa noite o Bento reza às escuras. Reza mais alto do que o costume."], ["Deixa lá as velas, Leonor.", {"bento": 4.0, "leonor": -2.0}, "Ela escreve «velas» no livro, com muita força, e sublinha duas vezes."], ["Pago eu.", {"bento": 2.0, "leonor": 2.0}, "Dás as doze moedas do teu bolso. Olham os dois para ti como para um santo ou para um tolo."]]},
	{"id": "chagas", "a": "inacia", "b": "xica", "fala": "Mostra-me esse braço, Xica. Há três dias que o escondes.", "volta": "Está ótimo. É só verde.", "mais": "Os braços não são verdes.",
		"op": [["Xica, mostra-lhe o braço.", {"inacia": 5.0, "xica": 2.0}, "Era tinta. Da máscara. Mas também tinha um corte, e agora tem uma ligadura com um laço."], ["Deixa-a em paz, Inácia.", {"xica": 3.0, "inacia": -3.0}, "Às duas da manhã ouve-se: «Pronto, está bem, vê lá isso.»"]]},
	{"id": "ponte", "a": "baltasar", "b": "zuleima", "fala": "Há vinte anos, caiu uma ponte minha. Ia gente em cima.", "volta": "Perdi um navio com quarenta. Ainda lhes sei os nomes.", "mais": "Eu também sei os meus.",
		"op": [["Ficar em silêncio com eles.", {"baltasar": 5.0, "zuleima": 5.0}, "Ninguém diz mais nada. A Zuleima passa-lhe o vinho. Ele bebe, e passa-to a ti."], ["A culpa não foi vossa.", {"baltasar": 2.0, "zuleima": 1.0}, "«Foi», diz o Baltasar, sem zanga. «Mas obrigado.»"]]},
	{"id": "estrelas", "a": "zuleima", "b": "gil", "fala": "Aquelas três em fila são o cinto do Caçador. Por baixo há uma nuvem que brilha.", "volta": "Eu via um porco.", "mais": "Onde é que tu vês um porco?",
		"op": [["Pedir-lhe que mostre mais.", {"zuleima": 5.0}, "Ficam deitados até a fogueira morrer. Aprendes a encontrar o norte, a Ursa e, com esforço, o porco."], ["Apostar no porco.", {"gil": 4.0, "zuleima": 1.0}, "Passada uma hora, a companhia inteira vê o porco. Já ninguém consegue ver o Caçador."]]},
	{"id": "medo", "a": "ursel", "b": "inacia", "fala": "Posso perguntar uma coisa? É normal ter medo antes de cada batalha?", "volta": "Tu? Medo?", "mais": "Muito. É por isso que grito.",
		"op": [["Eu também tenho.", {"ursel": 6.0, "inacia": 2.0}, "O Ursel dá-te um abraço que te estala as costas. «Então gritamos os dois.»"], ["Os homens não podem saber disso.", {"ursel": -3.0, "brites": 2.0}, "Ele diz que sim com a cabeça e vai sentar-se mais longe do lume."]]},
	{"id": "roubo", "a": "leonor", "b": "xica", "fala": "Falta uma bolsa no baú. Só duas pessoas têm a chave.", "volta": "Eu não preciso de chave.", "mais": "Obrigada, era só isso.",
		"op": [["Xica, devolve a bolsa.", {"leonor": 3.0, "xica": -4.0}, "Devolve-a. Tem mais dinheiro do que tinha. Ninguém pergunta porquê."], ["Leonor, conta outra vez.", {"xica": 4.0, "leonor": -2.0}, "Estava debaixo do livro de contas. A Leonor não pede desculpa, mas nessa semana serve primeiro a Xica."]]},
	{"id": "casa", "a": "tome", "b": "baltasar", "fala": "Quando isto acabar, vou para casa.", "volta": "Onde é a tua casa?", "mais": "Ainda não sei. Andava à procura.",
		"op": [["Tens uma aqui.", {"tome": 6.0}, "O Tomé fica a olhar para o lume. «Tem correntes de ar», diz por fim. É o mais perto de um sorriso que já lhe viram."], ["Quando acabar, ajudo-te a procurar.", {"tome": 4.0, "baltasar": 2.0}, "«Levem um esquadro», diz o Baltasar. «As casas nunca estão direitas.»"]]},
	{"id": "duelo", "a": "brites", "b": "ursel", "fala": "Aposto que te derrubo com um braço.", "volta": "Com qual?", "mais": "Escolhe tu.",
		"op": [["Apostar na Brites.", {"brites": 5.0}, "Derruba-o. Ele agarra-a pela bota na queda e caem os dois na sopa."], ["Apostar no Ursel.", {"ursel": 5.0}, "Ela pendura-se no braço dele. Ele continua a comer com o outro."], ["Proibir lutas junto da sopa.", {"inacia": 3.0, "brites": -1.0}, "A sopa salva-se. A noite, nem tanto."]]},
	{"id": "pecado", "a": "bento", "b": "leonor", "fala": "Alguém quer confessar-se? Tenho tempo e não me escandalizo.", "volta": "Quanto custa?", "mais": "É de graça.",
		"op": [["Confessar uma coisa tua.", {"bento": 5.0}, "Ouve tudo, perdoa tudo, e no fim pergunta se há mais, porque estava a ficar interessante."], ["Ninguém aqui tem pecados.", {"xica": 2.0, "gil": 2.0}, "Riem-se todos durante tanto tempo que os cavalos se assustam."]]},
	{"id": "carta", "a": "xica", "b": "gil", "fala": "Intercetei uma carta. É de amor. Escreve muito mal.", "volta": "Dá cá, que eu corrijo.", "mais": "É tua, Gil.",
		"op": [["Lê em voz alta!", {"xica": 4.0, "gil": -3.0}, "Tem onze adjetivos na primeira linha. Ao terceiro parágrafo já ninguém se ri. É bonita."], ["Devolve-lha.", {"gil": 5.0, "xica": 1.0}, "Ela dobra-a com cuidado. «A parte do mar estava boa», diz-lhe, muito baixo."]]},
]


## A noite vai das 21 às 5 (cinco minutos de jogo).
static func e_noite(h: float) -> bool:
	return h >= 20.6 or h < 4.8


## Pode-se acampar de noite, em terra, sem ninguém em cima.
static func pode(m: Mundo) -> bool:
	var eu := m.jogador()
	if eu == null or eu.no_mar or eu.em_pov >= 0 or not m.encontro.is_empty() or not m.cena.is_empty() or not m.passagem.is_empty():
		return false
	var h := m.hora_do_dia()
	return e_noite(h)


static func montar(m: Mundo) -> void:
	var eu := m.jogador()
	eu.caminho = PackedVector2Array()
	eu.alvo_hoste = -1
	eu.a_andar = false
	var vistas: Array = m.gloria.get("noites", [])
	var op := range(NOITES.size()).filter(func(k: int) -> bool: return not k in vistas and Estrada._tem(m, NOITES[k]["a"]) and Estrada._tem(m, NOITES[k]["b"]))
	if op.is_empty():
		vistas = []
		op = range(NOITES.size()).filter(func(k: int) -> bool: return Estrada._tem(m, NOITES[k]["a"]) and Estrada._tem(m, NOITES[k]["b"]))
	var qual := -1
	if not op.is_empty():
		qual = op[m.rng.randi() % op.size()]
		vistas.append(qual)
	m.gloria["noites"] = vistas
	m.cena = {"id": "acampar", "p": "ini", "k": qual}


static func cena(m: Mundo) -> Dictionary:
	var c := m.cena
	var k := int(c["k"])
	var q := {"cara": -3, "nome": m.L("A fogueira"), "fala": "", "op": [], "noite": true}
	var o: Array = q["op"]
	if k < 0 or c["p"] == "fim":
		q["fala"] = c.get("txt", m.L("A noite está calma. O lume estala, alguém ressona, e ninguém pede nada a ninguém."))
		o.append(Estrada._op(m.L("Dormir até de manhã"), func() -> void: dormir(m)))
		return q
	var n: Dictionary = NOITES[k]
	q["a"] = n["a"]
	q["b"] = n["b"]
	q["linhas"] = [[n["a"], m.L(n["fala"])], [n["b"], m.L(n["volta"])], [n["a"], m.L(n["mais"])]]
	for r: Array in n["op"]:
		o.append(Estrada._op(m.L(r[0]), func() -> void:
			for id: String in r[1]:
				if m.herois.has(id):
					m.herois[id]["leal"] = clampf(float(m.herois[id]["leal"]) + float(r[1][id]), 0.0, 100.0)
			c["p"] = "fim"
			c["txt"] = m.L(r[2])))
	return q


## A noite passa de uma vez: os feridos curam-se e a tropa acorda melhor do que se deitou.
static func dormir(m: Mundo) -> void:
	m.cena = {}
	var eu := m.jogador()
	var falta := fposmod(5.6 - m.hora_do_dia(), 24.0)
	var ate := m.hora + falta
	while m.hora < ate and m.encontro.is_empty() and m.cena.is_empty():
		m.passo(0.1)
	Estrada._animo(m, 3.0)
	for u in eu.unidades:
		if u["tipo"] == "general":
			u["homens"] = mini(int(u["max"]), int(u["homens"]) + 1)
	m._ev({"tipo": "acampar", "ic": "campfire", "texto": m.L("Nasceu o dia. A companhia dormiu bem e acordou com fome.") if m.encontro.is_empty() else m.L("Acordaram-vos a meio da noite!")})
