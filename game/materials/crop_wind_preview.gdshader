shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform sampler2D bed_sheet : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float sheet_row = 0.0;
uniform float night_amount = 0.0;
uniform vec4 frame_pixels = vec4(86.0, 24.0, 376.0, 437.0);
uniform vec2 bed_center_pixels = vec2(278.0, 267.0);
uniform bool standalone_bed = false;
varying flat float plant_tint;

void vertex() {
	plant_tint = mix(0.88, 1.0, INSTANCE_CUSTOM.x);

	vec2 pixels = frame_pixels.xy + UV * frame_pixels.zw - bed_center_pixels;
	// Convert the painted soil corners to the same X/Z axes as the game bed.
	float depth = pixels.y / 338.0;
	float span = (pixels.x + 76.0 * depth) / 282.0;
	vec3 screen_x = (VIEW_MATRIX * MODEL_MATRIX[0]).xyz;
	vec3 screen_z = (VIEW_MATRIX * MODEL_MATRIX[2]).xyz;
	vec4 anchor = VIEW_MATRIX * MODEL_MATRIX[3];
	VERTEX = screen_x * span + screen_z * depth;
	// Neighboring painted beds share the ground plane. Bias the nearer bed
	// forward so overlapping alpha edges never fight for the same depth.
	VERTEX.z += 0.10 + (anchor.z + 100.0) * 0.003;
	MODELVIEW_MATRIX = mat4(
		vec4(1.0, 0.0, 0.0, 0.0), vec4(0.0, 1.0, 0.0, 0.0),
		vec4(0.0, 0.0, 1.0, 0.0), anchor);
	MODELVIEW_NORMAL_MATRIX = mat3(VIEW_MATRIX);
	NORMAL = normalize(vec3(0.16, 0.94, 0.30));
}

void fragment() {
	// The center column is the stationary crop pose, aligned to the painted soil outline.
	vec2 source_frame = (frame_pixels.xy + UV * frame_pixels.zw - vec2(14.0, 0.0)) / 512.0;
	vec2 atlas_uv = (vec2(1.0, sheet_row) + source_frame) / vec2(3.0, 2.0);
	vec4 plant = texture(bed_sheet, standalone_bed ? UV : atlas_uv);
	if (plant.a < 0.39) {
		discard;
	}
	ALBEDO = plant.rgb * plant_tint * mix(vec3(1.0), vec3(.79, .81, .87), night_amount);
	ROUGHNESS = 0.94;
}
