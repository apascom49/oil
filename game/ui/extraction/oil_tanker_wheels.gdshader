shader_type canvas_item;
render_mode unshaded;

uniform float wheel_angle = 0.0;

vec4 roll_wheel(sampler2D atlas, vec4 body, vec2 pixel, vec2 center, float radius, mat2 rotation, vec2 dimensions) {
	vec2 radial = pixel - center;
	float wheel_mask = 1.0 - smoothstep(radius - 1.1, radius, length(radial));
	vec4 wheel = texture(atlas, (center + rotation * radial) / dimensions);
	// Only the tire face spins. Preserve the fender and the silhouette.
	body.rgb = mix(body.rgb, wheel.rgb, wheel_mask * wheel.a);
	return body;
}

void fragment() {
	vec2 dimensions = vec2(512.0, 197.0);
	vec2 pixel = UV * dimensions;
	float c = cos(wheel_angle);
	float s = sin(wheel_angle);
	mat2 rotation = mat2(vec2(c, -s), vec2(s, c));
	vec4 body = texture(TEXTURE, UV);
	if (pixel.y > 129.0) {
		if (pixel.x > 67.0 && pixel.x < 130.0) {
			body = roll_wheel(TEXTURE, body, pixel, vec2(98.5, 160.44), 30.0, rotation, dimensions);
		} else if (pixel.x > 136.0 && pixel.x < 196.0) {
			body = roll_wheel(TEXTURE, body, pixel, vec2(165.94, 161.5), 29.0, rotation, dimensions);
		} else if (pixel.x > 407.0 && pixel.x < 471.0) {
			body = roll_wheel(TEXTURE, body, pixel, vec2(438.54, 160.27), 30.3, rotation, dimensions);
		}
	}
	COLOR = body;
}
