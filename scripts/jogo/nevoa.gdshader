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
	} else if (simples > 0.5) {
		COLOR = v.r < 0.5 ? vec4(0.20, 0.22, 0.29, 0.62) : vec4(0.05, 0.07, 0.13, v.g > 0.5 ? 0.0 : 0.36);
	} else
	COLOR = mix(vec4(0.055, 0.075, 0.140, esc), vec4(bruma, alfa), step(esc, alfa));
}
