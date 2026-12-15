shader_type canvas_item;

uniform float golpe;
uniform float pulso;
uniform float barrido;

void fragment() {
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	// El terciopelo no se mueve; el asiento cede en torno a la corona.
	float superficie = 1.0 - smoothstep(0.63, 1.0, length((p - vec2(130.0, 94.0)) / vec2(77.0, 94.0)));
	vec2 muestra = p + vec2(golpe * 3.0, golpe * 9.0) * superficie;
	vec4 arte = texture(TEXTURE, (floor(muestra) + vec2(0.5)) * TEXTURE_PIXEL_SIZE);
	float oro = smoothstep(0.12, 0.36, arte.r - arte.b) * superficie;
	float luz = 1.0 - smoothstep(3.0, 20.0, abs(p.x - p.y * 0.36 - mix(6.0, 201.0, barrido)));
	float gema = 1.0 - smoothstep(4.0, 12.0, distance(p, vec2(131.0, 157.0)));
	vec3 rgb = mix(arte.rgb, vec3(1.0, 0.85, 0.41), oro * luz * pulso * 0.86);
	COLOR = vec4(mix(rgb, vec3(1.0, 0.67, 0.34), gema * pulso * 0.52), arte.a);
}
