shader_type spatial;
render_mode cull_disabled;

uniform sampler2D building_albedo : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float roughness : hint_range(0.0, 1.0) = 0.85;
uniform float constructed_height = 0.0;
varying float world_height;

void vertex() {
	world_height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	if (world_height > constructed_height) {
		discard;
	}
	ALBEDO = texture(building_albedo, UV).rgb * tint.rgb;
	ROUGHNESS = roughness;
}
