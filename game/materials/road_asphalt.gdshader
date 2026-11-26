shader_type spatial;
render_mode specular_disabled;

uniform sampler2D aggregate : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec2 road_position;

void vertex() {
	road_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec3 grain = texture(aggregate, road_position * .42).rgb;
	float grit = dot(grain, vec3(.2126, .7152, .0722));
	float wear = sin(road_position.x * .83 + road_position.y * .44)
		* sin(road_position.y * 1.13 - road_position.x * .29);
	vec3 asphalt = mix(vec3(.27, .28, .29), vec3(.43, .43, .41), smoothstep(.13, .72, grit));
	asphalt += wear * .012;
	ALBEDO = OUTPUT_IS_SRGB ? asphalt : pow(asphalt, vec3(2.2));
	ROUGHNESS = .93;
}
