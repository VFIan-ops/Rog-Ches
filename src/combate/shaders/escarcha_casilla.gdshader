shader_type canvas_item;

// La escarcha cubre la casilla: un frente que sale de una esquina y avanza a
// saltos, abriendose en laminas de cristal, con brotes finos por delante.
//   avance = 0 -> nada; 1 -> la losa de hielo entera
// Va en un Sprite2D centrado; 'lienzo' es el tamano de su textura.

uniform float avance : hint_range(0.0, 1.0) = 0.0;
uniform vec2 lienzo = vec2(64.0);
uniform float semilla = 0.0;
varying vec2 casilla_uv;
varying vec4 tinte_casilla;

void vertex() {
	casilla_uv = VERTEX / lienzo + vec2(0.5);
	tinte_casilla = COLOR;
}

void fragment() {
	vec4 hielo = texture(TEXTURE, UV) * tinte_casilla;
	vec2 p = (floor(casilla_uv * 40.0) + vec2(0.5)) / 40.0;
	float diagonal = p.x + p.y;
	float lateral = p.x - p.y;
	float esquina = min(diagonal, 2.0 - diagonal);

	float cristal = abs(fract(lateral * 5.0 + diagonal * 1.1 + semilla) - 0.5);
	float ramas = abs(fract(lateral * 3.0 - diagonal * 3.1 + semilla) - 0.5);
	float umbral = esquina * 0.84 + cristal * 0.16 + ramas * 0.08;
	float frente = avance * 1.31 - 0.035;
	float cubierto = step(umbral, frente);
	float filo = cubierto * (1.0 - smoothstep(0.015, 0.105, frente - umbral));
	float veta = cubierto * (1.0 - smoothstep(0.017, 0.060, min(cristal, ramas)));
	float reposo = 1.0 - smoothstep(0.65, 1.0, avance);
	float relieve = max(filo * 0.94, veta * 0.48 * reposo);

	float rama_fina = 1.0 - smoothstep(0.023, 0.070, min(cristal, ramas));
	float brote = rama_fina * (1.0 - cubierto) * smoothstep(-0.13, -0.02, frente - umbral);
	vec3 borde = mix(vec3(0.31, 0.69, 0.88), vec3(0.91, 0.99, 1.0), filo);
	vec3 color = mix(mix(hielo.rgb, borde, relieve), vec3(0.73, 0.96, 1.0), brote);
	COLOR = vec4(color, max(hielo.a * cubierto, brote * tinte_casilla.a));
}
