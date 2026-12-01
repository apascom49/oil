shader_type spatial;

uniform vec4 grass : source_color = vec4(0.48, 0.49, 0.22, 1.0);
uniform vec4 foothill : source_color = vec4(0.49, 0.38, 0.29, 1.0);
uniform vec4 gravel : source_color = vec4(0.67, 0.60, 0.48, 1.0);
uniform float ridge_edge = -83.0;
uniform vec2 mine_center = vec2(10000.0);
varying vec2 ground_position;

float variation(vec2 cell) {
	return fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	ground_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 ground = ground_position;
	vec2 lattice = vec2(ground.x + .52 * ground.y, ground.y * 1.14) / 2.5;
	lattice += vec2(sin(ground.y * .74), sin(ground.x * .65)) * .22;
	vec2 cell = floor(lattice);
	vec2 uv = fract(lattice);
	float triangle = step(1.0, uv.x + uv.y);
	float shade = mix(.87, 1.13, variation(cell + triangle * .47));
	float edge = ridge_edge + sin(ground.x * .22) * 2.0 + sin(ground.x * .51) * .7;
	float rock = 1.0 - smoothstep(edge - .8, edge + .8, ground.y);
	vec2 yard = (ground - mine_center - vec2(0.0, .35)) / vec2(4.7, 3.3);
	float apron = 1.0 - smoothstep(.83, 1.15, length(yard) + .075 * sin(ground.x * 3.1 + ground.y));
	vec2 drive = (ground - mine_center - vec2(0.0, 2.75)) / vec2(1.25, 2.35);
	apron = max(apron, 1.0 - smoothstep(.78, 1.15, length(drive)));
	float grit = variation(floor(ground * 31.0));
	float detail = mix(.90, 1.08, grit);
	ALBEDO = mix(mix(grass.rgb * shade, foothill.rgb * shade * detail, rock), gravel.rgb * mix(.94, 1.06, shade) * detail, apron);
	ROUGHNESS = .96;
}
