shader_type spatial;
render_mode cull_disabled, world_vertex_coords, diffuse_lambert_wrap, specular_disabled;

uniform vec4 seasons;
uniform sampler2D powder : hint_default_black,filter_linear,repeat_disable;
uniform vec4 regions[24];
uniform vec4 flows[24];
uniform vec4 previous_regions[24];
uniform int source_count;
uniform int swirl_count;
uniform vec3 breeze;
uniform float elapsed;
uniform float dew;
uniform sampler2D footpaths : hint_default_black, filter_linear, repeat_disable;
varying float bead;
varying vec3 blade_color;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float height = UV.y;
	float depth_snow = textureLod(powder,(root.xz/25.+vec2(10.5,16.5))/vec2(21.,33.),0.).r;
	VERTEX = mix(VERTEX,root,.51*seasons.w+.23*depth_snow);
	float worn = textureLod(footpaths,root.xz/vec2(500.,800.)+.5,0.).r;
	VERTEX = mix(VERTEX,root,smoothstep(.12,.82,worn)*.99);
	float phase = elapsed * 1.7 + root.x * 0.42 + root.z * 0.31;
	vec2 wind = breeze.xz * (0.75 + 0.25 * sin(phase));
	vec2 ambient = wind;
	float recovery = INSTANCE_CUSTOM.z;
	for (int i = 0; i < source_count; i++) {
		vec3 offset = root - regions[i].xyz;
		float radius = regions[i].w;
		float weight = max(0.0, 1.0 - dot(offset, offset) / (radius * radius));
		vec2 push = flows[i].xz;
		// Vertical movement spreads the grass around the point of contact.
		push += offset.xz * abs(flows[i].y) / radius;
		if (i < swirl_count) {
			wind += vec2(-offset.z, offset.x) * flows[i].w * weight * weight;
			continue;
		}
		vec3 prior = root - previous_regions[i].xyz;
		float trailing = max(0.0, 1.0 - dot(prior, prior) / (radius * radius));
		float pressure = weight * weight * flows[i].w;
		float residue = trailing * trailing * previous_regions[i].w;
		wind += push * (pressure + max(0.0, residue - pressure) * recovery * 0.55);
	}
	float length_scale = INSTANCE_CUSTOM.x;
	float lean = height * height * length_scale;
	float force = length(wind - ambient);
	float response = force / (2.0 + force);
	vec2 bend = wind / (1.1 + length(wind));
	// The tips flutter in the passing front while the stems recover more slowly.
	float tremor = sin(elapsed * 24.0 + INSTANCE_CUSTOM.y + phase);
	vec2 flutter = vec2(sin(phase + INSTANCE_CUSTOM.y), cos(phase * 1.4)) * 0.035;
	flutter += vec2(-bend.y, bend.x) * tremor * response * height * 0.15;
	VERTEX.xz += (bend + flutter) * lean;
	VERTEX.y -= dot(bend, bend) * lean * 0.6;
	NORMAL = normalize(vec3(-bend.x, 1.0, -bend.y));
	vec3 base = mix(vec3(0.018, 0.07, 0.009), vec3(0.085, 0.19, 0.021), recovery);
	float meadow = .5 + .23 * sin(root.x * .52 + sin(root.z * .66)) + .27 * cos(root.z * .36 + root.x * .14);
	vec3 tip = mix(vec3(.078,.246,.084), vec3(.66,.611,.128), meadow * .72 + INSTANCE_CUSTOM.w * .28);
	base = mix(base, vec3(.019,.129,.092), 1. - meadow);
	bead = dew*(1.-response)*smoothstep(.82,.97,INSTANCE_CUSTOM.z)*smoothstep(.28,.93,sin(root.x*7.4+root.z*5.1+phase*.34));
	if (INSTANCE_CUSTOM.w>1.5) {
		base = vec3(.087,.146,.026);
		tip = mix(vec3(.45,.32,.062),vec3(.95,.721,.243),smoothstep(.67,.96,height));
	}
	float sheen = response * height * (0.58 + 0.14 * tremor);
	base = mix(base,vec3(.124,.076,.023),seasons.z*.81);
	tip = mix(tip,vec3(.71,.359,.065),seasons.z*.76);
	tip = mix(tip,vec3(.77,.84,.87),min(1.,seasons.w*.76+depth_snow));
	blade_color = mix(base, tip, height * 0.68 + height * height * 0.32) * (1.0 + 0.21 * length(bend) + sheen);
}

void fragment() {
	float rib = 1.-smoothstep(.04,.36,abs(UV.x-.5));
	ALBEDO = blade_color*(.89+.14*rib+.12*UV.x);
	BACKLIGHT = blade_color*UV.y*.36;
	float drop = smoothstep(.885,.96,UV.y)*(1.-smoothstep(.975,1.,UV.y));
	EMISSION = vec3(1.35,1.17,.76)*drop*bead;
}
