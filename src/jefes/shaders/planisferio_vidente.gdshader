shader_type canvas_item;

uniform float angulo;
uniform float pulso;

void fragment() {
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	vec2 centro = vec2(108.0, 133.0);
	vec2 disco = p - centro;
	// Solo gira la carta bajo el aro de laton. El pergamino y el engaste siguen quietos.
	float mascara = 1.0 - smoothstep(77.0, 85.0, length(disco));
	float fase = -angulo * mascara;
	float c = cos(fase);
	float s = sin(fase);
	vec2 muestra = centro + mat2(vec2(c, s), vec2(-s, c)) * disco;
	vec4 arte = texture(TEXTURE, (floor(muestra) + vec2(0.5)) * TEXTURE_PIXEL_SIZE);
	float amatista = 1.0 - smoothstep(13.0, 27.0, distance(p, vec2(201.0, 39.0)));
	float veta = smoothstep(0.16, 0.64, arte.b);
	float reflejo = mascara * 0.25 + amatista * (0.32 + veta * 0.63);
	COLOR = vec4(mix(arte.rgb, vec3(0.70, 0.57, 1.0), reflejo * pulso), arte.a);
}
