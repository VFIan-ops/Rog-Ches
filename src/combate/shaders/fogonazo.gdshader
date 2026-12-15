shader_type canvas_item;

// La pieza se llena de luz de ese color.
uniform vec4 luz : source_color = vec4(1.0);
uniform float brillo : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	COLOR.rgb = mix(COLOR.rgb, luz.rgb, brillo);
}
