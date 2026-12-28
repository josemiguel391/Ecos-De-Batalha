shader_type canvas_item;
render_mode unshaded;
// O olhar final sobre a imagem já composta: claridade à volta das luzes, cor do ar de cada terra e calor a tremer.

uniform float brilho = 0.5;                // quanto a luz transborda
uniform vec3 ar = vec3(1.0);               // cor do ar
uniform float sat = 1.0;
uniform float contraste = 1.0;
uniform float calor = 0.0;                 // ar a tremer, no deserto e na cinza
uniform float ligado = 1.0;
uniform float grao = 1.0;                  // quantos pixels do ecrã tem um ponto do desenho
uniform float noite = 0.0;                 // 0 dia, 1 noite fechada (só na batalha)
uniform int n_luzes = 0;
uniform vec3 luz[64];                      // x, y, raio em pontos desta imagem
uniform vec2 tam_ecra = vec2(720.0, 405.0);
uniform vec4 sol = vec4(1.0, 0.86, 0.62, 0.0);      // a luz que entra de lado: cor e força
uniform sampler2D liso : filter_linear, repeat_disable;

vec3 clara(vec2 uv) {
	vec3 c = texture(liso, uv).rgb;
	float l = max(c.r, max(c.g, c.b));
	return c * smoothstep(0.70, 1.0, l);
}

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE * grao;
	vec2 uv = UV;
	if (calor * ligado > 0.01) {
		float k = calor * smoothstep(0.95, 0.15, UV.y);
		uv.x += floor(sin(UV.y / px.y * 0.21 + TIME * 3.1) * sin(UV.y / px.y * 0.047 - TIME * 1.3) * k * 1.4 + 0.5) * px.x;
	}
	vec3 c = texture(TEXTURE, uv).rgb;
	float aceso = 1.0;
	if (noite > 0.01) {
		vec2 p = floor(UV * tam_ecra / max(grao, 1.0)) * max(grao, 1.0);
		float k = 0.0;
		for (int i = 0; i < n_luzes; i++) {
			vec2 d = (p - luz[i].xy) * vec2(1.0, 1.55);
			float f = max(0.0, 1.0 - length(d) / luz[i].z);
			k += f * f * (3.0 - 2.0 * f) * 0.95;
		}
		k = min(k, 1.25);
		// a luz cai aos degraus, com uma trama entre eles
		vec2 g = floor(p / max(grao, 1.0));
		float tr = fract(g.x * 0.5 + g.y * g.y * 0.75) - 0.5;
		k = floor(k * 7.0 + tr * 0.9 + 0.5) / 7.0;
		float lum = dot(c, vec3(0.30, 0.59, 0.11));
		vec3 lua = mix(vec3(lum), c, 0.45) * vec3(0.27, 0.36, 0.62) + vec3(0.006, 0.010, 0.030);
		vec3 fogo = mix(vec3(lum), c, 0.22 + 0.36 * clamp(k, 0.0, 1.0)) * mix(vec3(0.96, 0.52, 0.26), vec3(1.40, 1.00, 0.60), clamp(k, 0.0, 1.0));
		float vivo = step(0.985, c.r) * step(c.b + 0.18, c.r);     // chamas não escurecem
		c = mix(c, mix(lua, fogo, clamp(max(k, vivo), 0.0, 1.0)), min(noite, 1.0));
		aceso = mix(1.0, clamp(max(k, vivo), 0.06, 1.0), min(noite, 1.0));
	}
	if (ligado > 0.5) {
		vec3 b = vec3(0.0);
		b += clara(uv + px * vec2(2.5, 0.5)) + clara(uv + px * vec2(-2.5, -0.5)) + clara(uv + px * vec2(0.5, 2.5)) + clara(uv + px * vec2(-0.5, -2.5));
		b += 0.6 * (clara(uv + px * vec2(5.5, 4.5)) + clara(uv + px * vec2(-5.5, 4.5)) + clara(uv + px * vec2(5.5, -4.5)) + clara(uv + px * vec2(-5.5, -4.5)));
		c += b / 6.4 * brilho * aceso * (1.0 - c * 0.7);
		// os verdes puxam para o quente, para nada parecer relva de plástico
		float ve = clamp((c.g - max(c.r, c.b)) * 2.4, 0.0, 1.0);
		c = mix(c, vec3(c.r + 0.10 * ve, c.g * (1.0 - 0.05 * ve), c.b * (1.0 - 0.06 * ve)), 0.9);
		// o sol entra pelo canto de cima, à esquerda; do lado oposto o ar é mais frio
		float en = clamp(1.0 - (UV.x * 0.62 + UV.y * 0.55), 0.0, 1.0);
		c = mix(c, c * (vec3(1.0) + sol.rgb * 0.34 * en) + sol.rgb * 0.045 * en, sol.a);
		c *= mix(vec3(1.0), vec3(0.90, 0.95, 1.05), (1.0 - en) * 0.55 * sol.a);
		float l = dot(c, vec3(0.30, 0.59, 0.11));
		c = mix(vec3(l), c, sat);
		c = (c - 0.5) * contraste + 0.5;
		// sombras puxadas para o frio, luzes para o quente
		c *= mix(vec3(0.90, 0.97, 1.13), vec3(1.05, 1.01, 0.93), smoothstep(0.08, 0.62, l));
		c *= ar;
	}
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
