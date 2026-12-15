shader_type canvas_item;

// La boca de Tabula Possesum cuando devuelve una pieza: la magia morada
// pasa a oro y la madera se queda como esta.

void fragment() {
	vec4 c = COLOR;
	if (c.b > c.g * 1.3 && c.r > c.g * 1.3) {
		float luz = max(c.r, c.b);
		c.rgb = vec3(luz, luz * 0.72, luz * 0.20);
	}
	COLOR = c;
}
