shader_type canvas_item;
render_mode unshaded;
// O mar das batalhas navais: ondas que correm com o vento, em pixel art.

uniform vec2 canto = vec2(0.0);
uniform vec2 tamanho = vec2(720.0, 405.0);
uniform vec2 campo = vec2(2600.0, 850.0);
uniform vec2 vento = vec2(1.0, 0.0);
uniform float tempo = 0.0;
uniform float bravo = 1.0;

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

void fragment() {
	vec2 a = floor(UV * tamanho) + floor(canto);
	float t = floor(tempo * 8.0) / 8.0;
	vec2 v = vec2(vento.x, vento.y * 0.5);
	vec2 c = a - v * t * 9.0;
	float d = trama(a) - 0.5;
	float g = ruido(a / vec2(210.0, 90.0) + 4.0);
	float n = ruido(vec2(c.x / 46.0, c.y / 11.0)) * 0.6 + ruido(vec2(c.x / 17.0 + t * 0.15, c.y / 5.0)) * 0.4;
	float tom = g * 0.5 + n * 0.5 + d * 0.13;
	vec3 cor = tom < 0.36 ? vec3(0.070, 0.190, 0.320) : (tom < 0.50 ? vec3(0.095, 0.250, 0.385) : (tom < 0.63 ? vec3(0.130, 0.320, 0.450) : vec3(0.180, 0.400, 0.510)));
	float cr = ruido(vec2(c.x / 28.0 + 9.0, c.y / 2.6));
	float cr2 = ruido(vec2(c.x / 9.0 + 50.0, c.y / 1.6 + t * 0.4));
	if (cr > 0.74) {
		cor = mix(cor, vec3(0.45, 0.68, 0.78), cr2 > 0.6 ? 0.75 : 0.28);
	}
	// carneirinhos: cristas brancas, mais quando o mar está bravo
	if (n > 0.86 - bravo * 0.08 && cr2 > 0.55) {
		cor = vec3(0.88, 0.95, 0.96);
	}
	vec2 fora = max(-a, a - campo);
	float f = max(fora.x, fora.y);
	if (f > 0.0) {
		cor *= f > 30.0 + d * 40.0 ? 0.62 : 0.80;
	}
	COLOR = vec4(cor, 1.0);
}
