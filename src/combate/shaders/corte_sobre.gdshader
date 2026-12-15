shader_type canvas_item;

uniform vec2 punto;
uniform vec2 medida;
uniform vec2 normal;
uniform float lado = 1.0;
uniform vec4 color_filo : source_color = vec4(1.0, 0.95, 0.75, 1.0);
uniform float ancho_luz = 2.0;
uniform float luz = 1.0;

void fragment() {
	// La distancia se mide en píxeles de pantalla incluso en un corte diagonal.
	float d = dot((UV - punto) * medida, normal) * lado;
	if (d < 0.0) {
		discard;
	}
	float halo = 1.0 - smoothstep(0.0, ancho_luz, d);
	float nucleo = 1.0 - smoothstep(0.0, 3.0, d);
	COLOR.rgb = mix(COLOR.rgb, mix(color_filo.rgb, vec3(1.0), nucleo * 0.65),
		(halo * 0.65 + nucleo * 0.35) * luz);
}
