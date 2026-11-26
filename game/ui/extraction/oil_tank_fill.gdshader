shader_type canvas_item;
render_mode unshaded;

uniform float fill_level : hint_range(0.0, 1.0) = 0.0;
uniform vec4 oil_highlight : source_color = vec4(0.45, 0.40, 0.29, 1.0);
uniform vec4 oil_shallow : source_color = vec4(0.19, 0.24, 0.24, 1.0);
uniform vec4 oil_deep : source_color = vec4(0.055, 0.072, 0.08, 1.0);

void fragment() {
	// The normalized rectangle is the inside edge of the cutaway in the source sprite.
	vec2 chamber = (UV - vec2(0.172, 0.232)) / vec2(0.630, 0.499);
	vec2 corner = max(abs(chamber - vec2(0.5)) - vec2(0.451, 0.343), vec2(0.0));
	float in_chamber = 1.0 - smoothstep(0.92, 1.0, length(corner / vec2(0.049, 0.157)));
	float ripple = (sin(chamber.x * 14.0 + TIME * 0.9) + sin(chamber.x * 23.0 - TIME * 0.63) * 0.38)
		* 0.008 * sin(fill_level * 3.14159);
	float depth = chamber.y - (1.0 - fill_level + ripple);
	float liquid = smoothstep(-0.009, 0.013, depth) * in_chamber * smoothstep(0.0, 0.008, fill_level);
	vec3 oil = mix(oil_shallow.rgb, oil_deep.rgb, clamp(depth * 2.1, 0.0, 1.0));
	float sheen = (1.0 - smoothstep(0.015, 0.056, abs(depth)))
		* (0.47 + 0.16 * sin(chamber.x * 7.6 + TIME * 0.62));
	oil = mix(oil, oil_highlight.rgb, sheen);
	COLOR.rgb = mix(COLOR.rgb, oil, liquid);
}
