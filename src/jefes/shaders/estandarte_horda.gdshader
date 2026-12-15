shader_type canvas_item;

uniform float golpe = 0.0;
uniform float fase = 0.0;

void vertex() {
	// El margen permite que la tela rebase su silueta de reposo.
	VERTEX = vec2(128.0) + (VERTEX - vec2(128.0)) * 1.14;
}

void fragment() {
	vec2 p = vec2(128.0) + (UV / TEXTURE_PIXEL_SIZE - vec2(128.0)) * 1.14;
	float arriba = smoothstep(97.0, 157.0, p.x) * (1.0 - smoothstep(70.0, 101.0, p.y));
	float abajo = smoothstep(86.0, 124.0, p.x) * smoothstep(185.0, 232.0, p.y);
	float suelta = max(arriba, abajo);
	float madera = (1.0 - smoothstep(67.0, 122.0, p.x)) * (1.0 - smoothstep(36.0, 156.0, p.y));
	float ondula = sin(p.x * 0.10 - fase * 19.0);
	vec2 tela = vec2(ondula * 11.0, cos(p.x * 0.076 - fase * 18.0) * 13.0) * suelta;
	vec2 estacas = vec2(sin(fase * 44.0) * 5.2, sin(fase * 32.0) * 1.6) * madera;
	vec2 muestra = p + (tela + estacas) * golpe;
	if (all(greaterThanEqual(muestra, vec2(0.5))) && all(lessThanEqual(muestra, vec2(255.5)))) {
		vec4 arte = texture(TEXTURE, muestra * TEXTURE_PIXEL_SIZE);
		COLOR = vec4(arte.rgb * (1.0 + ondula * 0.12 * golpe * suelta), arte.a);
	} else {
		COLOR = vec4(0.0);
	}
}
