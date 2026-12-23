// Um campo de cultivo, feito de leiras inteiras: cada uma tem a sua cultura, sebes ou muros à volta e altura.
// As leiras da beira ficam de pousio, para o campo se desfazer na erva em vez de acabar cortado.
// Precisa de h21(), ruido() e tom_chao() já definidos. Devolve true se o ponto é cultivado (e muda a cor).
bool leira(vec2 w, vec4 l, vec2 pa, float d, int terra, int nivel, inout vec3 cor) {
	vec2 r = w - l.xy;
	if (abs(r.x) > l.z * 1.45 || abs(r.y) > l.w * 1.45) return false;
	float gira = fract(l.x * 0.0137) * 0.9 - 0.45;
	mat2 mr = mat2(vec2(cos(gira), sin(gira)), vec2(-sin(gira), cos(gira)));
	vec2 torce = (vec2(ruido(w / 37.0 + 5.0), ruido(w / 37.0 + 45.0)) - 0.5) * 13.0;
	vec2 wl = (r + torce) * mr;
	float alt = 40.0 + 12.0 * h21(l.yx + 3.0);
	float fila = floor(wl.y / alt);
	float larg = 50.0 + 34.0 * h21(vec2(fila, l.y));
	float sx = wl.x / larg + fila * 0.37;
	float col = floor(sx);
	vec2 dn = vec2(fract(sx) * larg, fract(wl.y / alt) * alt);
	vec2 cw = mr * vec2((col + 0.5 - fila * 0.37) * larg, (fila + 0.5) * alt);
	float raio = length(cw / l.zw);
	float q1 = h21(vec2(col, fila) + l.xy * 0.013);
	float q2 = h21(vec2(fila, col) * 1.7 + l.xy * 0.021);
	if (raio + (q2 - 0.5) * 0.22 > 0.98) return false;
	float bx = min(dn.x, larg - dn.x);
	float by = min(dn.y, alt - dn.y);
	float pw = h21(pa + 0.5);
	bool quente = terra == 3 || terra == 5 || terra == 6;

	// o caminho de terra que separa as leiras, e a sebe ou o muro em cima dele
	float b = min(bx, by);
	float ao_longo = bx < by ? wl.y : wl.x;
	float tosco = ruido(w / 6.0 + 17.0);
	if (b < 1.9 + tosco * 1.2) {
		float troco = h21(vec2(floor(ao_longo / 23.0), fila + col * 3.0) + l.yx * 0.01);
		if (troco < 0.30) {
			cor = mix(vec3(0.470, 0.376, 0.250), cor, 0.35 + 0.4 * step(0.6, pw));       // só um trilho pisado
		} else if (quente || terra == 1 || terra == 7) {
			float p = h21(floor(vec2(ao_longo / 3.0, b * 2.0)));                          // muro de pedra solta
			cor = mix(vec3(0.42, 0.39, 0.36), vec3(0.76, 0.71, 0.62), p) * (b > 1.5 ? 0.62 : 1.0);
		} else {
			cor = tosco > 0.60 ? vec3(0.392, 0.545, 0.224) : (tosco > 0.42 ? vec3(0.235, 0.376, 0.165) : vec3(0.130, 0.228, 0.130));
		}
		return true;
	}
	// o que está encostado à sebe apanha a sombra dela
	float som = (dn.y < 5.0 || dn.x < 4.0) ? 0.80 : 1.0;
	bool pousio = raio > 0.66 + 0.30 * q2 || q1 > 0.90;
	if (pousio) {
		vec3 e = tom_chao(terra, clamp(nivel + (pw > 0.72 ? 1 : (pw < 0.2 ? -1 : 0)), 0, 4));
		cor = mix(cor, e, 0.75) * mix(1.0, som, 0.7);
		if (h21(pa + vec2(77.0, 5.0)) > 0.975 && terra != 1) cor = q2 < 0.35 ? vec3(0.93, 0.89, 0.72) : (q2 < 0.7 ? vec3(0.86, 0.34, 0.27) : vec3(0.93, 0.78, 0.34));
		return true;
	}
	float t = q2 > 0.5 ? wl.x : wl.y * 1.35;
	float u = q2 > 0.5 ? wl.y * 1.35 : wl.x;
	float v5 = fract(t / 5.0) * 5.0;
	vec3 solo = q1 * 7.0 - floor(q1 * 7.0) < 0.5 ? vec3(0.445, 0.335, 0.215) : vec3(0.505, 0.385, 0.245);
	if (quente) solo = mix(solo, vec3(0.690, 0.520, 0.330), 0.55);
	vec3 c = solo;
	if (q1 < 0.30) {
		// trigo maduro: em pé, com a frente à sombra e a espiga a apanhar o sol
		float ond = ruido(w / 19.0 + 31.0);
		c = mix(vec3(0.745, 0.590, 0.255), vec3(0.905, 0.765, 0.385), clamp(ond * 1.3 - 0.15, 0.0, 1.0));
		if (v5 < 1.2) c *= 0.84;
		if (pw > 0.86) c = vec3(0.965, 0.870, 0.540);
		if (alt - dn.y < 6.5) c = pw > 0.5 ? vec3(0.560, 0.410, 0.180) : vec3(0.650, 0.490, 0.215);
	} else if (q1 < 0.44) {
		// lavrado de fresco: rego e lomba
		c = v5 < 1.4 ? solo * 0.66 : (v5 < 2.6 ? solo * 1.24 : solo * (0.95 + 0.1 * pw));
	} else if (q1 < 0.58) {
		// rebentos: linhas verdes em terra escura
		c = v5 < 2.2 ? mix(vec3(0.350, 0.520, 0.205), vec3(0.545, 0.710, 0.310), step(0.55, pw)) : (v5 < 3.2 ? solo * 0.72 : solo);
	} else if (q1 < 0.68) {
		// couves, uma a uma
		vec2 g = vec2(fract(t / 6.0), fract(u / 6.0)) * 6.0 - 2.5;
		float dc = length(g);
		c = dc < 1.1 ? vec3(0.690, 0.800, 0.490) : (dc < 2.3 ? (g.x + g.y < 0.0 ? vec3(0.440, 0.620, 0.330) : vec3(0.275, 0.445, 0.250)) : (g.y > 0.0 && dc < 3.2 ? solo * 0.68 : solo));
	} else if (q1 < 0.79) {
		if (quente || q2 > 0.6) {
			// vinha: cepas em fila, com estacas
			c = v5 < 2.6 ? (pw > 0.62 ? vec3(0.505, 0.625, 0.225) : vec3(0.255, 0.400, 0.170)) : (v5 < 3.8 ? solo * 0.66 : solo * 1.10);
			if (v5 < 1.0 && fract(u / 9.0) < 0.12) c = vec3(0.790, 0.655, 0.460);
		} else {
			// alfazema
			c = v5 < 1.2 ? vec3(0.330, 0.440, 0.260) : (pw > 0.55 ? vec3(0.800, 0.580, 0.800) : vec3(0.560, 0.400, 0.600));
		}
	} else {
		// ceifado: restolho e medas de palha
		c = pw > 0.7 ? vec3(0.860, 0.760, 0.480) : (v5 < 1.5 ? vec3(0.660, 0.550, 0.320) : vec3(0.770, 0.660, 0.395));
		vec2 cel = floor(vec2(wl.x, wl.y) / 17.0);
		vec2 g = vec2(wl.x, wl.y) - (cel + 0.5) * 17.0;
		if (h21(cel + 9.0) > 0.45) {
			float meia = (g.y + 6.0) * 0.55;
			if (g.y > -6.0 && g.y < 4.0 && abs(g.x) < meia) c = g.x < -0.6 ? vec3(0.965, 0.850, 0.500) : (g.x < 1.5 ? vec3(0.845, 0.690, 0.340) : vec3(0.590, 0.440, 0.200));
			else if (g.x > 0.0 && g.x < 8.0 && g.y > 1.5 && g.y < 4.5) c *= 0.66;
		}
	}
	cor = c * som * (0.86 + 0.07 * float(nivel));
	return true;
}
