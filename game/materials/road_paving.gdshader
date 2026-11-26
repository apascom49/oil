shader_type spatial;

uniform sampler2D paving_albedo : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec2 texture_scale = vec2(1.0);
uniform vec2 texture_offset = vec2(0.0);
uniform bool cut_alpha = false;
uniform float roughness = 0.85;
uniform vec2 sweep_direction = vec2(1.0, 0.0);
uniform float sweep_front = 0.0;
varying vec2 world_xz;

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	if (dot(world_xz, sweep_direction) > sweep_front) {
		discard;
	}
	vec4 sample_color = texture(paving_albedo, UV * texture_scale + texture_offset) * tint;
	if (cut_alpha && sample_color.a < 0.45) {
		discard;
	}
	ALBEDO = sample_color.rgb;
	ROUGHNESS = roughness;
}
