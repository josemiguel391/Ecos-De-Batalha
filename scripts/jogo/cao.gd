class_name Cao
## O cão da companhia. Tem uma orelha a menos.

const LADO := [
	["..........x...", ".........nxx..", "........nbkbb.", "x.......nbbbbk", "xb.....bbbbb..", ".bbbbbbbbbb...", "..bbbbbbbbw...", "..bBbbbbBbw...", "..b.b..b.b....", "..b.b..b.b...."],
	["..........x...", ".........nxx..", "........nbkbb.", ".x......nbbbbk", ".xb....bbbbb..", ".bbbbbbbbbb...", "..bbbbbbbbw...", "..bBbbbbBbw...", ".b...bb...b...", "b.....b....b.."],
]
const DEITADO := ["..............", "........nx....", ".......nbbb...", ".......bkbbk..", "..bbbbbbbbb...", ".bbBbbbbbbbbw.", "xbbbbbbbbbbbb."]
const COR := {"b": Color("a87848"), "B": Color("7a5230"), "n": Color("4a3020"), "x": Color("5a3a22"), "k": Color("1a1210"), "w": Color("e8d8b8")}


static func desenhar(ci: CanvasItem, pe: Vector2, u: float, deitado: bool, quadro: int, tempo: int = 0) -> void:
	var mp: Array = DEITADO if deitado else LADO[quadro & 1]
	var w := String(mp[0]).length()
	for passada in 2:
		for y in mp.size():
			var l: String = mp[y]
			for x in w:
				if l[x] == ".":
					continue
				var yy := y
				if not deitado and l[x] == "x" and x < 3 and tempo & 1 == 1:
					yy -= 1
				var p := pe + Vector2(x - w / 2.0, yy - mp.size()) * u
				if passada == 0:
					ci.draw_rect(Rect2(p - Vector2(u, u) * 0.35, Vector2(u, u) * 1.7), Color("14100e"))
				else:
					ci.draw_rect(Rect2(p, Vector2(u, u)), COR[l[x]])
