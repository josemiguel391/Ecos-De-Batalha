shader_type canvas_item;
// Pontos com arestas limpas a qualquer escala: as cores só se misturam na fronteira entre dois pontos.
varying vec4 tinta;
uniform float meu_ate = 0.0;              // no atlas das tropas, as linhas até aqui são da companhia
uniform vec3 minha_cor : source_color = vec3(0.184, 0.427, 0.702);

void vertex() {
	tinta = COLOR;
}

void fragment() {
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	vec2 larg = max(fwidth(p), vec2(0.0001));
	vec2 canto = floor(p + 0.5);
	vec2 q = canto + clamp((p - canto) / larg, vec2(-0.5), vec2(0.5));
	vec4 c = texture(TEXTURE, q * TEXTURE_PIXEL_SIZE);
	if (meu_ate > 0.0 && q.y < meu_ate && TEXTURE_PIXEL_SIZE.x < 0.0006) {
		// o azul da companhia passa à cor do estandarte (as mesmas contas de Brasao.trocar)
		float v = max(c.r, max(c.g, c.b));
		float s = v > 0.0 ? (v - min(c.r, min(c.g, c.b))) / v : 0.0;
		if (v > 0.25 && s > 0.30 && c.b >= v && c.g >= c.r) {
			c.rgb = mix(minha_cor * min(1.0, v / 0.70), vec3(1.0, 0.98, 0.94), clamp((0.72 - s) * 1.1, 0.0, 0.5));
		}
	}
	COLOR = c * tinta;
}
