shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec4 crop_color : source_color = vec4(0.89, 0.72, 0.32, 1.0);
uniform float model_height = 0.53;
varying float stem_height;
varying vec2 field_position;

void vertex() {
	stem_height = clamp(VERTEX.y / max(model_height, 0.01), 0.0, 1.0);
	field_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float ears = smoothstep(0.04, 0.9, stem_height);
	float shade = mix(0.66, 1.06, ears);
	float variation = 1.0 + 0.045 * sin(field_position.x * 2.1 + field_position.y * 1.6);
	ALBEDO = crop_color.rgb * shade * variation;
}
