shader_type canvas_item;

// El acabado de la pantalla de combate en la sala de un jefe: se queda con
// la luz de cada dibujo y le pone la madera, el metal y la tela de la sala.
// modo 0 = la mesa, 1 = el marco del tablero, 2 = las placas (respeta la
// letra crema), 3 = la vitrina de la tienda (respeta donde es terciopelo).

uniform int modo;
uniform vec4 luz_sala : source_color;
uniform vec4 madera : source_color;
uniform vec4 metal : source_color;
uniform vec4 tela : source_color;

const vec2 FOCO = vec2(0.642, 0.24);

void fragment() {
	vec4 base = COLOR;
	float luz = dot(base.rgb, vec3(0.30, 0.56, 0.14));
	vec3 rgb;
	if (modo == 0) {
		float foco = 1.0 - smoothstep(0.04, 0.47, length((SCREEN_UV - FOCO) * vec2(1.7, 1.0)));
		rgb = madera.rgb * (0.32 + luz * 3.1) + luz_sala.rgb * (0.025 + luz * 0.32) * foco;
	} else if (modo == 3) {
		float terciopelo = smoothstep(-0.02, 0.07, base.b - base.g) * smoothstep(0.07, 0.20, base.r - base.g);
		rgb = mix(madera.rgb * (0.32 + luz * 2.85), tela.rgb * (0.5 + luz * 2.25), terciopelo);
		rgb = mix(rgb, metal.rgb, smoothstep(0.39, 0.84, luz) * 0.76);
	} else {
		float oro = smoothstep(0.12, 0.36, base.r - base.b);
		vec3 bisel = mix(metal.rgb * 0.43, mix(metal.rgb, vec3(1.0), 0.29), pow(luz, 0.82));
		float filo = modo == 1 ? smoothstep(0.16, 0.40, luz) : smoothstep(0.25, 0.55, luz) * oro;
		rgb = mix(madera.rgb * (0.30 + luz * 2.35), bisel, filo);
		if (modo == 2) {
			float letra = smoothstep(0.70, 0.96, luz) * (1.0 - smoothstep(0.28, 0.52, base.r - base.b));
			rgb = mix(rgb, base.rgb, letra);
		}
	}
	COLOR = vec4(rgb, base.a);
}
