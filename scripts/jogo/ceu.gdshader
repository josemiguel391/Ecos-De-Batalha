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
		bool tr = tipo == 2;
		c = vec4(0.09, 0.13, 0.21, tr ? 0.36 : 0.20);
		// neblina rasteira que passa com a chuva
		float ne = ruido(vec2(ch.x / 150.0 - tempo * 0.55, ch.y / 46.0 + tempo * 0.10)) * 0.65 + ruido(vec2(ch.x / 52.0 - tempo * 0.9, ch.y / 19.0)) * 0.35;
		float nn = floor(clamp((ne - 0.42) * 2.2 + d * 0.12, 0.0, 0.999) * 5.0) / 5.0;
		c = mix(c, vec4(0.62, 0.70, 0.76, 0.42), nn * 0.42);
		// círculos na água e no chão molhado, com a coroa de gotas no meio
		vec2 lado = vec2(17.0, 11.0);
		for (int k = 0; k < 2; k++) {
			vec2 cc = ch + float(k) * vec2(8.0, 5.0);
			vec2 cel = floor(cc / lado);
			float fase = tempo * 1.7 + h21(cel + float(k) * 9.0) * 17.0;
			float vez = floor(fase);
			float x = fract(fase);
			if (h21(cel + vez * 3.7 + float(k) * 5.0) < (tr ? 0.42 : 0.28) && x < 0.62) {
				vec2 meio = vec2(5.0 + h21(cel + vez) * 7.0, 3.5 + h21(cel + vez + 4.0) * 4.0);
				vec2 l = cc - cel * lado - floor(meio);
				float r = length(l * vec2(1.0, 1.9));
				float rr = x * 8.0;
				if (abs(r - rr) < 0.62) c = vec4(0.80, 0.88, 0.92, 0.50 * (1.0 - x / 0.62));
				if (x < 0.16 && l.y < 0.0 && l.y > -4.0 && abs(l.x) == floor(-l.y * 0.6)) c = vec4(0.92, 0.97, 1.0, 0.85);
			}
		}
		// três cortinas de chuva, da mais funda para a mais perto
		for (int k = 0; k < 3; k++) {
			float fk = float(k);
			float incl = 0.24 + (tr ? 0.16 : 0.0) + fk * 0.03;
			vec2 cl = vec2(4.0 + fk * 3.0, 26.0 + fk * 18.0);
			vec2 r = vec2(a.x + a.y * incl, a.y - (430.0 + fk * 230.0) * tempo);
			float col = floor(r.x / cl.x);
			r.y += h21(vec2(col, fk * 7.0)) * 90.0;
			vec2 cel = vec2(col, floor(r.y / cl.y));
			vec2 l = vec2(floor(r.x - cel.x * cl.x), r.y - cel.y * cl.y);
			float comp = 6.0 + fk * 6.0;
			float hh = h21(cel + fk * 31.0);
			if (hh < (tr ? 0.30 : 0.19) - fk * 0.035 && l.x == floor(hh * 60.0 - floor(hh * 60.0 / cl.x) * cl.x) && l.y < comp) {
				float al = (0.22 + fk * 0.13) * (0.35 + 0.65 * l.y / comp);
				c = vec4(mix(c.rgb, vec3(0.80, 0.88, 0.94), 0.85), max(c.a, al + 0.12));
			}
		}
		if (tr) {
			// relâmpago: um clarão, e às vezes o raio inteiro
			float sl = floor(tempo * 0.36);
			float rl = h21(vec2(sl, 5.0));
			float ft = fract(tempo * 0.36) * 2.8;
			float cl = rl > 0.45 ? max(0.0, 1.0 - ft * 4.0) + max(0.0, 1.0 - abs(ft - 0.34) * 11.0) * 0.8 : 0.0;
			c = mix(c, vec4(0.84, 0.90, 1.0, 1.0), clamp(cl, 0.0, 1.0) * 0.40);
			if (rl > 0.62 && cl > 0.12) {
				vec2 ec = tamanho / ponto;
				float fim = ec.y * (0.45 + 0.35 * h21(vec2(sl, 8.0)));
				float px0 = ec.x * (0.15 + 0.7 * h21(vec2(sl, 11.0)));
				float dz = (ruido(vec2(a.y / 17.0, sl)) - 0.5) * 44.0 + (ruido(vec2(a.y / 5.0, sl + 9.0)) - 0.5) * 13.0;
				float dx = abs(a.x - px0 - dz);
				float ra = a.y > fim * 0.35 && a.y < fim * 0.72 ? abs(a.x - px0 - dz * 0.4 - (a.y - fim * 0.35) * (h21(vec2(sl, 2.0)) > 0.5 ? 0.8 : -0.8) - (ruido(vec2(a.y / 6.0, sl + 30.0)) - 0.5) * 16.0) : 99.0;
				if (a.y < fim) {
					if (dx < 1.2 || ra < 0.7) c = vec4(1.0, 1.0, 1.0, cl);
					else if (dx < 5.0) c = mix(c, vec4(0.70, 0.82, 1.0, 0.75), (1.0 - dx / 5.0) * cl * 0.8);
				}
			}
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
