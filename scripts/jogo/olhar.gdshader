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
	if (ligado > 0.5) {
		vec3 b = vec3(0.0);
		b += clara(uv + px * vec2(2.5, 0.5)) + clara(uv + px * vec2(-2.5, -0.5)) + clara(uv + px * vec2(0.5, 2.5)) + clara(uv + px * vec2(-0.5, -2.5));
		b += 0.6 * (clara(uv + px * vec2(5.5, 4.5)) + clara(uv + px * vec2(-5.5, 4.5)) + clara(uv + px * vec2(5.5, -4.5)) + clara(uv + px * vec2(-5.5, -4.5)));
		c += b / 6.4 * brilho * (1.0 - c * 0.7);
		float l = dot(c, vec3(0.30, 0.59, 0.11));
		c = mix(vec3(l), c, sat);
		c = (c - 0.5) * contraste + 0.5;
		// sombras puxadas para o frio, luzes para o quente
		c *= mix(vec3(0.95, 0.98, 1.06), vec3(1.04, 1.01, 0.95), smoothstep(0.15, 0.8, l));
		c *= ar;
	}
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
