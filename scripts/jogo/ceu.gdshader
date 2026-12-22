shader_type canvas_item;
render_mode unshaded;
// O tempo que faz, por cima do mapa e do campo de batalha: chuva, trovoada, neve, nevão, areia, cinza e nevoeiro.
// Tudo aos quadradinhos do tamanho dos pixels de arte.

uniform vec2 tamanho = vec2(1440.0, 810.0);
uniform float ponto = 2.0;                 // quantos pixels do ecrã tem um pixel de arte
uniform vec2 desvio = vec2(0.0);           // canto do ecrã em pixels de arte, para o tempo ficar preso ao chão
uniform float tempo = 0.0;
uniform float forca = 1.0;                 // 0 a 1: entra e sai devagar
uniform int tipo = 0;                      // 1 chuva 2 trovoada 3 neve 4 nevão 5 areia 6 cinza 7 nevoeiro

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
float trama2(vec2 a) { a = mod(floor(a), 4.0); return fract(a.x / 2.0 + a.y * a.y * 0.75); }
float trama(vec2 a) { return trama2(0.5 * mod(a, 8.0)) * 0.25 + trama2(a); }

// flocos que caem em camadas: 1 onde há floco
float flocos(vec2 a, vec2 vel, float lado, float quantos, float s) {
	vec2 q = a - vel * tempo;
	vec2 c = floor(q / lado);
	if (h21(c + s) > quantos) return 0.0;
	vec2 o = floor(vec2(h21(c + s + 3.1), h21(c + s + 7.7)) * (lado - 2.0));
	o.x += floor(sin(tempo * 1.3 + h21(c) * 6.0) * 1.5);
	vec2 l = floor(q - c * lado) - o;
	return (l.x == 0.0 || (l.x == 1.0 && h21(c + 1.0) > 0.6)) && l.y == 0.0 ? 1.0 : 0.0;
}

void fragment() {
	vec2 a = floor(UV * tamanho / ponto);
	vec2 ch = floor(a + desvio);
	float d = trama(a) - 0.5;
	vec4 c = vec4(0.0);
	if (tipo == 1 || tipo == 2) {
		float q = tipo == 2 ? 0.20 : 0.12;
		c = vec4(0.10, 0.15, 0.25, tipo == 2 ? 0.34 : 0.20);
		for (int k = 0; k < 2; k++) {
			float fk = float(k);
			vec2 r = vec2(a.x + a.y * 0.28, a.y) - vec2(0.0, (520.0 + fk * 160.0) * tempo);
			vec2 cel = floor(r / vec2(5.0, 34.0));
			vec2 l = floor(r - cel * vec2(5.0, 34.0));
			if (h21(cel + fk * 31.0) < q && l.x == 2.0 && l.y < 9.0) {
				c = vec4(0.72, 0.82, 0.92, 0.50 - fk * 0.16);
			}
		}
		// salpicos no chão
		vec2 cs = floor(ch / 11.0);
		float ts = floor(tempo * 9.0 + h21(cs) * 30.0);
		if (h21(cs + ts) < q * 0.5 && floor(ch - cs * 11.0).y == 5.0 && abs(floor(ch - cs * 11.0).x - 5.0) == 1.0) {
			c = vec4(0.85, 0.92, 0.97, 0.6);
		}
		if (tipo == 2) {
			float rl = h21(vec2(floor(tempo * 0.45), 5.0));
			float ft = fract(tempo * 0.45) * 2.2;
			float cl = rl > 0.55 ? max(0.0, 1.0 - ft * 5.0) + max(0.0, 1.0 - abs(ft - 0.32) * 12.0) * 0.8 : 0.0;
			c = mix(c, vec4(0.90, 0.94, 1.0, 1.0), clamp(cl, 0.0, 1.0) * 0.45);
		}
	} else if (tipo == 3 || tipo == 4) {
		bool f = tipo == 4;
		c = vec4(0.72, 0.80, 0.92, f ? 0.26 : 0.10);
		if (f) {
			float n = ruido(vec2(ch.x / 60.0 - tempo * 2.4, ch.y / 22.0 + tempo * 0.6));
			c.a += step(0.55, n + d * 0.2) * 0.16;
		}
		vec2 v = f ? vec2(120.0, 74.0) : vec2(10.0, 30.0);
		float g = flocos(a, v, 13.0, f ? 0.55 : 0.34, 1.0) + flocos(a, v * 0.7, 9.0, f ? 0.5 : 0.24, 20.0) + flocos(a, v * 1.4, 21.0, 0.6, 50.0);
		if (g > 0.0) c = vec4(1.0, 1.0, 1.0, 0.92);
	} else if (tipo == 5) {
		float n = ruido(vec2(ch.x / 90.0 - tempo * 3.2, ch.y / 16.0 + sin(tempo * 0.4) * 2.0)) * 0.6 + ruido(vec2(ch.x / 30.0 - tempo * 6.0, ch.y / 6.0)) * 0.4;
		float niv = floor(clamp(n + d * 0.2, 0.0, 0.999) * 4.0);
		c = vec4(mix(vec3(0.62, 0.42, 0.24), vec3(0.93, 0.76, 0.50), niv / 3.0), 0.30 + niv * 0.10);
		vec2 r = a - vec2(620.0, 40.0) * tempo;
		vec2 cel = floor(r / vec2(30.0, 5.0));
		vec2 l = floor(r - cel * vec2(30.0, 5.0));
		if (h21(cel) < 0.13 && l.y == 2.0 && l.x < 8.0) c = vec4(1.0, 0.88, 0.62, 0.7);
	} else if (tipo == 6) {
		c = vec4(0.13, 0.10, 0.11, 0.30);
		if (flocos(a, vec2(7.0, 17.0), 11.0, 0.40, 1.0) > 0.0) c = vec4(0.62, 0.58, 0.58, 0.85);
		if (flocos(a, vec2(12.0, -14.0), 38.0, 0.45, 9.0) > 0.0) c = vec4(1.0, 0.55, 0.20, 0.95);
	} else if (tipo == 7) {
		float n = ruido(vec2(ch.x / 110.0 + tempo * 0.06, ch.y / 34.0)) * 0.6 + ruido(vec2(ch.x / 40.0 - tempo * 0.05, ch.y / 14.0)) * 0.4;
		float niv = floor(clamp(n * 1.2 + d * 0.22, 0.0, 0.999) * 5.0);
		c = vec4(0.80, 0.84, 0.88, 0.16 + niv * 0.105);
	}
	COLOR = vec4(c.rgb, c.a * forca);
}
