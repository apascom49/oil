shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D flame_texture : source_color, filter_linear_mipmap, repeat_disable;
varying float brightness;

void vertex() {
	float phase = dot(MODEL_MATRIX[3].xz, vec2(0.41, 0.19));
	float time = TIME + phase;
	float tip = clamp((VERTEX.y + 1.0) * 0.5, 0.0, 1.0);
	float surge = sin(time * 8.1) * 0.13 + sin(time * 15.2) * 0.07;
	VERTEX.y += tip * surge * 1.65;
	VERTEX.x += tip * tip * (sin(time * 5.2) * 0.17 + sin(time * 12.9) * 0.07);
	VERTEX.z += tip * tip * sin(time * 6.8) * 0.13;
	brightness = 1.0 + sin(time * 9.8) * 0.15 + sin(time * 18.3) * 0.07;
}

void fragment() {
	vec2 flame_uv = UV;
	flame_uv.x += sin(TIME * 12.0 + UV.y * 7.0) * 0.024 * (1.0 - UV.y);
	vec4 flame = texture(flame_texture, flame_uv);
	ALBEDO = flame.rgb;
	EMISSION = flame.rgb * brightness * 2.3;
	ALPHA = flame.a;
	ALPHA_SCISSOR_THRESHOLD = 0.43;
}
