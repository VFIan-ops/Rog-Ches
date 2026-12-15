shader_type canvas_item;

uniform float tintineo;
uniform float luz;

void fragment() {
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	float cadena = 1.0 - smoothstep(0.62, 1.0, length((p - vec2(108.0, 142.0)) / vec2(83.0, 45.0)));
	vec2 muestra = p + vec2(3.0, -6.0) * cadena * tintineo;
	vec4 arte = texture(TEXTURE, (floor(muestra) + vec2(0.5)) * TEXTURE_PIXEL_SIZE);
	float cierre = 1.0 - smoothstep(8.0, 68.0, distance(p, vec2(108.0, 145.0)));
	float vela = 1.0 - smoothstep(12.0, 73.0, distance(p, vec2(205.0, 156.0)));
	vec3 rgb = mix(arte.rgb, vec3(0.73, 0.46, 1.0), luz * max(cierre * 0.43, vela * 0.28));
	COLOR = vec4(rgb, arte.a);
}
