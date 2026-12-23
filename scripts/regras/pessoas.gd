class_name Pessoas
## Quem atende em cada terra: o capitão do porto, o estalajadeiro, o sargento, o mercador, o moço da estrebaria, o senhor.
## Cada um tem cara, nome e coisas para dizer sobre o que se passa ali.

## [retrato em imagens/rua.png, nomes possíveis]
const QUEM := {
	"porto": [[0, ["Capitão Lourenço", "Capitão Anselmo", "Capitão Duarte"]], [1, ["Capitã Mafalda", "Capitã Jacinta", "Capitã Rosaura"]]],
	"gente": [[2, ["Sargento Rufino", "Sargento Amaro", "Sargento Teobaldo"]]],
	"mercado": [[3, ["Mestre Salomão", "Mestre Nazaré", "Mestre Belchior"]]],
	"trabalhos": [[4, ["Tio Firmino", "Tio Isidoro", "Tio Bartolo"]], [5, ["Dona Pulquéria", "Dona Ofélia", "Dona Gertrudes"]]],
	"estabulo": [[6, ["Quim das Mulas", "Zé Ferradura", "Tó Palheiro"]], [7, ["Mestre Bigorna", "Mestre Tenaz", "Mestre Fole"]]],
	"senhor": [[8, ["Dom Fernão", "Dom Gualter", "Dom Nuno"]], [9, ["Dona Urraca", "Dona Sancha", "Dona Leonor"]]],
}


static func de(m: Mundo, i: int, papel: String) -> Dictionary:
	var h := absi(hash([i, papel, 7]))
	var op: Array = (QUEM[papel] as Array)[h % (QUEM[papel] as Array).size()]
	var nomes: Array = op[1]
	@warning_ignore("integer_division")
	return {"cara": int(op[0]), "nome": m.L(nomes[(h / 7) % nomes.size()])}


## O que diz quem atende, conforme o dia e a tua fama.
static func fala(m: Mundo, i: int, papel: String) -> String:
	var p := m.pov[i]
	var eu := m.jogador()
	var rel := float(m.relacao[int(p["lado"])])
	match papel:
		"porto":
			if not eu.navios.is_empty():
				return m.L("Belo casco, o teu. Já o vi com mais tábuas. Queres arranjo, viagem ou conversa?")
			return m.L("Tens cara de quem quer ir a algum lado e não sabe nadar. Diz-me para onde e eu digo-te quanto.")
		"gente":
			if int(p["mocos"]) <= 0:
				return m.L("Já não há quem segure numa lança. Volta daqui a uns dias, quando os rapazes se fartarem de ordenhar.")
			if eu.homens() < 20:
				return m.L("Só trazes %d? Isso não é uma hoste, é um piquenique. Leva daqui mais alguns.") % eu.homens()
			return m.L("Há %d que preferem a tua comida à da mãe. Escolhe bem: no fim do dia és tu quem lhes paga.") % int(p["mocos"])
		"mercado":
			var bom := ""
			var mau := ""
			for bem: String in Comercio.BENS:
				var f := Comercio.preco(m, i, bem) / float(Comercio.BENS[bem])
				if f < 0.8 and bom == "":
					bom = m.L(Comercio.NOMES[bem]).to_lower()
				if f > 1.25 and mau == "":
					mau = m.L(Comercio.NOMES[bem]).to_lower()
			if bom != "" and mau != "":
				return m.L("Aqui há %s a mais e %s a menos. Quem trouxer um e levar o outro janta bem. Eu não te disse nada.") % [bom, mau]
			return m.L("Compra onde sobra, vende onde falta. O meu avô morreu rico a dizer isto, e nunca explicou melhor.")
		"trabalhos":
			if not m.trabalho.is_empty():
				return m.L("Ainda tens um trabalho por acabar. Uma coisa de cada vez, que a cerveja também se bebe assim.")
			if rel < -15.0:
				return m.L("Não gostam de ti por estas bandas. Mas o papel na parede não escolhe quem o lê.")
			return m.L("Senta-te. O que está pregado na parede é o que há. Se não souberes onde fica, vê o desenho: eu fiz o mapa.")
		"estabulo":
			return m.L("Cavalo anda, mula carrega, bombarda pesa. Quem quer os três ao mesmo tempo chega tarde a todo o lado.")
		"senhor":
			if m.jurado == int(p["lado"]):
				return m.L("A minha espada e a tua comem da mesma mesa. Que notícias trazes?")
			if rel < -30.0:
				return m.L("Tens coragem em aparecer aqui. Fala depressa, antes que eu me lembre porque estou zangado.")
			if rel > 25.0:
				return m.L("Ah, a melhor companhia da estrada! Entra, entra. O que te traz a esta casa?")
			return m.L("Não te conheço, mas o teu cavalo parece honesto. O que queres de mim?")
	return ""


## Quantos dias de mar até ao outro porto, à conta de quem lá vai todas as semanas.
static func dias_de_mar(m: Mundo, i: int, j: int) -> float:
	return Vector2(m.pov[i]["cais"]).distance_to(m.pov[j]["cais"]) * 1.35 / (90.0 * 2.4 * Mundo.MARCHA * 24.0)
