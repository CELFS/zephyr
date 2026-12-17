shader_type spatial;
render_mode world_vertex_coords, depth_draw_always, cull_disabled;

uniform vec4 fowl[9];
uniform int bird_count;
uniform vec4 shoals[12];
uniform bool clear_stream = false;
uniform int shoal_count;
uniform vec3 mail_boat;
uniform vec3 landing_light;
uniform float elapsed;
uniform float speed;
uniform vec4 regions[24];
uniform vec4 flows[24];
uniform vec4 previous_regions[24];
uniform int source_count;
uniform int swirl_count;
uniform vec4 trail[12];
uniform vec2 hull;
uniform vec3 backwater;
varying vec2 water_xz;
varying vec2 gust;
varying float wake;

void vertex() {
	water_xz = VERTEX.xz;
	gust = vec2(0.0);
	for (int i = 0; i < source_count; i++) {
		vec3 offset = VERTEX - regions[i].xyz;
		float r2 = regions[i].w * regions[i].w;
		float weight = max(0.0, 1.0 - dot(offset, offset) / r2);
		if (i < swirl_count) {
			gust += vec2(-offset.z, offset.x) * flows[i].w * weight * weight;
			continue;
		}
		vec3 prior = VERTEX - previous_regions[i].xyz;
		float tail = max(0.0, 1.0 - dot(prior, prior) / r2);
		vec2 push = flows[i].xz + offset.xz * abs(flows[i].y) / regions[i].w;
		gust += push * (weight * weight * flows[i].w + tail * tail * previous_regions[i].w * 0.32);
	}
	wake = 0.0;
	if (distance(hull, water_xz) < 10.0) {
		for (int i = 0; i < 12; i++) {
			float age = elapsed - trail[i].z;
			float ring = distance(water_xz, trail[i].xy) - 0.18 - age * 0.74;
			wake += trail[i].w * max(0.0, 1.0 - age / 2.4) * exp(-ring * ring * 32.0);
		}
	}
	float phase = (UV.y - speed * elapsed) * 4.0 + UV.x * 1.7;
	float wave = 0.012 * sin(phase) + 0.006 * sin(UV.x * 5.0 + elapsed * 2.1);
	VERTEX.y += (wave + 0.006 * wake) * (1.0 - smoothstep(0.8, 1.0, abs(UV.x)));
}

void fragment() {
	float bank = abs(UV.x);
	// Soften the running highlights behind the stone. Gusts and wakes stay visible.
	float shelter = 1.0 - smoothstep(0.68, 1.0, distance(water_xz, backwater.xy) / max(backwater.z, 0.001));
	float downstream = UV.y - elapsed * speed;
	float across = UV.x * 12.0;
	float wave = sin(downstream * 5.0 + sin(across)) + 0.42 * sin(downstream * 11.0 - across * 2.0);
	wave += 0.33 * sin(downstream * 8.0 + across * 4.7 + sin(downstream * 14.0));
	float strength = length(gust);
	float pressure = strength / (1.0 + strength);
	// Keep the wave phases fixed in world space as overlapping gusts change direction.
	vec2 direction = gust / max(strength, 0.01);
	vec2 phase = water_xz * 17.0 + vec2(wave, -wave) * 0.65;
	vec2 ripples = sin(phase - sign(direction) * elapsed * 13.0);
	float ripple = dot(ripples, direction * direction);
	float crest = sin(21.0 * downstream + 2.0 * wave + sin(across * 3.0));
	vec2 slope = vec2(sin(across + wave), wave) * 0.05;
	slope *= 1.0 - 0.55 * shelter;
	slope += direction * ripple * pressure * 0.34 + wake * vec2(0.04, -0.06);
	NORMAL = normalize(mat3(VIEW_MATRIX) * vec3(slope.x, 1.0, slope.y));
	float pools = .5 + .3 * sin(water_xz.x * .94 + sin(water_xz.y*.73)) + .2 * cos(water_xz.y * 1.1);
	vec3 water = mix(vec3(.007,.063,.089), vec3(.025,.182,.186),pools);
	water = mix(water,vec3(.165,.33,.241), smoothstep(.63,1.,bank+.13*(pools-.5)));
	float lace_edge = smoothstep(.934,.993,bank + .03 * sin(downstream * 6.8 + wave));
	water += lace_edge * vec3(.32,.39,.29) * (.54 + .34 * sin(wave));
	float glint = smoothstep(.916,1.,crest)*smoothstep(.45,1.31,wave);
	glint *= smoothstep(-.5,.94,sin(across*1.52+downstream+wave));
	glint *= 1.0 - 0.72 * shelter;
	float foam = smoothstep(0.62, 1.0, ripple) * pressure + smoothstep(0.48, 2.0, wake);
	water = mix(water, vec3(0.16, 0.46, 0.50), pressure * 0.56);
	ALBEDO = water + vec3(0.52, 0.75, 0.78) * (glint * 0.32 + foam * 0.42);
	ALBEDO *= 0.65 + 0.35 * smoothstep(0.18, 0.67, distance(hull, water_xz));
	// Shallow gravel and the moving silhouettes below the reflected light.
	float lace = sin(across * 4.2 + wave) * sin(downstream * 9.0 + wave);
	ALBEDO += vec3(0.21, 0.16, 0.07) * smoothstep(0.70, 1.0, bank) * (0.72 + 0.42 * lace);
	for (int i = 0; i < shoal_count; i++) {
		vec2 delta = water_xz - shoals[i].xy;
		float ring = abs(length(delta) - (1. - shoals[i].z) * shoals[i].w);
		ALBEDO += vec3(.56,.75,.73) * (1.-smoothstep(.0,.043,ring)) * shoals[i].z;
	}
	vec2 distorted = water_xz + slope * 1.4;
	float bow = distance(distorted, mail_boat.xy);
	float shore = distance(distorted, landing_light.xy);
	float copper = mail_boat.z * exp(-bow * 1.7) + landing_light.z * exp(-shore * 1.35);
	EMISSION = vec3(1.,0.42,0.09) * copper * (0.38 + 0.26 * crest);
	ALBEDO += vec3(0.11,0.16,0.18) * mail_boat.z * (1. - smoothstep(0.02,0.16,abs(bow - 1.18))) * (0.6 + 0.4 * wave);
	for (int i = 0; i < bird_count; i++) {
		vec2 d = water_xz - fowl[i].xy;
		if (dot(d,d) > 2.25) continue;
		vec2 heading = vec2(sin(fowl[i].z),cos(fowl[i].z));
		float back = -dot(d,heading);
		float along = abs(dot(d,vec2(heading.y,-heading.x)));
		float rim = abs(along-.16-max(back,0.)*.36+.021*wave);
		float line = (1.-smoothstep(.0,.064,rim))*smoothstep(-.14,.22,back)*(1.-smoothstep(.22,1.31,back));
		float radius = length(d);
		ALBEDO *= .54+.46*smoothstep(.13,.46,radius);
		ALBEDO += vec3(.48,.66,.63) * (line*fowl[i].w+.25*smoothstep(.78,1.,sin(24.*radius-4.*elapsed))*(1.-smoothstep(.26,.79,radius)));
	}
	ROUGHNESS = 0.32 + pressure * 0.16;
	SPECULAR = 0.21;
	float grazing = 1.0 - max(dot(NORMAL,VIEW),0.);
	float clear_bank = smoothstep(.32,.88,bank + .12*(pools-.5));
	float sheen = .72 - .19*clear_bank + .22*pow(grazing,2.) + .19*glint + .23*foam + .14*pressure;
	ALPHA = clear_stream ? mix(min(.96,sheen),1.,smoothstep(32.,70.,length(VERTEX))) : 1.;
}
