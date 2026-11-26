shader_type spatial;

uniform sampler2D pipe_albedo : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 steel_tint : source_color = vec4(0.78, 0.89, 0.91, 1.0);
varying vec3 barrel_normal;
varying float barrel_z;
varying float travel_phase;

void vertex() {
	barrel_z = VERTEX.z;
	barrel_normal = NORMAL;
	float distance_from_start = clamp((1.0 - VERTEX.z) * 0.5, 0.0, 1.0);
	travel_phase = INSTANCE_CUSTOM.x + distance_from_start * INSTANCE_CUSTOM.y * (3.2 / 1.9);
}

void fragment() {
	vec3 steel = texture(pipe_albedo, UV).rgb * steel_tint.rgb;
	float barrel = 1.0 - smoothstep(0.64, 0.84, abs(barrel_z));
	float glass = barrel * smoothstep(0.21, 0.49, normalize(barrel_normal).y);
	float phase = fract(travel_phase - TIME * 0.91);
	float crest = smoothstep(0.48, 0.78, phase) * (1.0 - smoothstep(0.79, 0.94, phase));
	float ripple = 0.5 + 0.5 * sin(TAU * (phase * 2.0 + barrel_normal.x * 0.23));
	vec3 deep_water = vec3(0.015, 0.29, 0.40);
	vec3 light_water = vec3(0.18, 0.76, 0.88);
	vec3 water = mix(deep_water, light_water, 0.15 + crest * 0.62 + ripple * 0.10);
	ALBEDO = mix(steel, water, glass);
	ROUGHNESS = mix(0.76, 0.32, glass);
	METALLIC = 0.08 * (1.0 - glass);
	EMISSION = water * glass * (0.12 + crest * 0.32);
}
