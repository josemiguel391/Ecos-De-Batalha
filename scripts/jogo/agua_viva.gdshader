shader_type canvas_item;
render_mode unshaded;
// O que mexe por cima do chão já pintado: brilhos do sol na água, ondas a chegar à praia, a corrente dos rios,
// o vento a passar na erva e nas searas, e a lava a respirar.

uniform vec2 mundo = vec2(19200.0, 14400.0);
uniform float ky = 0.5;
uniform sampler2D terra : filter_linear, repeat_disable;
uniform sampler2D terra_duro : filter_nearest, repeat_disable;
uniform float dia = 1.0;                   // 1 ao meio-dia, 0 de noite
uniform float vento = 0.0;                 // para onde sopra
uniform float t = 0.0;
uniform float erupcao = 0.0;               // o Monte Brasa em erupção: só mexe na terra queimada
uniform vec2 brasa = vec2(6540.0, 3960.0);
uniform vec3 cidades[8];                    // cidades da terra queimada: a lava passa-lhes ao lado (x, y, raio)
uniform int n_cidades = 0;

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

void fragment() {
	vec2 a = floor(UV * vec2(mundo.x, mundo.y * ky)) + 0.5;
	vec2 w = vec2(a.x, a.y / ky);
	vec3 li = texture(terra, w / mundo).rgb * 255.0;
	float costa = (li.r - 128.0) * 4.0;
	float rio = li.b - 128.0;
	COLOR = vec4(0.0);
	if (costa < 4.0) {
		float fundo = clamp(-costa / 330.0, 0.0, 1.0);
		// rede de luz que o sol desenha na água baixa
		float c1 = ruido(w / 21.0 + vec2(t * 0.35, t * 0.22));
		float c2 = ruido(w / 17.0 - vec2(t * 0.28, -t * 0.31) + 40.0);
		float rede = 1.0 - smoothstep(0.0, 0.07, abs(c1 - c2));
		float br = rede * (1.0 - fundo) * 0.30;
		// ondas compridas ao largo
		float on = sin(dot(w, vec2(cos(vento), sin(vento) * 0.8)) * 0.050 - t * 1.1 + ruido(w / 160.0) * 9.0);
		br += smoothstep(0.90, 1.0, on) * 0.13 * (0.35 + fundo) * step(0.35, ruido(w / vec2(46.0, 9.0) + t * 0.15));
		// centelhas
		float ce = h21(floor(a / 2.0) + floor(t * 3.0) * 7.0);
		br += step(0.9985, ce) * step(0.62, ruido(w / 90.0 + t * 0.1)) * 0.85;
		vec3 cor = mix(vec3(0.62, 0.74, 1.0), vec3(1.0, 0.97, 0.84), dia);
		// a espuma chega à praia e recua
		float vai = -costa + ruido(w / 34.0 + 9.0) * 16.0;
		float o1 = fract(t * 0.10 + ruido(w / 260.0) * 2.0);
		float esp = smoothstep(3.0, 0.0, abs(vai - (52.0 - 50.0 * o1))) * smoothstep(0.0, 0.25, o1) * (1.0 - smoothstep(0.80, 1.0, o1));
		COLOR = vec4(cor, clamp(br * mix(0.45, 1.0, dia) + esp * 0.62 * mix(0.55, 1.0, dia), 0.0, 0.9));
		if (rio > 0.0 && costa > -4.0) COLOR.a *= 0.4;
	} else if (rio > 2.0) {
		float r1 = ruido(vec2(w.x / 40.0 - t * 0.9, w.y / 7.0 + ruido(w / 30.0) * 2.0));
		COLOR = vec4(0.86, 0.95, 1.0, step(0.74, r1) * 0.30 * mix(0.5, 1.0, dia));
	} else {
		int rg = int(texture(terra_duro, w / mundo).g * 255.0 / 15.0 + 0.5);
		bool mata = rg > 7;
		rg = rg % 8;
		if (rg == 2 && !mata) {
			vec2 q = w;
			float fe = abs(ruido(q / 70.0 + 31.0) - 0.5);
			float zo = ruido(q / 260.0 + 77.0);
			// em erupção as fendas abrem-se em rios de lava, tanto mais largos quanto mais perto do monte
			float perto = erupcao * clamp(1.25 - length((w - brasa) * vec2(1.0, 1.25)) / 2600.0, 0.0, 1.0);
			for (int i = 0; i < n_cidades; i++) perto *= smoothstep(cidades[i].z, cidades[i].z + 120.0, length(w - cidades[i].xy));
			vec2 co = w - brasa;
			if (abs(co.x) < 262.0 && co.y < 20.0 && co.y > -520.0) perto = 0.0;       // o próprio monte
			float larg = mix(0.0, 0.105, perto) * (0.55 + 0.9 * ruido(q / 41.0 + 5.0));
			if (perto > 0.02 && zo > mix(0.60, 0.30, perto) && fe < larg) {
				float k = 1.0 - fe / larg;
				float anda = ruido(vec2(q.x / 24.0 + t * 0.35, q.y / 17.0 + t * 0.22));
				float crosta = step(0.52, ruido(q / vec2(11.0, 8.0) - t * 0.10) + (1.0 - k) * 0.35 - anda * 0.2);
				vec3 quente = mix(vec3(0.93, 0.27, 0.07), vec3(1.0, 0.86, 0.38), floor(clamp(k * 0.9 + anda * 0.45 - 0.2, 0.0, 1.0) * 4.0) / 4.0);
				COLOR = vec4(mix(quente, vec3(0.20, 0.08, 0.07), crosta * 0.85), k < 0.16 ? 0.75 : 1.0);
				if (k < 0.16) COLOR.rgb = vec3(0.16, 0.07, 0.06);
			} else if (zo > 0.60 && fe < 0.020) {
				float pu = 0.5 + 0.5 * sin(t * 1.6 + ruido(q / 120.0) * 12.0);
				float corre = ruido(q / 13.0 + vec2(t * 0.5, t * 0.3));
				COLOR = vec4(1.0, 0.78, 0.30, (0.10 + 0.34 * pu * corre) * (1.0 - fe / 0.020));
			}
		} else if (rg != 3 && rg != 1) {
			// rajadas: uma risca clara que corre pela erva e pelas copas
			vec2 dv = vec2(cos(vento), sin(vento));
			float s = dot(w, dv) * 0.0045 - t * 0.33 + ruido(w / 300.0) * 2.2;
			float raj = smoothstep(0.86, 1.0, sin(s * 6.283)) * ruido(w / vec2(60.0, 34.0) - dv * t * 1.6);
			raj *= step(0.45, fract(a.x * 0.5 + floor(a.y) * 0.25));
			COLOR = vec4(1.0, 0.98, 0.72, raj * (mata ? 0.13 : 0.17) * dia);
		} else if (rg == 3) {
			// areia que rasteja ao vento
			vec2 dv = vec2(cos(vento), sin(vento));
			float p = ruido(vec2(dot(w, dv) / 70.0 - t * 1.5, dot(w, vec2(-dv.y, dv.x)) / 7.0));
			COLOR = vec4(1.0, 0.93, 0.74, smoothstep(0.80, 0.95, p) * 0.22 * (0.4 + 0.6 * dia));
		} else {
			float ce = h21(floor(a) + floor(t * 2.0) * 13.0);
			COLOR = vec4(1.0, 1.0, 1.0, step(0.9992, ce) * 0.9 * dia);      // a neve a cintilar
		}
	}
}
