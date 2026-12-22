shader_type canvas_item;
render_mode unshaded;
// O chão do mapa do mundo, pintado aos pedaços. Lê o relevo, as costas, as regiões, as matas e os rios
// das imagens feitas por ferramentas/mundo.py e transforma-os em pixel art.

uniform vec2 origem;                       // canto deste pedaço, em pixels de arte
uniform vec2 tamanho = vec2(1024.0, 512.0);
uniform vec2 mundo = vec2(19200.0, 14400.0);
uniform float ky = 0.5;
uniform sampler2D terra_liso : filter_linear, repeat_disable;
uniform sampler2D terra_duro : filter_nearest, repeat_disable;
uniform sampler2D relevo : filter_linear, repeat_disable;

uniform int n_estrada = 0;
uniform vec2 estrada[200];                 // várias estradas: um ponto com x < -9000 separa uma da outra
uniform float estrada_larg = 14.0;
uniform int n_lavouras = 0;
uniform vec4 lavoura[12];
uniform float inverno = 0.0;                // neve no chão das terras temperadas, de 0 a 1
uniform int n_vaus = 0;
uniform vec2 vau_pos[4];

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
	a = mod(floor(a), 4.0);       // o desenho repete-se de 4 em 4: assim não se perde precisão longe do canto
	return fract(a.x / 2.0 + a.y * a.y * 0.75);
}
float trama(vec2 a) {
	return trama2(0.5 * mod(a, 8.0)) * 0.25 + trama2(a);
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
	if (t == 6) return tom5(n, vec3(0.150, 0.330, 0.235), vec3(0.225, 0.470, 0.255), vec3(0.300, 0.565, 0.275), vec3(0.420, 0.660, 0.310), vec3(0.620, 0.790, 0.400));
	if (t == 7) return tom5(n, vec3(0.375, 0.350, 0.190), vec3(0.530, 0.490, 0.245), vec3(0.640, 0.590, 0.310), vec3(0.735, 0.680, 0.380), vec3(0.850, 0.800, 0.530));
	return tom_erva(n);
}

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


vec3 tom_rocha(int t, int n) {
	if (t == 1) return tom5(n, vec3(0.240, 0.265, 0.370), vec3(0.350, 0.385, 0.490), vec3(0.480, 0.520, 0.610), vec3(0.640, 0.680, 0.750), vec3(0.930, 0.960, 1.0));
	if (t == 2) return tom5(n, vec3(0.095, 0.085, 0.105), vec3(0.150, 0.135, 0.150), vec3(0.215, 0.190, 0.200), vec3(0.310, 0.265, 0.255), vec3(0.440, 0.370, 0.330));
	if (t == 3) return tom5(n, vec3(0.360, 0.225, 0.170), vec3(0.510, 0.330, 0.225), vec3(0.655, 0.445, 0.290), vec3(0.790, 0.575, 0.380), vec3(0.910, 0.740, 0.530));
	if (t == 5 || t == 7) return tom5(n, vec3(0.270, 0.215, 0.180), vec3(0.400, 0.325, 0.260), vec3(0.530, 0.440, 0.345), vec3(0.670, 0.570, 0.445), vec3(0.830, 0.745, 0.590));
	return tom5(n, vec3(0.195, 0.185, 0.215), vec3(0.300, 0.285, 0.300), vec3(0.420, 0.395, 0.385), vec3(0.560, 0.525, 0.480), vec3(0.735, 0.695, 0.615));
}

void fragment() {
	vec2 a = floor(UV * tamanho) + vec2(0.5) + origem;
	vec2 w = vec2(a.x, a.y / ky);
	vec2 pa = floor(a);
	float d = trama(pa);
	float n1 = ruido(w / 95.0 + 7.0);
	float n2 = ruido(w / 24.0 + 22.0);
	float n3 = ruido(w / 9.0 + 3.0);
	vec3 li = texture(terra_liso, w / mundo).rgb * 255.0;
	float costa = (li.r - 128.0) * 4.0 + (n3 - 0.5) * 9.0 + (n2 - 0.5) * 10.0;
	float rio = li.b - 128.0 + (n3 - 0.5) * 5.0;
	// a região lê-se um bocado ao lado, para as fronteiras ficarem esfiapadas
	vec2 torto = (vec2(ruido(w / 60.0 + 40.0), ruido(w / 60.0 + 90.0)) - 0.5) * 150.0 + (vec2(n3, ruido(w / 9.0 + 60.0)) - 0.5) * 60.0;
	int aqui = int(texture(terra_duro, w / mundo).g * 255.0 / 15.0 + 0.5) % 8;
	int terra = int(texture(terra_duro, (w + torto) / mundo).g * 255.0 / 15.0 + 0.5) % 8;
	if (aqui == 2 || terra == 2) {
		terra = int(texture(terra_duro, (w + torto * 0.16) / mundo).g * 255.0 / 15.0 + 0.5) % 8;      // a terra queimada acaba direita, nas serras
	}
	bool mata = texture(terra_duro, (w + (vec2(n2, ruido(w / 24.0 + 70.0)) - 0.5) * 34.0) / mundo).g * 255.0 / 15.0 > 7.5;
	vec3 re = texture(relevo, w / mundo).rgb;
	float luz = (re.r - 0.502) * 2.0;

	float tom = 0.50 + luz * 0.80 + (n1 - 0.5) * 0.15 + (n2 - 0.5) * 0.09 + (n3 - 0.5) * 0.05;
	int nivel = clamp(int(floor(clamp(tom, 0.0, 0.999) * 5.0 + (d - 0.5) * 1.0)), 0, 4);
	bool rocha = re.b + (n3 - 0.5) * 0.34 + (n2 - 0.5) * 0.20 + (d - 0.5) * 0.12 > 0.56;
	float seco = ruido(w / 80.0 + 36.0) + (n3 - 0.5) * 0.10;
	bool palha = terra == 0 && !mata && seco + (d - 0.5) * 0.10 > 0.66;
	vec3 cor = mata ? tom_mata(nivel) : (palha ? tom_palha(nivel) : tom_chao(terra, nivel));
	if (mata && terra > 0) {
		cor = mix(cor, tom_chao(terra, max(nivel - 1, 0)), (terra == 4 || terra == 6) ? 0.3 : (terra == 2 ? 0.94 : 0.62));
	}
	if (rocha && !mata) {
		// bancadas de pedra: riscas que seguem a encosta
		float ris = ruido(vec2(w.x / 26.0, w.y / 5.0) + 5.0);
		cor = tom_rocha(terra, clamp(nivel + (ris > 0.68 ? 1 : (ris < 0.30 ? -1 : 0)), 0, 4));
	} else if (terra == 3 && !mata) {
		float du = sin(w.x * 0.021 + w.y * 0.062 + (n1 - 0.5) * 9.0);
		cor = tom_chao(3, clamp(nivel + (du > 0.88 ? 1 : (du < -0.84 ? -1 : 0)), 0, 4));
	} else if (terra == 2 && !mata) {
		if (h21(pa + vec2(5.0, 71.0)) > 0.9975) {
			cor = vec3(0.900, 0.360, 0.130);
		}
		float fe = abs(ruido(w / 70.0 + 31.0) - 0.5);
		float on = ruido(w / 260.0 + 77.0);
		if (on > 0.60 && fe < 0.022) {
			cor = fe < 0.009 ? vec3(0.960, 0.520, 0.170) : vec3(0.560, 0.190, 0.110);
		} else if (on > 0.58 && fe < 0.050) {
			cor *= 0.70;
		}
	}

	bool lavrado = false;
	if (!mata && !rocha) {
		for (int i = 0; i < n_lavouras; i++) {
			vec2 q = (w - lavoura[i].xy) / lavoura[i].zw;
			if (dot(q, q) + (n2 - 0.5) * 0.25 < 1.0) {
				float gira = fract(lavoura[i].x * 0.0137) * 1.1 - 0.55;
				vec2 wl = (w - lavoura[i].xy + (n2 - 0.5) * 5.0) * mat2(vec2(cos(gira), sin(gira)), vec2(-sin(gira), cos(gira)));
				float fila = floor(wl.y / 34.0);
				vec2 parcela = vec2(floor(wl.x / (40.0 + 26.0 * h21(vec2(fila, lavoura[i].y))) + fila * 0.37), fila);
				float qual = h21(parcela + lavoura[i].xy * 0.01);
				float ang = qual > 0.5 ? wl.x * 0.95 : wl.y * 1.5;
				bool risca = fract(ang / 5.0) < 0.5;
				vec3 c1 = qual < 0.33 ? vec3(0.780, 0.651, 0.333) : (qual < 0.66 ? vec3(0.494, 0.380, 0.243) : vec3(0.420, 0.580, 0.271));
				vec3 c2 = qual < 0.33 ? vec3(0.682, 0.553, 0.271) : (qual < 0.66 ? vec3(0.420, 0.318, 0.204) : vec3(0.349, 0.502, 0.247));
				cor = (risca ? c1 : c2) * (1.0 + luz * 0.35);
				vec2 dentro = vec2(fract(wl.x / (40.0 + 26.0 * h21(vec2(fila, lavoura[i].y))) + fila * 0.37), fract(wl.y / 34.0));
				if (dentro.x < 0.04 || dentro.y < 0.06) {
					cor = tom_chao(terra, 1);
				}
				lavrado = true;
			}
		}
	}

	if (!mata && !lavrado && !rocha) {
		vec2 cel = floor(pa / 7.0);
		float sorte = h21(cel + vec2(14.0, 120.0));
		if (sorte > (terra == 1 || terra == 3 ? 0.9 : 0.52)) {
			vec2 raiz = cel * 7.0 + 1.0 + floor(vec2(h21(cel + 3.0), h21(cel + 9.0)) * 5.0);
			vec2 l = pa - raiz;
			bool ponta = (l == vec2(0.0, -2.0)) || (l == vec2(-1.0, -1.0)) || (l == vec2(1.0, -1.0));
			bool pe_tufo = (l == vec2(0.0, 0.0)) || (l == vec2(0.0, -1.0));
			if (sorte > 0.8) {
				if (ponta) cor = palha ? tom_palha(min(nivel + 2, 4)) : tom_chao(terra, min(nivel + 2, 4));
				if (pe_tufo) cor = palha ? tom_palha(min(nivel + 1, 4)) : tom_chao(terra, min(nivel + 1, 4));
			} else if (ponta || l == vec2(0.0, 0.0)) {
				cor = palha ? tom_palha(max(nivel - 1, 0)) : tom_chao(terra, max(nivel - 1, 0));
			}
		}
		vec2 canteiro = floor(pa / 46.0);
		float ha = h21(canteiro + vec2(60.0, 478.0));
		if (ha > (terra == 4 ? 0.35 : 0.62) && terra != 1 && terra != 2 && terra != 3) {
			vec2 meio = canteiro * 46.0 + 8.0 + vec2(h21(canteiro + 1.0), h21(canteiro + 2.0)) * 30.0;
			vec2 dd = (pa - meio) * vec2(1.0, 1.6);
			float longe = length(dd) / (5.0 + ha * 9.0);
			if (longe < 1.0 && h21(pa + vec2(301.0, 17.0)) > 0.82 + longe * 0.14) {
				float qual = h21(canteiro + 5.0);
				cor = qual < 0.3 ? vec3(0.957, 0.925, 0.780) : (qual < 0.55 ? vec3(0.957, 0.792, 0.337) : (qual < 0.8 ? vec3(0.890, 0.580, 0.650) : vec3(0.640, 0.560, 0.860)));
			}
		}
	}

	// o pormenor de cada terra: seixos, gretas, ondas na areia, neve soprada, cinza ao vento
	if (!mata && !lavrado && !rocha) {
		vec2 cs = floor(pa / 5.0);
		float se = h21(cs + vec2(31.0, 7.0));
		float zona_s = ruido(w / 130.0 + 55.0);
		if (se > 0.955 - 0.05 * step(0.62, zona_s) && terra != 1) {
			vec2 ls = pa - cs * 5.0 - 0.5;
			float tm = se > 0.985 ? 3.0 : 2.0;
			if (ls.x < tm && ls.y < tm - 1.0) cor = tom_rocha(terra, ls.y < 1.0 ? 4 : 3);
			else if (ls.x < tm && ls.y < tm) cor = tom_rocha(terra, 1);
		}
		if ((terra == 5 || terra == 7) && zona_s > 0.66) {
			float gr = min(abs(ruido(w / 15.0 + 12.0) - 0.5), abs(ruido(w / 19.0 + 71.0) - 0.5));
			if (gr < 0.018) cor = tom_chao(terra, 0);
		}
		if (terra == 1) {
			float so = sin(w.x * 0.05 + w.y * 0.11 + n1 * 8.0);
			if (so > 0.93 && n2 > 0.4) cor = tom_chao(1, 4);
			else if (so < -0.95 && n2 > 0.45) cor = tom_chao(1, 1);
		}
		if (terra == 2 && zona_s > 0.55 && n3 > 0.78) cor = mix(cor, vec3(0.62, 0.58, 0.56), 0.35);
		if ((terra == 0 || terra == 4 || terra == 6) && zona_s < 0.30 && n3 > 0.62 + (d - 0.5) * 0.2) cor = tom_chao(terra, max(nivel - 1, 0)) * vec3(0.94, 1.03, 0.98);
	}

	// ribeiros: fios de água que descem das serras
	float rib = re.g + (n3 - 0.5) * 0.18;
	if (rib > 0.42 && rio < -6.0) {
		cor = terra == 1 ? vec3(0.600, 0.740, 0.860) : (terra == 2 ? vec3(0.180, 0.170, 0.220) : (rib > 0.62 ? vec3(0.260, 0.520, 0.620) : vec3(0.360, 0.620, 0.670)));
		if (n3 > 0.70 && terra != 2) {
			cor = vec3(0.720, 0.880, 0.900);
		}
	} else if (rib > 0.34 && rio < -6.0 && terra != 1) {
		cor *= 0.84;
	}

	if (n_estrada > 1) {
		float de = estrada_em(w) + (n3 - 0.5) * 5.0 + (n2 - 0.5) * 3.0;
		float meia = estrada_larg * 0.5;
		if (de < meia + 2.5 && de + (d - 0.5) * 3.0 < meia) {
			float barro = 0.5 + (n2 - 0.5) * 0.5 + luz * 0.3;
			cor = barro + (d - 0.5) * 0.5 > 0.5 ? vec3(0.659, 0.561, 0.384) : vec3(0.565, 0.475, 0.325);
			if (terra == 1) {
				cor = mix(cor, vec3(0.62, 0.66, 0.74), 0.55);
			} else if (terra == 2) {
				cor *= 0.78;
			}
			if (abs(de - meia * 0.45) < 0.9 && h21(pa + vec2(77.0, 3.0)) > 0.25) {
				cor = vec3(0.443, 0.369, 0.263);
			}
			if (h21(pa + vec2(41.0, 99.0)) > 0.975) {
				cor = vec3(0.737, 0.706, 0.639);
			}
		}
	}

	if (inverno > 0.01 && terra != 1 && terra != 2 && terra != 3 && terra != 6) {
		float cai = n1 * 0.50 + n2 * 0.32 + n3 * 0.18 + (d - 0.5) * 0.10;
		float lim = 0.98 - inverno * (terra == 5 ? 0.45 : 0.68);
		float luz = dot(cor, vec3(0.34, 0.45, 0.21));
		if (cai > lim) {
			vec3 nv = cai > lim + 0.20 ? vec3(0.770, 0.815, 0.880) : (cai > lim + 0.07 ? vec3(0.695, 0.750, 0.835) : vec3(0.590, 0.655, 0.755));
			cor = mix(nv, nv * (0.72 + luz * 0.8), 0.45);
		} else {
			cor = mix(cor, vec3(luz * 0.95, luz * 0.92, luz * 0.86), 0.35 * inverno);
		}
	}

	if (rio > 0.0) {
		float vau = 0.0;
		for (int i = 0; i < n_vaus; i++) {
			vau = max(vau, 1.0 - distance(w, vau_pos[i]) / 70.0);
		}
		float risca = ruido(vec2(a.x / 22.0, a.y / 2.3));
		float risca2 = ruido(vec2(a.x / 8.0 + 40.0, a.y / 1.4));
		cor = rio + (d - 0.5) * 9.0 > 17.0 ? vec3(0.122, 0.290, 0.400) : (rio + (d - 0.5) * 6.0 > 6.0 ? vec3(0.169, 0.396, 0.518) : vec3(0.247, 0.541, 0.604));
		if (risca > 0.60) {
			cor = risca2 < 0.5 ? vec3(0.420, 0.700, 0.770) : vec3(0.255, 0.520, 0.640);
		}
		if (terra == 1 && n2 > 0.55) {
			cor = mix(cor, vec3(0.80, 0.89, 0.95), 0.7);
		} else if (risca2 > 0.80 && risca > 0.5 && rio > 8.0) {
			cor = vec3(1.0, 0.953, 0.812);
		}
	} else if (rio > -6.0) {
		cor = terra == 1 ? vec3(0.700, 0.780, 0.860) : (terra == 2 ? vec3(0.130, 0.115, 0.125) : (n3 > 0.5 ? vec3(0.725, 0.627, 0.416) : vec3(0.561, 0.478, 0.306)));
	}

	float mar = -costa;
	if (mar > 0.0) {
		float on = ruido(vec2(a.x / 30.0, a.y / 3.0) + 9.0);
		float on2 = ruido(vec2(a.x / 9.0 + 50.0, a.y / 1.6));
		float pr = mar + (d - 0.5) * 34.0 + (n2 - 0.5) * 40.0 + (n1 - 0.5) * 60.0;
		bool quente = terra == 6;
		cor = pr > 330.0 ? vec3(0.090, 0.215, 0.345) : (pr > 180.0 ? vec3(0.115, 0.290, 0.425) : (pr > 84.0 ? (quente ? vec3(0.150, 0.450, 0.540) : vec3(0.165, 0.410, 0.525)) : (pr > 26.0 ? (quente ? vec3(0.270, 0.680, 0.680) : vec3(0.255, 0.560, 0.610)) : (quente ? vec3(0.560, 0.860, 0.790) : vec3(0.440, 0.720, 0.700)))));
		if (on > 0.66) {
			cor = mix(cor, vec3(0.62, 0.80, 0.88), on2 > 0.62 ? 0.65 : 0.22);
		}
		if (quente && pr > 26.0 && pr < 90.0 && n2 > 0.74 && n1 > 0.5 && n3 > 0.4) {
			cor = n3 > 0.7 ? vec3(0.640, 0.430, 0.430) : vec3(0.250, 0.500, 0.470);      // recifes
		}
		float espuma = mar + (n2 - 0.5) * 16.0;
		if (abs(espuma - 5.0) < 1.9 || (abs(espuma - 17.0) < 1.1 && on2 > 0.42) || (abs(espuma - 31.0) < 0.9 && on2 > 0.6)) {
			cor = vec3(0.900, 0.965, 0.960);
		}
		if (terra == 1 && h21(floor(pa / vec2(13.0, 6.0))) > 0.93 && n3 > 0.42 && mar < 420.0) {
			cor = n3 > 0.7 ? vec3(1.0) : vec3(0.800, 0.890, 0.950);
		}
	} else if (mar > -24.0 && rio <= 0.0) {
		float f = -mar + (d - 0.5) * 9.0;
		if (rocha) {
			cor = f < 7.0 ? tom_rocha(terra, 0) : cor;
		} else if (f < 20.0) {
			cor = f < 5.0 ? vec3(0.660, 0.560, 0.390) : (n3 > 0.55 ? vec3(0.900, 0.810, 0.590) : vec3(0.830, 0.725, 0.500));
			if (terra == 1) {
				cor = mix(cor, vec3(0.80, 0.86, 0.93), 0.6);
			}
		}
	}
	COLOR = vec4(cor, 1.0);
}
