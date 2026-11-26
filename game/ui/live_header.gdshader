shader_type canvas_item;
render_mode unshaded;

void fragment() {
	vec2 point = UV * vec2(923.0, 217.0);
	float sample_x = point.x;
	if (point.y >= 97.0 && point.y <= 133.0) {
		if (point.x >= 111.0 && point.x <= 148.0) sample_x = 104.0;
		if (point.x >= 374.0 && point.x <= 467.0) sample_x = 470.0;
		if (point.x >= 652.0 && point.x <= 744.0) sample_x = 646.0;
	}
	if (point.y >= 154.0 && point.y <= 192.0) {
		if (point.x >= 112.0 && point.x <= 148.0) sample_x = 104.0;
		if (point.x >= 454.0 && point.x <= 650.0) sample_x = 448.0;
	}
	vec4 art = texture(TEXTURE, vec2(sample_x / 923.0, UV.y));
	vec2 q = abs(point - vec2(461.5, 107.5)) - vec2(430.5, 77.5);
	float outline = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - 25.0;
	COLOR = vec4(art.rgb, art.a * (1.0 - smoothstep(-1.0, 1.0, outline)));
}
