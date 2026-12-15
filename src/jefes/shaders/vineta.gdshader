shader_type canvas_item;

// Oscurece los bordes para que la mirada vaya al centro.
void fragment() {
	COLOR = vec4(0.0, 0.0, 0.0, smoothstep(0.35, 1.0, length(UV - vec2(0.5)) * 1.45) * 0.85);
}
