class_name Discurso
## O que se diz à hoste antes de a batalha começar. Só se pode dizer uma coisa, e cada uma puxa por outra maneira de lutar.

const FALAS := {
	"casa": {"nome": "Pelo homem ao lado", "frase": "«Olhem para o lado. É por esse que lutam.»", "efeito": "Toda a hoste começa com mais moral.", "ic": "hearts"},
	"ouro": {"nome": "Pelo ouro", "frase": "«Quem me trouxer um estandarte deles come hoje à minha mesa.»", "efeito": "Batem mais forte no primeiro minuto. Um estandarte tomado vale mais moral.", "ic": "two-coins"},
	"firmes": {"nome": "Nem um passo atrás", "frase": "«Eu não recuo. E estou à vossa frente.»", "efeito": "Ninguém foge nos primeiros 50 segundos.", "ic": "shield"},
	"rir": {"nome": "São muitos?", "frase": "«São muitos? Melhor. Assim ninguém falha.»", "efeito": "Muita moral, porque eles são mais.", "ic": "laurels"},
	"silencio": {"nome": "Silêncio", "frase": "«Calados. Deixem-nos ouvir os nossos passos.»", "efeito": "O inimigo começa com medo.", "ic": "skull"},
}


## As três que fazem sentido hoje.
static func escolhas(b: Batalha) -> Array[String]:
	var meus := 0
	var deles := 0
	for u in b.unidades:
		if u.lado == 0:
			meus += u.homens
		else:
			deles += u.homens
	var out: Array[String] = ["casa", "firmes" if deles >= meus else "ouro"]
	out.append("rir" if deles > meus * 1.25 else ("silencio" if meus > deles * 0.8 else "ouro"))
	return out


static func dizer(b: Batalha, id: String) -> void:
	if b.discurso != "" or not FALAS.has(id):
		return
	b.discurso = id
	for u in b.unidades:
		if u.lado == 0:
			match id:
				"casa":
					u.moral = minf(100.0, u.moral + 12.0)
				"rir":
					u.moral = minf(100.0, u.moral + 20.0)
				"firmes":
					u.firme_ate = b.tempo + 50.0
		elif id == "silencio":
			u.moral -= 9.0 * (1.2 - u.tipo.disciplina)
	if id == "ouro":
		for u in b.unidades:
			if u.lado == 0:
				u.mult_golpe *= 1.15
				b.reforcos.append({"u": u.id, "c": "mult_golpe", "f": 1.15, "ate": b.tempo + 60.0})


## Uma unidade que foge ou acaba à frente do inimigo deixa lá o estandarte.
static func cai_estandarte(b: Batalha, u: Unidade) -> void:
	if u.sem_estandarte:
		return
	var quem: Unidade = null
	for c in u.contactos:
		if c.o.estado == Unidade.OK and c.o.lado != u.lado:
			quem = c.o
			break
	if quem == null:
		return
	u.sem_estandarte = true
	b.estandartes[quem.lado] += 1
	quem.tomou_estandarte = true
	var mais := 9.0 if quem.lado == 0 and b.discurso == "ouro" else 5.0
	for f in b.vivas:
		if f.lado == quem.lado and f.estado == Unidade.OK and Batalha.dist(f, u) < 320.0:
			f.moral = minf(100.0, f.moral + mais)
	b._ev({"tipo": "estandarte", "u": u.id, "lado": quem.lado, "x": u.x, "y": u.y})
