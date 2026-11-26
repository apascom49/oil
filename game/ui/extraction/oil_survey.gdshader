shader_type canvas_item;
render_mode unshaded;

uniform sampler2D survey : filter_linear, repeat_disable;
uniform vec2 field_origin;
uniform vec2 field_size;
uniform bool mask_deposits = false;
uniform vec4 darkness : source_color = vec4(0.075, 0.093, 0.10, 1.0);
varying vec2 field_uv;

void vertex() {
	field_uv = (VERTEX - field_origin) / field_size;
}

void fragment() {
	vec2 inside = step(vec2(0), field_uv) * step(field_uv, vec2(1));
	float light = texture(survey, field_uv).r * inside.x * inside.y;
	if (mask_deposits) {
		COLOR.a *= light;
	} else {
		COLOR = vec4(darkness.rgb, mix(0.89, 0.065, light));
	}
}
