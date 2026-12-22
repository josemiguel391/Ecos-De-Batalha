shader_type canvas_item;
render_mode unshaded;
// O chão do campo de batalha, pintado pixel a pixel: erva, colinas, mata, rio, vaus e ecos.
// Corre uma só vez por batalha (o resultado fica guardado numa imagem), por isso pode dar-se ao luxo de ser pesado.
//
// Cada pixel de arte corresponde a um ponto do campo visto de cima e inclinado:
//     arte.x = mundo.x        arte.y = mundo.y * ky - altura * alt_px

uniform vec2 origem;                       // canto da imagem, em pixels de arte
uniform vec2 tamanho = vec2(2400.0, 1200.0);
uniform vec2 campo = vec2(1800.0, 950.0);  // tamanho do campo, em passos
uniform float ky = 0.5;
uniform float alt_px = 26.0;
uniform float semente = 0.0;

uniform int n_colinas = 0;
uniform vec2 colina_pos[24];
uniform vec2 colina_raio[24];
uniform vec2 colina_rot[24];               // (cos, sen)
uniform float colina_h[24];

uniform int n_florestas = 0;
uniform vec2 floresta_pos[40];
uniform vec2 floresta_raio[40];
uniform vec2 floresta_rot[40];

uniform int n_rio = 0;
uniform vec2 rio[64];
uniform float rio_larg = 0.0;
uniform vec2 rio_lim = vec2(0.0, 0.0);     // y mínimo e máximo do leito
uniform int n_vaus = 0;
uniform vec2 vau_pos[8];
uniform float vau_raio[8];

uniform int n_clareiras = 0;
uniform vec4 clareira[2];                  // x, y, largura, altura (no campo): acampamentos, sem mata

uniform int n_lavouras = 0;
uniform vec4 lavoura[40];                  // x, y, raio x, raio y: campos lavrados à volta das aldeias

uniform int n_estrada = 0;
uniform vec2 estrada[400];                // várias estradas: um ponto com x < -9000 separa uma da outra
uniform float estrada_larg = 12.0;

// só no mapa do mundo: regiões (neve, cinza, areia, jardim, terra seca) e o mar a poente
uniform int n_regioes = 0;
uniform vec4 regiao[8];                    // x, y, raio x, raio y
uniform float regiao_tipo[8];
uniform float ha_mar = 0.0;

uniform int n_ecos = 0;
uniform vec2 eco_pos[8];
uniform float eco_raio[8];
uniform float eco_tipo[8];                 // 1 = bom, -1 = mau

float h21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = h21(i);
	float b = h21(i + vec2(1.0, 0.0));
	float c = h21(i + vec2(0.0, 1.0));
	float d = h21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

// trama de 4 x 4 para misturar dois tons aos quadradinhos, como no pixel art
float trama2(vec2 a) {
	a = floor(a);
	return fract(a.x / 2.0 + a.y * a.y * 0.75);
}
float trama(vec2 a) {
	return trama2(0.5 * a) * 0.25 + trama2(a);
}

float altura(vec2 w) {
	float h = 0.0;
	for (int i = 0; i < n_colinas; i++) {
		vec2 d = w - colina_pos[i];
		vec2 l = vec2(d.x * colina_rot[i].x + d.y * colina_rot[i].y, -d.x * colina_rot[i].y + d.y * colina_rot[i].x) / colina_raio[i];
		float d2 = dot(l, l);
		if (d2 < 1.0) {
			float f = 1.0 - d2;
			h += colina_h[i] * f * f;
		}
	}
	return min(h, 1.2);
}

// negativo fora da mata, a subir até 1 no meio
float mata_em(vec2 w) {
	float m = -1.0;
	for (int i = 0; i < n_florestas; i++) {
		vec2 d = w - floresta_pos[i];
		vec2 l = vec2(d.x * floresta_rot[i].x + d.y * floresta_rot[i].y, -d.x * floresta_rot[i].y + d.y * floresta_rot[i].x) / floresta_raio[i];
		m = max(m, 1.0 - dot(l, l));
	}
	return m;
}

// x: quanto está dentro de água (positivo = dentro) · y: de que lado do leito (0 margem de lá, 1 margem de cá)
vec2 agua_em(vec2 w) {
	if (n_rio < 2 || w.y < rio_lim.x - rio_larg - 20.0 || w.y > rio_lim.y + rio_larg + 20.0) {
		return vec2(-99.0, 0.5);
	}
	float melhor = 1e9;
	float lado = 1.0;
	for (int i = 0; i < n_rio - 1; i++) {
		vec2 p0 = rio[i];
		vec2 ab = rio[i + 1] - p0;
		float t = clamp(dot(w - p0, ab) / dot(ab, ab), 0.0, 1.0);
		vec2 q = w - (p0 + ab * t);
		float d = dot(q, q);
		if (d < melhor) {
			melhor = d;
			lado = sign(ab.x * (w.y - p0.y) - ab.y * (w.x - p0.x));
		}
	}
	float dist = sqrt(melhor);
	float meia = rio_larg * 0.5 + (ruido(w / 15.0 + 5.0) - 0.5) * 6.0;
	return vec2(meia - dist, clamp(0.5 + 0.5 * lado * dist / meia, 0.0, 1.0));
}

// distância à estrada (muito grande se não houver)
float estrada_em(vec2 w) {
	float melhor = 1e9;
	for (int i = 0; i < n_estrada - 1; i++) {
		vec2 p0 = estrada[i];
		if (p0.x < -9000.0 || estrada[i + 1].x < -9000.0) {
			continue;
		}
		vec2 ab = estrada[i + 1] - p0;
		float t = clamp(dot(w - p0, ab) / dot(ab, ab), 0.0, 1.0);
		vec2 q = w - (p0 + ab * t);
		melhor = min(melhor, dot(q, q));
	}
	return sqrt(melhor);
}

vec3 tom_erva(int n) {
	if (n <= 0) return vec3(0.141, 0.298, 0.243);
	if (n == 1) return vec3(0.208, 0.424, 0.259);
	if (n == 2) return vec3(0.243, 0.478, 0.259);
	if (n == 3) return vec3(0.286, 0.522, 0.263);
	return vec3(0.408, 0.616, 0.278);
}

vec3 tom_mata(int n) {
	if (n <= 0) return vec3(0.094, 0.196, 0.200);
	if (n == 1) return vec3(0.118, 0.247, 0.216);
	if (n == 2) return vec3(0.153, 0.310, 0.231);
	if (n == 3) return vec3(0.196, 0.373, 0.247);
	return vec3(0.255, 0.443, 0.263);
}

vec3 tom_palha(int n) {
	if (n <= 0) return vec3(0.200, 0.325, 0.224);
	if (n == 1) return vec3(0.302, 0.459, 0.247);
	if (n == 2) return vec3(0.353, 0.510, 0.251);
	if (n == 3) return vec3(0.416, 0.557, 0.263);
	return vec3(0.541, 0.647, 0.294);
}

vec3 tom5(int n, vec3 a, vec3 b, vec3 c, vec3 d, vec3 e) {
	return n <= 0 ? a : (n == 1 ? b : (n == 2 ? c : (n == 3 ? d : e)));
}

// o chão de cada região, nos mesmos cinco tons da erva
vec3 tom_chao(int t, int n) {
	if (t == 1) return tom5(n, vec3(0.455, 0.560, 0.710), vec3(0.630, 0.730, 0.840), vec3(0.770, 0.850, 0.920), vec3(0.870, 0.920, 0.965), vec3(0.965, 0.985, 1.0));
	if (t == 2) return tom5(n, vec3(0.160, 0.150, 0.175), vec3(0.235, 0.215, 0.230), vec3(0.300, 0.272, 0.275), vec3(0.365, 0.325, 0.312), vec3(0.480, 0.415, 0.365));
	if (t == 3) return tom5(n, vec3(0.600, 0.430, 0.285), vec3(0.765, 0.585, 0.365), vec3(0.860, 0.690, 0.440), vec3(0.920, 0.775, 0.520), vec3(0.975, 0.880, 0.660));
	if (t == 4) return tom5(n, vec3(0.180, 0.380, 0.260), vec3(0.265, 0.520, 0.290), vec3(0.345, 0.600, 0.315), vec3(0.440, 0.675, 0.350), vec3(0.610, 0.790, 0.430));
	if (t == 5) return tom5(n, vec3(0.355, 0.375, 0.205), vec3(0.500, 0.500, 0.260), vec3(0.610, 0.585, 0.310), vec3(0.700, 0.660, 0.375), vec3(0.830, 0.785, 0.520));
	return tom_erva(n);
}

float costa(float y) {
	return 330.0 + 110.0 * sin(y / 520.0) + 60.0 * sin(y / 190.0 + 1.0);
}

// em que socalco fica esta altura: 0 em baixo, 1 a partir de onde o terreno já conta como alto, 2 no cimo
float socalco(float h, float torto) {
	float q = h + torto;
	return step(0.3, q) + step(0.68, q);
}

void fragment() {
	vec2 a = floor(UV * tamanho) + vec2(0.5) + origem;
	// desfazer a inclinação: a que ponto do campo corresponde este pixel?
	vec2 w = vec2(a.x, a.y / ky);
	for (int i = 0; i < 6; i++) {
		w.y = (a.y + altura(w) * alt_px) / ky;
	}
	vec2 pa = floor(a);
	float h = altura(w);
	float sx = (altura(w + vec2(4.0, 0.0)) - altura(w - vec2(4.0, 0.0))) / 8.0;
	float sy = (altura(w + vec2(0.0, 4.0)) - altura(w - vec2(0.0, 4.0))) / 8.0;
	float luz = clamp(sx * 125.0 + sy * 58.0, -1.0, 1.0);    // o sol está baixo, a poente (à esquerda)
	float d = trama(pa);
	float n1 = ruido(w / 95.0 + semente);
	float n2 = ruido(w / 24.0 + semente * 1.7 + 11.0);
	float n3 = ruido(w / 9.0 + 3.0);

	int terra = 0;
	float melhor_t = 0.0;
	for (int i = 0; i < n_regioes; i++) {
		vec2 q = (w - regiao[i].xy) / regiao[i].zw;
		float fi = float(i) * 17.0;
		float de = 1.0 - dot(q, q) + (ruido(w / 150.0 + fi) - 0.5) * 0.20 + (ruido(w / 46.0 + fi) - 0.5) * 0.09 + (d - 0.5) * 0.05;
		if (de > melhor_t) {
			melhor_t = de;
			terra = int(regiao_tipo[i] + 0.5);
		}
	}
	float mar = ha_mar > 0.5 ? costa(w.y) - w.x + (n3 - 0.5) * 9.0 : -999.0;

	float fora = max(max(-w.x, w.x - campo.x), max(-w.y, w.y - campo.y));
	float borda = clamp(fora / 110.0, 0.0, 1.0);
	float m = mata_em(w);
	if (mar > -20.0 || terra == 3) {
		borda = 0.0;
	}
	bool mata = m > 0.03 + (n2 - 0.5) * 0.22 + (n3 - 0.5) * 0.1;
	float acamp = 0.0;
	for (int i = 0; i < n_clareiras; i++) {
		vec2 c = clareira[i].xy + clareira[i].zw * 0.5;
		vec2 q = (w - c) / (clareira[i].zw * 0.5);
		acamp = max(acamp, 1.0 - dot(q, q));
	}
	if (borda + (n2 - 0.5) * 0.5 > 0.3 && acamp + (n3 - 0.5) * 0.3 < 0.05) {
		mata = true;
	}

	// socalcos: a colina sobe em degraus, com um barranco escuro virado para cá e uma orla clara do lado do sol
	float torto = (n3 - 0.5) * 0.05 + (n2 - 0.5) * 0.04;
	float aqui = socalco(h, torto);
	float sul = socalco(altura(w + vec2(0.0, 6.5)), torto);
	float pe = socalco(altura(w - vec2(0.0, 4.0)), torto);
	float este = socalco(altura(w + vec2(3.0, 0.0)), torto);
	float norte = socalco(altura(w - vec2(0.0, 2.2)), torto);
	float oeste = socalco(altura(w - vec2(2.2, 0.0)), torto);

	float tom = 0.50 + (n1 - 0.5) * 0.17 + (n2 - 0.5) * 0.09 + luz * 0.44 + aqui * 0.06 - borda * 0.22;
	if (aqui > norte || aqui > oeste) {
		tom += 0.24;
	}
	if (pe > aqui) {
		tom -= 0.26;      // sombra ao pé do barranco
	}
	int nivel = int(floor(clamp(tom, 0.0, 0.999) * 5.0 + (d - 0.5) * 1.0));
	nivel = clamp(nivel, 0, 4);
	float seco = ruido(w / 80.0 + 31.0 + semente * 0.7) + (n3 - 0.5) * 0.10;
	bool palha = terra == 0 && !mata && (seco + (d - 0.5) * 0.10 > 0.70 || acamp + (n2 - 0.5) * 0.4 + (d - 0.5) * 0.2 > 0.35);
	if (acamp > 0.0) {
		borda *= 0.3;
	}
	vec3 cor = mata ? tom_mata(nivel) : (palha ? tom_palha(nivel) : tom_chao(terra, nivel));
	if (mata && terra > 0) {
		cor = mix(cor, tom_chao(terra, max(nivel - 1, 0)), terra == 4 ? 0.3 : 0.62);
	}
	if (terra == 3 && !mata) {
		// dunas: cristas compridas a brilhar do lado do sol
		float du = sin(w.x * 0.021 + w.y * 0.062 + (n1 - 0.5) * 9.0);
		cor = tom_chao(3, clamp(nivel + (du > 0.86 ? 1 : (du < -0.80 ? -1 : 0)), 0, 4));
	}
	if (terra == 2 && !mata && h21(pa + vec2(5.0, 71.0)) > 0.9975) {
		cor = vec3(0.900, 0.360, 0.130);
	}
	if (terra == 2 && !mata) {
		// fendas de lava, finas e aos bocados
		float fe = abs(ruido(w / 70.0 + 31.0) - 0.5);
		float on = ruido(w / 260.0 + 77.0);
		if (on > 0.60 && fe < 0.022) {
			cor = fe < 0.009 ? vec3(0.960, 0.520, 0.170) : vec3(0.560, 0.190, 0.110);
		} else if (on > 0.58 && fe < 0.050) {
			cor *= 0.70;
		}
	}

	// campos lavrados: leiras em riscas, umas de trigo maduro, outras de terra ou de erva tenra
	bool lavrado = false;
	if (!mata) {
		for (int i = 0; i < n_lavouras; i++) {
			vec2 q = (w - lavoura[i].xy) / lavoura[i].zw;
			float bordo = dot(q, q) + (n2 - 0.5) * 0.25;
			if (bordo < 1.0 && aqui == 0.0) {
				vec2 parcela = floor((w - lavoura[i].xy) / vec2(46.0, 30.0));
				float qual = h21(parcela + vec2(float(i) * 7.0, 3.0));
				float ang = qual > 0.5 ? w.x * 0.9 + w.y * 0.25 : w.y * 1.6 - w.x * 0.2;
				bool risca = fract(ang / 5.0) < 0.5;
				vec3 c1 = qual < 0.33 ? vec3(0.780, 0.651, 0.333) : (qual < 0.66 ? vec3(0.494, 0.380, 0.243) : vec3(0.420, 0.580, 0.271));
				vec3 c2 = qual < 0.33 ? vec3(0.682, 0.553, 0.271) : (qual < 0.66 ? vec3(0.420, 0.318, 0.204) : vec3(0.349, 0.502, 0.247));
				cor = risca ? c1 : c2;
				// sebes entre parcelas
				vec2 dentro = fract((w - lavoura[i].xy) / vec2(46.0, 30.0));
				if (dentro.x < 0.035 || dentro.y < 0.05) {
					cor = tom_chao(terra, 1);
				}
				lavrado = true;
			}
		}
	}

	if (aqui > sul) {
		// barranco: terra e pedra à vista
		cor = (n3 + (d - 0.5) * 0.5 > 0.5) ? vec3(0.333, 0.286, 0.224) : vec3(0.247, 0.224, 0.204);
		if (h21(pa + vec2(9.0, 201.0)) > 0.9) {
			cor = vec3(0.447, 0.427, 0.396);
		}
	} else if (aqui > este) {
		cor = mata ? tom_mata(max(nivel - 2, 0)) : tom_chao(terra, max(nivel - 2, 0));
	} else
	// tufos de erva, pedrinhas e flores
	if (!mata && !lavrado) {
		// tufos de erva: em cada quadradinho de 7 pixels pode nascer um, com três folhas
		vec2 cel = floor(pa / 7.0);
		float sorte = h21(cel + vec2(7.0, 113.0) + semente);
		if (sorte > (terra == 1 || terra == 3 ? 0.9 : 0.52)) {
			vec2 raiz = cel * 7.0 + 1.0 + floor(vec2(h21(cel + 3.0), h21(cel + 9.0)) * 5.0);
			vec2 l = pa - raiz;
			bool ponta = (l == vec2(0.0, -2.0)) || (l == vec2(-1.0, -1.0)) || (l == vec2(1.0, -1.0));
			bool pe_tufo = (l == vec2(0.0, 0.0)) || (l == vec2(0.0, -1.0));
			if (sorte > 0.8) {
				// tufo claro
				if (ponta) cor = palha ? tom_palha(min(nivel + 2, 4)) : tom_chao(terra, min(nivel + 2, 4));
				if (pe_tufo) cor = palha ? tom_palha(min(nivel + 1, 4)) : tom_chao(terra, min(nivel + 1, 4));
			} else if (ponta || l == vec2(0.0, 0.0)) {
				// tufo escuro, mais discreto
				cor = palha ? tom_palha(max(nivel - 1, 0)) : tom_chao(terra, max(nivel - 1, 0));
			}
		}
		// flores aos molhos: cada molho tem uma só cor
		vec2 canteiro = floor(pa / 46.0);
		float ha = h21(canteiro + vec2(53.0, 471.0) + semente);
		if (ha > (terra == 4 ? 0.35 : 0.62) && borda < 0.1 && terra != 1 && terra != 2 && terra != 3) {
			vec2 meio = canteiro * 46.0 + 8.0 + vec2(h21(canteiro + 1.0), h21(canteiro + 2.0)) * 30.0;
			vec2 dd = (pa - meio) * vec2(1.0, 1.6);
			float longe = length(dd) / (5.0 + ha * 9.0);
			if (longe < 1.0 && h21(pa + vec2(301.0, 17.0)) > 0.82 + longe * 0.14) {
				float qual = h21(canteiro + 5.0);
				cor = qual < 0.3 ? vec3(0.957, 0.925, 0.780) : (qual < 0.55 ? vec3(0.957, 0.792, 0.337) : (qual < 0.8 ? vec3(0.890, 0.580, 0.650) : vec3(0.640, 0.560, 0.860)));
			}
		}
	} else {
		float t3 = h21(pa + vec2(91.0, 5.0));
		if (t3 > 0.985) {
			cor = tom_mata(min(nivel + 1, 4));
		}
	}

	// ecos: o chão muda de cor e há um anel pontilhado à volta
	for (int i = 0; i < n_ecos; i++) {
		float de = distance(w, eco_pos[i]);
		float r = eco_raio[i];
		if (de < r) {
			float f = smoothstep(r, r * 0.55, de);
			if (eco_tipo[i] > 0.0) {
				cor = mix(cor, vec3(0.812, 0.725, 0.357), 0.16 * f);
				if (h21(pa + vec2(11.0, 77.0)) > 0.994) {
					cor = vec3(0.969, 0.855, 0.467);
				}
			} else {
				cor = mix(cor, vec3(0.330, 0.270, 0.400), 0.34 * f);
				if (h21(pa + vec2(11.0, 77.0)) > 0.992) {
					cor = vec3(0.210, 0.180, 0.260);
				}
			}
		}
		if (abs(de - r) < 0.95) {
			float ang = atan(w.y - eco_pos[i].y, w.x - eco_pos[i].x);
			if (fract(ang * r / 7.0) < 0.5) {
				cor = eco_tipo[i] > 0.0 ? vec3(0.914, 0.776, 0.380) : vec3(0.561, 0.431, 0.698);
			}
		}
	}

	// estrada de terra batida, com as bordas comidas pela erva e dois sulcos de rodas
	if (n_estrada > 1) {
		float de = estrada_em(w) + (n3 - 0.5) * 5.0 + (n2 - 0.5) * 3.0;
		float meia = estrada_larg * 0.5;
		if (de < meia + 2.5 && de + (d - 0.5) * 3.0 < meia) {
			float barro = 0.5 + (n2 - 0.5) * 0.5 + luz * 0.3;
			cor = barro + (d - 0.5) * 0.5 > 0.5 ? vec3(0.659, 0.561, 0.384) : vec3(0.565, 0.475, 0.325);
			if (terra == 1) {
				cor = mix(cor, vec3(0.62, 0.66, 0.74), 0.55);
			} else if (terra == 2) {
				cor *= 0.72;
			}
			if (abs(de - meia * 0.45) < 0.9 && h21(pa + vec2(77.0, 3.0)) > 0.25) {
				cor = vec3(0.443, 0.369, 0.263);
			}
			if (h21(pa + vec2(41.0, 99.0)) > 0.975) {
				cor = vec3(0.737, 0.706, 0.639);
			}
		} else if (de < meia + 2.5 && !mata) {
			cor = terra == 0 ? tom_palha(clamp(nivel, 1, 3)) : tom_chao(terra, clamp(nivel - 1, 1, 3));
		}
	}

	// rio
	vec2 ag = agua_em(w);
	if (ag.x > 0.0) {
		float vau = 0.0;
		for (int i = 0; i < n_vaus; i++) {
			vau = max(vau, 1.0 - distance(w, vau_pos[i]) / vau_raio[i]);
		}
		float prof = clamp(ag.x / (rio_larg * 0.5), 0.0, 1.0);
		float risca = ruido(vec2(a.x / 22.0, a.y / 2.3) + semente);
		float risca2 = ruido(vec2(a.x / 8.0 + 40.0, a.y / 1.4));
		vec3 funda = vec3(0.122, 0.290, 0.400);
		vec3 media = vec3(0.169, 0.396, 0.518);
		vec3 rasa = vec3(0.247, 0.541, 0.604);
		cor = prof + (d - 0.5) * 0.3 > 0.55 ? funda : (prof + (d - 0.5) * 0.2 > 0.2 ? media : rasa);
		// o céu do fim da tarde espelhado: pêssego junto à margem de lá, lilás do lado de cá
		if (risca > 0.60) {
			float v = ag.y + (risca2 - 0.5) * 0.5;
			if (n_regioes > 0) {
				cor = v < 0.4 ? vec3(0.420, 0.700, 0.770) : vec3(0.255, 0.520, 0.640);
			} else
			cor = v < 0.34 ? vec3(0.949, 0.698, 0.478) : (v < 0.66 ? vec3(0.878, 0.502, 0.541) : vec3(0.561, 0.455, 0.690));
		} else if (risca > 0.54) {
			cor = media;
		}
		if (risca2 > 0.80 && risca > 0.5 && prof > 0.25) {
			cor = vec3(1.0, 0.953, 0.812);
		}
		if (vau > 0.0) {
			// vau: água baixa, areia e pedras à vista
			float f = clamp(vau * 3.0, 0.0, 1.0);
			vec3 baixa = (n3 + (d - 0.5) * 0.4 > 0.55) ? vec3(0.373, 0.659, 0.627) : vec3(0.498, 0.722, 0.647);
			if (risca > 0.62) {
				baixa = vec3(0.850, 0.930, 0.900);
			}
			float pedra = h21(floor(pa / 2.0) + 4.0);
			if (pedra > 0.90) {
				baixa = pedra > 0.96 ? vec3(0.420, 0.440, 0.470) : vec3(0.640, 0.640, 0.610);
			}
			if (f + (d - 0.5) * 0.6 > 0.5) {
				cor = baixa;
			}
		}
		// sombra da margem de lá sobre a água
		if (agua_em(w - vec2(0.0, 3.5)).x <= 0.0) {
			cor = vec3(0.090, 0.212, 0.310);
		}
	} else {
		if (ag.x > -5.0) {
			// margem: lama e areia
			float f = -ag.x / 5.0;
			if (f + (d - 0.5) * 0.7 < 0.75) {
				cor = n3 > 0.5 ? vec3(0.725, 0.627, 0.416) : vec3(0.561, 0.478, 0.306);
			}
		}
		// barranco: a margem de lá cai a pique para a água
		if (agua_em(w + vec2(0.0, 3.0)).x > 0.0) {
			cor = vec3(0.290, 0.227, 0.180);
		}
	}

	// o mar: fundo ao longe, turquesa junto à costa, linhas de espuma e uma praia
	if (mar > 0.0) {
		float on = ruido(vec2(a.x / 30.0, a.y / 3.0) + 9.0);
		float on2 = ruido(vec2(a.x / 9.0 + 50.0, a.y / 1.6));
		float pr = mar + (d - 0.5) * 34.0 + (n2 - 0.5) * 40.0;
		cor = pr > 190.0 ? vec3(0.090, 0.215, 0.345) : (pr > 100.0 ? vec3(0.115, 0.290, 0.425) : (pr > 44.0 ? vec3(0.165, 0.410, 0.525) : (pr > 14.0 ? vec3(0.255, 0.560, 0.610) : vec3(0.440, 0.720, 0.700))));
		if (on > 0.66) {
			cor = mix(cor, vec3(0.62, 0.80, 0.88), on2 > 0.62 ? 0.65 : 0.22);
		}
		float espuma = mar + (n2 - 0.5) * 16.0;
		if (abs(espuma - 5.0) < 1.9 || (abs(espuma - 17.0) < 1.1 && on2 > 0.42) || (abs(espuma - 31.0) < 0.9 && on2 > 0.6)) {
			cor = vec3(0.900, 0.965, 0.960);
		}
		if (terra == 1 && h21(floor(pa / vec2(13.0, 6.0))) > 0.93 && n3 > 0.42) {
			cor = n3 > 0.7 ? vec3(1.0) : vec3(0.800, 0.890, 0.950);
		}
	} else if (mar > -24.0 && ag.x <= 0.0) {
		float f = -mar + (d - 0.5) * 9.0;
		if (f < 20.0) {
			cor = f < 5.0 ? vec3(0.660, 0.560, 0.390) : (n3 > 0.55 ? vec3(0.900, 0.810, 0.590) : vec3(0.830, 0.725, 0.500));
			if (terra == 1) {
				cor = mix(cor, vec3(0.80, 0.86, 0.93), 0.6);
			}
		}
	}

	// limite do campo: um risco discreto
	if (abs(fora) < 0.75 && fract((a.x + a.y) / 6.0) < 0.5 && ag.x <= 0.0 && mar < 0.0) {
		cor *= 0.78;
	}
	COLOR = vec4(cor, 1.0);
}
