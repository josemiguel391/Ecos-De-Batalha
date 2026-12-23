shader_type canvas_item;
render_mode unshaded;
// O nevoeiro de guerra por cima do mapa: bruma fechada onde nunca se foi, sombra onde agora ninguém vê.
// Cada textura tem um ponto (0 ou 255) por cada quadradinho do mundo; "antes" e "agora" misturam-se para o nevoeiro abrir devagar.

uniform sampler2D exp_a : filter_linear, repeat_disable;
uniform sampler2D exp_b : filter_linear, repeat_disable;
uniform sampler2D vis_a : filter_linear, repeat_disable;
uniform sampler2D vis_b : filter_linear, repeat_disable;
uniform float passa = 1.0;
uniform float simples = 0.0;               // 1 = para o mapa pequeno: sem nuvens; 2 = o mesmo, num mapa de pergaminho
uniform vec2 origem;
uniform vec2 tamanho;
uniform vec2 mundo;
uniform float ky = 0.5;
uniform float tempo = 0.0;
uniform sampler2D donos : filter_nearest, repeat_disable;   // o reino que manda em cada quadrado (x 20), ou 255
uniform vec4 cores[10] : source_color;
const vec2 QUAD = vec2(480.0, 360.0);

float h21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
float trama2(vec2 a) {
	a = mod(floor(a), 4.0);
	return fract(a.x / 2.0 + a.y * a.y * 0.75);
}
float trama(vec2 a) {
	return trama2(0.5 * mod(a, 8.0)) * 0.25 + trama2(a);
}

// Que reino manda em p (em quadrados). Entre quatro quadrados ganha o que pesa mais: assim a linha sai curva e não aos degraus.
int dono(vec2 p) {
	vec2 b = p - 0.5;
	vec2 i = floor(b);
	vec2 f = fract(b);
	int q[4];
	float peso[4];
	for (int k = 0; k < 4; k++) {
		vec2 o = vec2(float(k % 2), float(k / 2));
		q[k] = int(texelFetch(donos, ivec2(clamp(i + o, vec2(0.0), QUAD - 1.0)), 0).r * 255.0 + 0.5);
		vec2 g = mix(1.0 - f, f, o);
		peso[k] = g.x * g.y;
	}
	int melhor = q[0];
	float mp = -1.0;
	for (int k = 0; k < 4; k++) {
		float s = 0.0;
		for (int j = 0; j < 4; j++) {
			s += q[j] == q[k] ? peso[j] : 0.0;
		}
		if (s > mp) {
			mp = s;
			melhor = q[k];
		}
	}
	return melhor == 255 ? -1 : melhor / 20;
}

// Cor da fronteira neste ponto: a linha tracejada e, para dentro, um véu da cor do reino.
vec4 fronteira(vec2 w, vec2 a, float linha, float veu) {
	vec2 p = w / 40.0 + (vec2(ruido(w / 150.0), ruido(w / 150.0 + 31.0)) - 0.5) * 1.5;
	int eu = dono(p);
	if (eu < 0) {
		return vec4(0.0);
	}
	float perto = 0.0;
	for (int k = 0; k < 8; k++) {
		float g = float(k) * 0.7854;
		vec2 u = vec2(cos(g), sin(g));
		int o = dono(p + u * linha);
		if (o >= 0 && o != eu) {
			perto = 1.0;
			break;
		}
		if (k % 2 == 0) {
			o = dono(p + u * veu);
			if (o >= 0 && o != eu) {
				perto = max(perto, 0.3);
			}
		}
	}
	vec3 c = cores[eu].rgb;
	return perto > 0.9 ? vec4(c * 1.25 + 0.10, 0.88) : vec4(c, perto);
}

void fragment() {
	vec2 a = floor(UV * tamanho) + vec2(0.5) + origem;
	vec2 w = vec2(a.x, a.y / ky);
	vec2 uv = clamp(simples > 0.5 ? UV : w / mundo, vec2(0.004), vec2(0.996));
	vec2 v = (mix(vec2(texture(exp_a, uv).r, texture(vis_a, uv).r), vec2(texture(exp_b, uv).r, texture(vis_b, uv).r), passa));
	float d = trama(a) - 0.5;
	// nuvens que se mexem devagar, em três tons
	float n = ruido(vec2(a.x / 70.0 + tempo * 0.05, a.y / 30.0)) * 0.6 + ruido(vec2(a.x / 24.0 - tempo * 0.08, a.y / 11.0 + 9.0)) * 0.4;
	float fechado = 1.0 - smoothstep(0.12, 0.62, v.r + (n - 0.5) * 0.45);
	float sombra = 1.0 - smoothstep(0.2, 0.8, v.g);
	float nivel = floor(clamp(n + d * 0.12, 0.0, 0.999) * 5.0);
	vec3 bruma = mix(vec3(0.196, 0.220, 0.286), vec3(0.529, 0.549, 0.600), nivel / 4.0);
	float alfa = clamp(fechado * 1.25 + d * 0.55 * step(0.01, fechado) * step(fechado, 0.99), 0.0, 1.0);
	alfa = floor(alfa * 4.0 + 0.5) / 4.0 * 0.96;
	float esc = 0.34 * step(0.5, sombra + d * 0.7);
	if (simples > 1.5) {
		vec3 papel = mix(vec3(0.78, 0.64, 0.43), vec3(0.90, 0.78, 0.56), nivel / 4.0);
		float fora = 1.0 - smoothstep(0.30, 0.62, v.r + (n - 0.5) * 0.3);
		COLOR = vec4(mix(vec3(0.33, 0.19, 0.09), papel, step(0.02, fora)), max(floor(fora * 5.0 + d * 0.8 + 0.5) / 5.0 * 0.80, v.g > 0.5 ? 0.0 : 0.13));
		if (fora < 0.5) {
			vec4 fr = fronteira(UV * QUAD * 40.0, a, 1.1, 5.0);
			COLOR = mix(COLOR, vec4(fr.rgb * 0.85, max(fr.a, COLOR.a)), fr.a);
		}
	} else if (simples > 0.5) {
		COLOR = v.r < 0.5 ? vec4(0.20, 0.22, 0.29, 0.62) : vec4(0.05, 0.07, 0.13, v.g > 0.5 ? 0.0 : 0.36);
	} else
	{
		COLOR = mix(vec4(0.055, 0.075, 0.140, esc), vec4(bruma, alfa), step(esc, alfa));
		if (fechado < 0.4) {
			vec4 fr = fronteira(w, a, 0.16, 1.5);
			float risca = step(0.32, fract((a.x + a.y * 1.7) / 22.0));
			float q = fr.a > 0.8 ? fr.a * risca : fr.a * 0.55;
			COLOR = mix(COLOR, vec4(fr.rgb, max(q, COLOR.a)), q);
		}
	}
}
