shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;

uniform vec4 spark_glow : source_color = vec4(1.0, 0.02, 0.04, 1.0);
uniform vec4 spark_core : source_color = vec4(1.0, 0.24, 0.28, 1.0);
uniform float flow_sign = 1.0;

void vertex() {
	// NORMAL carries the cable tangent. The spark faces the camera along the sag.
	vec3 tangent = mat3(MODELVIEW_MATRIX) * NORMAL;
	vec2 lateral = vec2(-tangent.y, tangent.x) / max(length(tangent.xy), .001);
	float width = clamp(.013 / abs(PROJECTION_MATRIX[1][1]), .085, .29);
	vec4 center = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	center.xy += lateral * (UV.y * 2.0 - 1.0) * width;
	center.z += .035;
	POSITION = PROJECTION_MATRIX * center;
}

float bend(float knot, float seed) {
	return (mod(knot, 2.0) * 2.0 - 1.0) * (.24 + .30 * fract(knot * .58 + seed));
}

float filament(float t, float seed) {
	float along = clamp(t, 0.0, 1.0) * 4.0;
	float knot = floor(along);
	float zig = mix(bend(knot, seed), bend(knot + 1.0, seed), fract(along));
	return zig * smoothstep(0.0, .16, t) * (1.0 - smoothstep(.84, 1.0, t));
}

void fragment() {
	float travel = UV.x * flow_sign - TIME * 3.8;
	float slot = floor(travel / 2.85);
	float seed = fract(sin(slot * 37.91 + 2.73) * 19701.523);
	float bolt_length = mix(.73, 1.08, seed);
	float head = mix(1.68, 2.33, seed);
	float t = (mod(travel, 2.85) - head) / bolt_length + 1.0;
	float transverse = UV.y * 2.0 - 1.0;
	float aa = clamp(fwidth(transverse) * .54, .035, .42);

	float silhouette = smoothstep(.0, .10, t) * (1.0 - smoothstep(.91, 1.03, t));
	float from_main = abs(transverse - filament(t, seed));
	float main_core = (1.0 - smoothstep(.085, .085 + aa, from_main)) * silhouette;
	float aura = (1.0 - smoothstep(.12, .55, from_main)) * silhouette;

	float prong = clamp((t - .23) / .36, 0.0, 1.0);
	float fork_falloff = smoothstep(.0, .20, prong) * (1.0 - smoothstep(.89, 1.0, prong));
	float direction = seed < .5 ? -1.0 : 1.0;
	float fork_y = filament(.59, seed) + (1.0 - prong) * direction * .82;
	float fork = (1.0 - smoothstep(.04, .04 + aa, abs(transverse - fork_y))) * fork_falloff;

	float energy = .86 + .14 * sin(TIME * 14.0 + slot * 3.6);
	ALBEDO = mix(spark_glow.rgb, spark_core.rgb, max(main_core, fork * .75)) * 1.34;
	ALPHA = clamp(main_core * .92 + aura * .31 + fork * .56, 0.0, 1.0) * energy * abs(flow_sign);
}
