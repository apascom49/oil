shader_type spatial;
render_mode cull_disabled;

uniform float river_center = 17.25;
uniform float flow_speed = 0.48;
uniform float night_amount = 0.0;
uniform vec2 bridge_lights;
varying vec2 river_position;

void vertex() {
	river_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float current_line(vec2 flow, float lane, float phase) {
	float arc = .115 * sin(flow.x * .83 + phase) + .05 * sin(flow.x * 1.67 + phase);
	float distance_to_line = abs(flow.y - lane - arc);
	float anti_alias = clamp(fwidth(flow.y) * .55, .007, .05);
	float ribbon = 1.0 - smoothstep(.016, .027 + anti_alias, distance_to_line);
	float breaks = smoothstep(.20, .75, sin(flow.x * .93 + phase))
		* smoothstep(-.28, .60, sin(flow.x * .43 + phase * 1.2));
	return ribbon * breaks;
}

void fragment() {
	vec2 flow = river_position - vec2(TIME * flow_speed, 0.0);
	flow.y -= river_center;
	float channel = 1.0 - smoothstep(.54, 1.76, abs(flow.y));
	float fine = sin(flow.x * 1.09 + flow.y * 4.9 + sin(flow.x * .68) * .59);
	float broad = cos(flow.x * .43 - flow.y * 3.2);
	float bank = abs(flow.y + .19 * sin(river_position.x * .71));
	float shelf = smoothstep(.77, 1.92, bank + .14 * broad);
	vec3 water = mix(vec3(.055,.40,.49), vec3(.24,.64,.55), shelf);
	float phase = flow.y * 6.3 + sin(flow.x * .76 + broad) + .7 * sin(flow.x * 1.63 - flow.y);
	float crest = sin(phase + fine * .74);
	float flecks = smoothstep(.75,.98,crest) * smoothstep(.15,.86,broad + fine * .46);
	float ripples = flecks * (1.0 - smoothstep(.24, .68, fwidth(phase)));
	vec3 soft_reflections = vec3(.23,.31,.30) * ripples;
	water *= .96 + .08 * broad + .04 * fine;
	ALBEDO = water + soft_reflections;
	EMISSION = water * .12 + soft_reflections * .34;
	ROUGHNESS = mix(.42, .65, shelf);
	SPECULAR = .32;

	if (night_amount > .001) {
		// Moon glints break into short ripples as the current moves downstream.
		float diagonal = sin(flow.x * 2.9 + flow.y * 6.8 + broad * .95);
		float crests = sin(flow.y * 13.5 + fine * 1.95 + diagonal + TIME * .33);
		float wave_breaks = sin(flow.x * 3.6 - flow.y * 2.4 + sin(flow.x * 1.7) * 1.2);
		float sparkle = smoothstep(.25, .97, crests) * smoothstep(-.38, .92, wave_breaks);
		float sheen = sparkle * (.29 + channel * .71);
		float reflection_x = river_position.x - flow.y * .50 + crests * .26;
		float distance_to_lamps = min(abs(reflection_x - bridge_lights.x - .85),
			abs(reflection_x - bridge_lights.y - .85));
		float reflected_lamp = (1.0 - smoothstep(.18, 2.15, distance_to_lamps)) * sparkle;
		vec3 moonlit_water = mix(vec3(.17, .26, .35), vec3(.102, .189, .279), channel);
		moonlit_water *= 1.0 + fine * .10 + diagonal * .10;
		vec3 moonlight = vec3(.24, .37, .47) * sheen;
		vec3 lamp_glints = vec3(.76, .47, .23) * reflected_lamp;
		ALBEDO = mix(ALBEDO, moonlit_water + moonlight * .36, night_amount);
		EMISSION = mix(EMISSION, moonlit_water * .24 + moonlight * .57 + lamp_glints * .70, night_amount);
		ROUGHNESS = mix(ROUGHNESS, .30, night_amount);
		SPECULAR = mix(SPECULAR, .37, night_amount);
	}
	if (!OUTPUT_IS_SRGB) {
		// The river palette was authored in display colors for the Compatibility renderer.
		ALBEDO = pow(max(ALBEDO, vec3(0.0)), vec3(2.2));
		EMISSION = pow(max(EMISSION, vec3(0.0)), vec3(2.2));
	}
}
