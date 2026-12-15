shader_type canvas_item;
render_mode blend_add;

uniform vec4 talla;
uniform float pulso = 0.0;

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	vec2 punto = (UV / TEXTURE_PIXEL_SIZE - talla.xy) / talla.zw;
	float silueta = 1.0 - smoothstep(0.48, 1.0, length((punto - vec2(0.5)) * 2.0));
	float veta = dot(base.rgb, vec3(0.29, 0.56, 0.15));
	float surco = pow(1.0 - smoothstep(0.18, 0.43, veta), 1.5);
	float barrido = smoothstep(0.0, 0.42, punto.y + pulso * 0.48);
	COLOR = vec4(vec3(0.26, 0.91, 0.78), base.a * pulso * surco * silueta * barrido);
}
