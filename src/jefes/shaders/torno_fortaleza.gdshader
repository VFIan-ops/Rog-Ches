shader_type canvas_item;

uniform float tension;
uniform float golpe;
uniform float luz_cierre;

const vec2 EJE = vec2(205.0, 79.0);

void vertex() {
	// La manivela puede sobresalir unos pixeles al girar.
	VERTEX = vec2(128.0) + (VERTEX - vec2(128.0)) * 1.16;
}

// El centro del texel del dibujo donde cae p (256 x 256).
vec2 texel(vec2 p, vec2 medida) {
	return (floor(p) + vec2(0.5)) * medida;
}

float dentro(vec2 p) {
	return (any(lessThan(p, vec2(0.0))) || any(greaterThanEqual(p, vec2(256.0)))) ? 0.0 : 1.0;
}

bool es_manivela(vec2 p) {
	return p.x >= EJE.x && p.y >= 57.0 && p.y < 137.0;
}

void fragment() {
	vec2 p = vec2(128.0) + (UV / TEXTURE_PIXEL_SIZE - vec2(128.0)) * 1.16;
	// Se levanta el contrapeso y se tensa el tramo de cadena que sale del tambor.
	float contrapeso = (1.0 - smoothstep(49.0, 100.0, p.x)) * smoothstep(78.0, 126.0, p.y);
	float eslabones = smoothstep(106.0, 115.0, p.x) * (1.0 - smoothstep(148.0, 158.0, p.x));
	eslabones *= smoothstep(43.0, 54.0, p.y) * (1.0 - smoothstep(112.0, 148.0, p.y));
	vec2 base = p + vec2(contrapeso * golpe * 3.2, tension * (contrapeso * 23.0 + eslabones * 14.0));
	vec4 torno = es_manivela(base) ? vec4(0.0) : texture(TEXTURE, texel(base, TEXTURE_PIXEL_SIZE)) * dentro(base);
	// Muestreo inverso alrededor del eje: el mango es rigido, el soporte se queda fijo.
	float angulo = tension * 1.04 + golpe * 0.12;
	float c = cos(angulo);
	float s = sin(angulo);
	vec2 mango = EJE + mat2(vec2(c, s), vec2(-s, c)) * (p - EJE);
	vec4 manivela = es_manivela(mango) ? texture(TEXTURE, texel(mango, TEXTURE_PIXEL_SIZE)) * dentro(mango) : vec4(0.0);
	float alfa = manivela.a + torno.a * (1.0 - manivela.a);
	vec3 rgb = (manivela.rgb * manivela.a + torno.rgb * torno.a * (1.0 - manivela.a)) / max(alfa, 0.001);
	float reflejo = 1.0 - smoothstep(8.0, 63.0, distance(p, EJE));
	COLOR = vec4(rgb * (1.0 + vec3(0.50, 0.29, 0.11) * reflejo * luz_cierre), alfa);
}
