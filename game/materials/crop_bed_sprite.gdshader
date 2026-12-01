shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform sampler2D crop_sprite : source_color, filter_linear_mipmap, repeat_disable;
uniform float night_amount = 0.0;
varying flat float plant_tint;
varying flat float plant_growth;

void vertex() {
	vec4 anchor = VIEW_MATRIX * MODEL_MATRIX[3];
	float width = length(MODEL_MATRIX[0].xyz);
	float height = length(MODEL_MATRIX[1].xyz);
	MODELVIEW_MATRIX = mat4(vec4(width, 0.0, 0.0, 0.0),
		vec4(0.0, height, 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), anchor);
	MODELVIEW_NORMAL_MATRIX = mat3(VIEW_MATRIX);
	VERTEX.y += 0.48;
	NORMAL = normalize(vec3(0.16, 0.94, 0.30));
	plant_tint = mix(0.88, 1.0, INSTANCE_CUSTOM.x);
	plant_growth = INSTANCE_CUSTOM.y;
}

void fragment() {
	vec4 plant = texture(crop_sprite, UV);
	if (plant.a < 0.39) {
		discard;
	}
	float non_leaf = smoothstep(.015, .10, plant.r - plant.g);
	float pale = smoothstep(.16, .42, plant.b);
	float budding = 1.0 - smoothstep(.48, .89, plant_growth);
	vec3 seedling_green = vec3(.34, .55, .18) * (.6 + plant.g);
	vec3 crop_color = mix(plant.rgb, seedling_green, max(non_leaf, pale) * budding);
	ALBEDO = crop_color * plant_tint * mix(vec3(1.0), vec3(.79, .81, .87), night_amount);
	ROUGHNESS = 0.94;
}
