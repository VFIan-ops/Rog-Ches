shader_type canvas_item;

uniform float alzado;
uniform float pulso;
uniform float barrido;

const vec2 PUNTA = vec2(84.0, 237.0);

void vertex() {
	VERTEX = vec2(128.0) + (VERTEX - vec2(128.0)) * 1.34;
}

bool es_escudo(vec2 p) {
	// El corte sigue la junta oscura entre el escudo y las estacas del dibujo.
	float canto = 160.0 - clamp(p.y - 118.0, 0.0, 48.0) * 0.40;
	canto -= clamp(p.y - 166.0, 0.0, 30.0) * 0.46;
	canto -= max(p.y - 196.0, 0.0) * 0.70;
	return p.x < canto;
}

// El centro del texel del dibujo donde cae p (256 x 256).
vec2 texel(vec2 p, vec2 medida) {
	return (floor(p) + vec2(0.5)) * medida;
}

float dentro(vec2 p) {
	return (any(lessThan(p, vec2(0.0))) || any(greaterThanEqual(p, vec2(256.0)))) ? 0.0 : 1.0;
}

void fragment() {
	vec2 p = vec2(128.0) + (UV / TEXTURE_PIXEL_SIZE - vec2(128.0)) * 1.34;
	vec4 base = es_escudo(p) ? vec4(0.0) : texture(TEXTURE, texel(p, TEXTURE_PIXEL_SIZE)) * dentro(p);
	float sombra = (1.0 - smoothstep(0.26, 1.0, length((p - vec2(95.0, 217.0)) / vec2(78.0, 32.0)))) * alzado * 0.53;
	// La punta sube y la cara se acorta un poco al quedar levantada.
	vec2 relieve = mix(vec2(1.0), vec2(1.04, 0.89), alzado);
	vec2 q = PUNTA + (p - PUNTA - vec2(-5.0, -40.0) * alzado) / relieve;
	vec4 escudo = es_escudo(q) ? texture(TEXTURE, texel(q, TEXTURE_PIXEL_SIZE)) * dentro(q) : vec4(0.0);
	float franja = 1.0 - smoothstep(3.0, 27.0, abs(q.y + (q.x - 84.0) * 0.55 - mix(2.0, 246.0, barrido)));
	vec3 acero = mix(escudo.rgb, vec3(0.64, 0.77, 0.89), alzado * 0.10 + pulso * franja * 0.48);
	float fondo = base.a + sombra * (1.0 - base.a);
	float alfa = escudo.a + fondo * (1.0 - escudo.a);
	vec3 rgb = acero * escudo.a + (base.rgb * base.a + vec3(0.03, 0.04, 0.06) * sombra * (1.0 - base.a)) * (1.0 - escudo.a);
	COLOR = vec4(rgb / max(alfa, 0.001), alfa);
}
