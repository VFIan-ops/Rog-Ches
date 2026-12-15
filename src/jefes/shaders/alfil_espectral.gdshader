shader_type canvas_item;

uniform float corte = 1.0;
varying float opacidad;

void vertex() {
	opacidad = COLOR.a;
}

void fragment() {
	vec2 uv = UV;
	float cola = smoothstep(0.60, 1.0, uv.y);
	uv.x -= sin(TIME * 1.6 + uv.y * 3.0) * 0.03 * cola;
	vec4 pieza = texture(TEXTURE, uv);
	float tono = dot(pieza.rgb, vec3(0.2126, 0.7152, 0.0722));
	float gris = mix(0.40, 0.94, tono);
	COLOR = vec4(vec3(gris), pieza.a * opacidad * step(UV.y, corte));
}
