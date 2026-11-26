shader_type canvas_item;

uniform vec4 atlas_rect;
uniform float radius = 0.16;
uniform bool held = false;
uniform bool selected = false;

void fragment() {
	vec2 padding = vec2(.02,.035);
	vec2 local = (UV / TEXTURE_PIXEL_SIZE - atlas_rect.xy) / atlas_rect.zw;
	vec2 q = abs(local - vec2(.5)) - (vec2(.5) - padding - vec2(radius));
	float edge = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - radius;
	if (held || selected) {
		float value = dot(COLOR.rgb, vec3(.299, .587, .114));
		float face = smoothstep(.25, .69, value);
		vec3 gold = mix(vec3(.88, .47, .024), vec3(1.0, .71, .16), 1.0 - local.y);
		COLOR.rgb = mix(COLOR.rgb * .62, gold, face);
	}
	COLOR.a *= 1.0 - smoothstep(-.015, .002, edge);
}
