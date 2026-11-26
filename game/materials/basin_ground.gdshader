shader_type spatial;
render_mode specular_disabled;

uniform sampler2D grass_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D short_grass : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D meadow_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D grass_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D plot_mask : source_color, filter_nearest, repeat_disable;
uniform sampler2D district_mask : filter_nearest, repeat_disable;
uniform bool build_grid = false;
uniform bool selection_only = false;
uniform bool expansion_grid = false;
uniform bool inspect_plot = false;
uniform bool detailed_ground = true;
uniform float night_amount = 0.0;
uniform vec4 field_outline = vec4(0.0);
varying vec3 ground_world;

varying vec4 pasture_weights;

vec4 lot_color(vec2 cell) {
	if (cell.x < 0.0 || cell.y < 0.0 || cell.x > 24.0 || cell.y > 22.0) {
		return vec4(0.0);
	}
	return texture(plot_mask, (cell + vec2(.5)) / vec2(25.0, 23.0));
}

float selected_lot(vec2 cell) {
	return step(.7, lot_color(cell).a);
}

vec4 soft_lot(vec2 cell) {
	vec4 tint = lot_color(cell);
	tint.a *= 1.0 - step(.7, tint.a);
	return tint;
}

float patch_seed(vec2 cell) {
	vec3 hash = fract(vec3(cell.xyx) * .1031);
	hash += dot(hash, hash.yzx + 33.33);
	return fract((hash.x + hash.y) * hash.z);
}

float meadow_patches(vec2 point) {
	vec2 cell = floor(point);
	vec2 weight = smoothstep(vec2(0.0), vec2(1.0), fract(point));
	float north = mix(patch_seed(cell), patch_seed(cell + vec2(1.0, 0.0)), weight.x);
	float south = mix(patch_seed(cell + vec2(0.0, 1.0)), patch_seed(cell + 1.0), weight.x);
	return mix(north, south, weight.y);
}

// These patterns span several metres. Interpolate them across terrain vertices.
void vertex() {
	ground_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 world = ground_world.xz;
	float mottle = meadow_patches(world * .085 + vec2(5.2, 7.7));
	float patches = meadow_patches(world * .11 + vec2(3.1, -7.3));
	float bands = sin(world.x * .106 + sin(world.y * .19)) * sin(world.y * .097);
	float green = 1.0 - smoothstep(5.0, 39.0, abs(world.y - 17.25));
	float region = smoothstep(-48.0, -14.0, world.x);
	pasture_weights = vec4(mottle, patches, bands, smoothstep(.12, .55, green * .48 + region * .72 + mottle * .18));
}

vec3 sample_meadow(vec2 uv) {
	// Fold across the source image edges and keep the correct mip level at the folds.
	vec2 phase = mod(uv, 2.0);
	vec2 direction = 1.0 - 2.0 * step(vec2(1.0), phase);
	vec2 mirrored = 1.0 - abs(phase - 1.0);
	return textureGrad(grass_albedo, mirrored, dFdx(uv) * direction, dFdy(uv) * direction).rgb;
}

void fragment() {
	vec2 world = ground_world.xz;
	vec2 grass_uv = world * .091;
	float meadow_mottle = pasture_weights.x;
	vec3 pasture_tint = mix(vec3(.96, 1.22, .63), vec3(1.10, 1.29, .73), meadow_mottle);
	vec3 meadow = sample_meadow(grass_uv);
	if (detailed_ground) {
		vec2 rotated = vec2(grass_uv.x + grass_uv.y, grass_uv.y - grass_uv.x) * .54 + .36;
		meadow = mix(meadow, sample_meadow(rotated), .10);
	}
	float pasture_bands = pasture_weights.z;
	float grass_patches = pasture_weights.y;
	vec3 turf = texture(short_grass, world * .19).rgb;
	meadow = mix(turf, meadow, smoothstep(.23, .80, grass_patches) * .14 + .85);
	// Keep the old meadow's sunny palette while retaining fine grass texture.
	float grass_value = dot(meadow, vec3(.2126, .7152, .0722));
	float turf_detail = dot(turf, vec3(.2126, .7152, .0722));
	float grain = clamp((grass_value - .24) * .57, -.065, .09)
		+ clamp((turf_detail - .09) * .85, -.035, .035);
	vec3 sunny_meadow = vec3(.217, .395, .0045)
		+ vec3(.91, 1.02, .025) * grain
		+ vec3(.023, .023, .001) * pasture_bands;
	sunny_meadow = max(sunny_meadow, vec3(.001));
	if (OUTPUT_IS_SRGB) {
		sunny_meadow = pow(sunny_meadow, vec3(1.0 / 2.2));
	}
	meadow = mix(sunny_meadow, meadow * pasture_tint * vec3(.70, .72, .88), night_amount);
	float coverage = pasture_weights.w;
	vec2 soil_uv = world * .17;
	vec2 soil_dx = dFdx(soil_uv);
	vec2 soil_dy = dFdy(soil_uv);
	vec3 base = meadow;
	if (coverage < 1.0) {
		vec3 dry_ground = textureGrad(soil_albedo, soil_uv, soil_dx, soil_dy).rgb * vec3(.68, .74, .76);
		base = mix(dry_ground, meadow, coverage);
	}
	float luminance = dot(base, vec3(.2126, .7152, .0722));
	vec3 moonlit_grass = mix(base, vec3(luminance), .70) * vec3(.81, .87, .79);
	base = mix(base, moonlit_grass, night_amount);

	if (build_grid) {
		vec2 irregular = vec2(sin(world.y * .53), sin(world.x * .63)) * .14;
		vec2 data_cell = world / 7.0 + vec2(11.0, 11.5) + irregular;
		vec2 cell = floor(data_cell);
		vec2 phase = smoothstep(vec2(.24), vec2(.76), fract(data_cell));
		vec4 top = mix(soft_lot(cell), soft_lot(cell + vec2(1.0, 0.0)), phase.x);
		vec4 bottom = mix(soft_lot(cell + vec2(0.0, 1.0)), soft_lot(cell + vec2(1.0, 1.0)), phase.x);
		vec4 overlay = mix(top, bottom, phase.y);
		base = mix(base, overlay.rgb, overlay.a);
	}
	if (expansion_grid) {
		vec2 district_uv = (world / 7.0 + vec2(11.5, 13.0)) / 5.0;
		vec2 district_cell = floor(district_uv);
		bool inside_map = all(greaterThanEqual(district_cell, vec2(0.0))) && all(lessThan(district_cell, vec2(5.0)));
		if (inside_map) {
			vec3 state = texture(district_mask, (district_cell + .5) / 5.0).rgb;
			if (state.r < .5) {
				vec2 edge = min(fract(district_uv), 1.0 - fract(district_uv));
				float border = 1.0 - smoothstep(.013, .025, min(edge.x, edge.y));
				base = mix(base, vec3(.095, .106, .091), state.g > .5 ? .37 : .24);
				if (state.g > .5) {
					vec3 line = state.b > .5 ? vec3(.9, .58, .20) : vec3(.65, .54, .30);
					base = mix(base, line, border * .8);
					base = mix(base, line, state.b * .13);
				}
			}
		}
	}
	if (build_grid) {
		vec2 snap_uv = world / 7.0 + vec2(11.5, 12.0);
		vec2 snap_cell = floor(snap_uv);
		vec4 tile = lot_color(snap_cell);
		bool on_grid = all(greaterThanEqual(snap_cell, vec2(0.0))) && all(lessThan(snap_cell, vec2(25.0, 23.0)));
		if (on_grid && (!selection_only || tile.a > .7)) {
			vec2 local = fract(snap_uv);
			vec2 edge_dist = min(local, 1.0 - local);
			float distance_to_edge = min(edge_dist.x, edge_dist.y);
			float grid_line = 1.0 - smoothstep(.012, .033, distance_to_edge);
			base = mix(base, vec3(.83, .86, .64), grid_line * .28);
			if (tile.a >= .7) {
				base = mix(base, tile.rgb, .62);
				base = mix(base, tile.rgb * .4, grid_line * .65);
				vec4 distances = vec4(local.x, 1.0 - local.x, local.y, 1.0 - local.y);
				vec4 neighbors = vec4(selected_lot(snap_cell + vec2(-1.0, 0.0)),
					selected_lot(snap_cell + vec2(1.0, 0.0)),
					selected_lot(snap_cell + vec2(0.0, -1.0)),
					selected_lot(snap_cell + vec2(0.0, 1.0)));
				vec4 border = (1.0 - smoothstep(vec4(.035), vec4(.065), distances)) * (1.0 - neighbors);
				float outline = max(max(border.x, border.y), max(border.z, border.w));
				base = mix(base, vec3(.98, .75, .27), outline * .95);
			} else if (tile.a > .20) {
				base = mix(base, vec3(.90, .63, .22), grid_line * .8);
			}
		}
	}
	if (inspect_plot) {
		vec2 bed_edge = abs(world - field_outline.xy) - field_outline.zw;
		float boundary = max(bed_edge.x, bed_edge.y);
		float fade = clamp(fwidth(boundary) * .45, .025, .15);
		float line = 1.0 - smoothstep(.048, .076 + fade, abs(boundary));
		vec3 amber = vec3(.92, .66, .24);
		base = mix(base, amber, line);
		EMISSION = amber * line * .08;
	}
	ALBEDO = base;
	if (detailed_ground) {
		vec2 phase = mod(grass_uv, 2.0);
		vec2 direction = 1.0 - 2.0 * step(vec2(1.0), phase);
		vec3 wild = textureGrad(meadow_normal, 1.0 - abs(phase - 1.0),
			dFdx(grass_uv) * direction, dFdy(grass_uv) * direction).rgb * 2.0 - 1.0;
		wild.xy *= direction;
		vec3 short_turf = texture(grass_normal, world * .19).rgb * 2.0 - 1.0;
		NORMAL_MAP = normalize(mix(short_turf, wild, smoothstep(.23, .80, grass_patches) * .78 + .12)) * .5 + .5;
		NORMAL_MAP_DEPTH = coverage * .87;
	}
	ROUGHNESS = .94;
}
