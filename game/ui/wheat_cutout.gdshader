shader_type canvas_item;
render_mode unshaded;

void fragment() {
	vec4 pixel = texture(TEXTURE, UV);
	float gold = min(pixel.r - pixel.b, pixel.g - pixel.b);
	float coverage = smoothstep(0.015, 0.11, gold);
	COLOR = vec4(pixel.rgb, pixel.a * coverage);
}
