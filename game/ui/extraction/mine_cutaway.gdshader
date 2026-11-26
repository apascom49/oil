shader_type canvas_item;
render_mode unshaded;

uniform sampler2D openings : filter_linear, repeat_disable, hint_default_black;
uniform sampler2D lamps : filter_linear, repeat_disable, hint_default_black;
uniform sampler2D rock_wall : source_color, filter_linear, repeat_enable;
uniform sampler2D shale : source_color, filter_linear, repeat_enable;
uniform sampler2D slate : source_color, filter_linear, repeat_enable;
uniform sampler2D bedrock : source_color, filter_linear, repeat_enable;
uniform float lamp_power : hint_range(0.0, 1.0) = 1.0;
uniform bool mineral_vein = false;
uniform vec4 mineral_area = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec2 window_origin = vec2(0.0);
uniform vec2 window_scale = vec2(1.0);

void fragment() {
	vec4 terrain;
	if (mineral_vein) {
		terrain = texture(TEXTURE, UV);
		vec2 map_uv = mineral_area.xy + UV * mineral_area.zw;
		float rock_exposure = smoothstep(0.74, 1.0, texture(openings, map_uv).r);
		float ceiling = texture(openings, map_uv - vec2(0.0, 0.009)).r;
		float warm = texture(lamps, map_uv).r * lamp_power * ceiling;
		terrain.rgb *= vec3(0.70, 0.65, 0.59) * mix(0.48, 1.0, ceiling);
		terrain.rgb += warm * vec3(0.12, 0.072, 0.028);
		terrain.a *= rock_exposure * 0.87;
	} else {
		vec2 world = window_origin + UV * window_scale;
		vec2 stone_uv = vec2(world.x * 1.42, world.y * 2.52);
		vec2 stone_mirror = 1.0 - abs(mod(stone_uv, 2.0) - 1.0);
		vec3 stone = texture(rock_wall, stone_mirror).rgb * vec3(0.86, 0.84, 0.82);
		if (world.y > 1.0) {
			float bedding = world.y + sin(world.x * 3.2 + world.y * 0.92) * 0.14;
			vec3 gray = texture(shale, stone_mirror).rgb * vec3(0.68, 0.65, 0.61);
			stone = mix(stone, gray, smoothstep(1.08, 1.75, bedding));
			if (world.y > 1.9) {
				vec3 blue = texture(slate, stone_mirror).rgb * vec3(0.58, 0.58, 0.60);
				vec3 hard = texture(bedrock, stone_mirror).rgb * vec3(0.60, 0.57, 0.56);
				float seams = smoothstep(-0.27, 0.44, sin(bedding * 4.8) + sin(bedding * 1.9) * 0.23);
				stone = mix(stone, mix(blue, hard, seams), smoothstep(1.95, 2.62, bedding));
			}
		}
		float landscape_x = 1.0 - abs(mod(world.x, 2.0) - 1.0);
		vec3 meadow = texture(TEXTURE, vec2(landscape_x, clamp(world.y, 0.0, 0.997))).rgb;
		terrain = vec4(mix(meadow, stone, smoothstep(0.84, 1.12, world.y)), 1.0);
		float soil_detail = terrain.r - terrain.g * 1.3;
		vec2 scale = vec2(1.0, 1.0) / window_scale;
		vec2 edge_uv = UV + vec2(soil_detail * 0.006, (terrain.r - 0.35) * 0.011) * scale;
		float opening = smoothstep(0.09, 0.89, texture(openings, edge_uv).r);
		if (opening > 0.001) {
			float ceiling = 1.0 - (texture(openings, edge_uv - vec2(0.0015, 0.009) * scale).r * 0.59
				+ texture(openings, edge_uv - vec2(0.0020, 0.022) * scale).r * 0.41);
			float floor = 1.0 - texture(openings, edge_uv + vec2(0.000, 0.011) * scale).r;
			float side = 1.0 - min(texture(openings, edge_uv - vec2(0.008, 0.0) * scale).r,
				texture(openings, edge_uv + vec2(0.008, 0.0) * scale).r);
			float shadow = clamp(1.0 - ceiling * 0.55 - side * 0.22, 0.31, 1.0);
			vec3 rock = stone;
			vec3 wall = rock * shadow * vec3(0.66, 0.62, 0.58);
			wall = mix(wall, terrain.rgb * vec3(0.55, 0.49, 0.42), floor * 0.64);
			float warm = texture(lamps, UV).r * lamp_power * shadow;
			wall += warm * (rock * vec3(0.75, 0.52, 0.3) + vec3(0.12, 0.062, 0.018));
			terrain.rgb = mix(terrain.rgb, wall, opening);
		}
	}
	COLOR = terrain;
}
