shader_type canvas_item;

// =========================================================
//  UNA PIEZA CONGELADA, encima de su propio dibujo (vale para todas).
//    congelacion = 0 -> la pieza tal cual; 1 -> un bloque de hielo
//    rotura      = 0 -> entero; 1 -> resquebrajado (antes de romperse)
//  El hielo sube desde los pies: asi se lee "se esta congelando" y no "le
//  han puesto un filtro azul". El azul multiplica el brillo del dibujo, no lo
//  sustituye, y cada bando tiene el suyo: se sigue viendo de quien es.
// =========================================================

uniform float congelacion : hint_range(0.0, 1.0) = 0.0;
uniform float rotura : hint_range(0.0, 1.0) = 0.0;
uniform vec4 color_hielo : source_color = vec4(0.42, 0.72, 1.0, 1.0);
uniform vec4 color_escarcha : source_color = vec4(0.90, 0.98, 1.0, 1.0);
uniform float tinte : hint_range(0.0, 1.0) = 0.76;
uniform float escarcha : hint_range(0.0, 1.0) = 0.85;
uniform float escala_veta = 13.0;
uniform float velocidad_brillo = 0.45;
uniform float borde : hint_range(0.0, 1.0) = 0.55;
// Las casillas llevan el mismo barrido por encima del dibujo del tablero.
uniform float opacidad_casilla : hint_range(0.0, 1.0) = 0.0;

float hash12(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash12(i);
	float b = hash12(i + vec2(1.0, 0.0));
	float c = hash12(i + vec2(0.0, 1.0));
	float d = hash12(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	// por COLOR: conserva el tinte que ya lleve la pieza (veneno, oro...)
	vec4 col = texture(TEXTURE, UV) * COLOR;
	if (col.a < 0.004) {
		COLOR = col;
	} else {
		float altura = 1.0 - UV.y;
		float frente = smoothstep(altura, altura + 0.25, congelacion * 1.25);

		float n1 = ruido(UV * escala_veta);
		float n2 = ruido(UV * escala_veta * 2.6 + vec2(7.3, 1.9));
		float vetas = smoothstep(0.54, 0.86, n1 * 0.65 + n2 * 0.35) * frente * escarcha;

		// el suelo de 0.70 evita que una pieza oscura se vuelva mas oscura
		float gris = dot(col.rgb, vec3(0.299, 0.587, 0.114));
		vec3 frio = color_hielo.rgb * (0.70 + 0.55 * gris);
		vec3 rgb = mix(col.rgb, frio, frente * tinte);
		rgb = mix(rgb, color_escarcha.rgb * (0.5 + 0.65 * gris), vetas);

		// el filo de la silueta brilla
		float filo = smoothstep(0.75, 0.16, col.a) * frente * borde;
		rgb = mix(rgb, color_escarcha.rgb, filo);

		// grietas: donde el ruido vale medio, cada vez mas anchas
		if (rotura > 0.001) {
			float campo = n1 * 0.6 + n2 * 0.4;
			float ancho = 0.012 + 0.055 * rotura;
			float grieta = (1.0 - smoothstep(0.0, ancho, abs(campo - 0.5))) * frente * rotura;
			rgb = mix(rgb, color_escarcha.rgb, grieta * 0.85);
			rgb = mix(rgb, rgb * 0.45, smoothstep(0.35, 0.0, abs(campo - 0.5)) * rotura * frente * 0.35);
		}

		// un destello la recorre en diagonal: el hielo vive mientras espera
		float barrido = fract((UV.x + UV.y) * 0.5 - TIME * velocidad_brillo);
		rgb += smoothstep(0.90, 1.0, barrido) * frente * 0.35;

		float alfa = col.a;
		if (opacidad_casilla > 0.0) {
			alfa *= frente * opacidad_casilla;
		}
		COLOR = vec4(rgb, alfa);
	}
}
