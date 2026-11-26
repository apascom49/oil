shader_type canvas_item;
render_mode unshaded;

uniform sampler2D overview : source_color, filter_linear, repeat_disable;
uniform sampler2D shale : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D sandstone : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D slate : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D bedrock : source_color, filter_linear_mipmap, repeat_enable;
uniform vec2 camera_offset;
uniform vec2 viewport_size;
uniform float surface_y;
uniform float depth_step;
varying vec2 local_position;

void vertex() {
	local_position = VERTEX;
}

void fragment() {
	vec2 world = local_position + camera_offset;
	float panorama_x = 1.0 - abs(mod(world.x / viewport_size.x, 2.0) - 1.0);
	float panorama_y = world.y / viewport_size.y;
	vec3 panorama = texture(overview, vec2(panorama_x, clamp(panorama_y, 0.0, 1.0))).rgb;
	if (panorama_y < 0.9) {
		COLOR = vec4(panorama, 1.0);
	} else {
		float fold = sin(world.x / 245.0) * 0.10 + cos(world.x / 111.0) * 0.048;
		float depth = (world.y - surface_y) / depth_step + fold;
		float layer = depth < 8.0 ? depth : mix(6.9, 3.2, pow(abs(sin((depth - 8.0) * 0.58)), 1.4));
		vec2 rock_uv = vec2(world.x / 620.0 + sin(world.y / 234.0) * 0.043, world.y / 298.0);
		vec3 stone;
		if (layer < 2.0) {
			stone = texture(sandstone, rock_uv).rgb * vec3(0.94, 0.74, 0.56);
			stone = mix(stone, texture(shale, rock_uv * vec2(1.09, 0.91)).rgb, smoothstep(1.7, 2.0, layer));
		} else if (layer < 4.0) {
			stone = texture(shale, rock_uv * vec2(1.09, 0.91)).rgb;
			stone = mix(stone, texture(slate, rock_uv * vec2(0.88, 1.19)).rgb, smoothstep(3.63, 4.0, layer));
		} else if (layer < 6.2) {
			stone = texture(slate, rock_uv * vec2(0.88, 1.19)).rgb;
			stone = mix(stone, texture(bedrock, rock_uv).rgb, smoothstep(5.8, 6.2, layer));
		} else {
			stone = texture(bedrock, rock_uv).rgb;
		}
		float seam = pow(abs(sin(depth * 7.3 + sin(world.x * 0.031) * 0.22)), 8.0);
		stone *= mix(vec3(0.92, 0.87, 0.82), vec3(0.69, 0.74, 0.79), clamp(depth / 8.0, 0.0, 1.0));
		stone *= 1.0 - seam * 0.12;
		COLOR = vec4(mix(panorama, stone, smoothstep(0.9, 1.05, panorama_y)), 1.0);
	}
}
