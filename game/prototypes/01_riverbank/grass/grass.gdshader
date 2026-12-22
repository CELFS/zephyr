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
uniform float cloud_shadow;
uniform vec3 sun_ray;
uniform sampler2D overhang : hint_default_black, filter_linear, repeat_disable;
uniform float overhang_span = 256.;
varying float against_light;
uniform sampler2D footpaths : hint_default_black, filter_linear, repeat_disable;
varying float bead;
varying vec3 blade_color;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float height = UV.y;
	// Leave room for the eye when skimming through a tuft.
	vec3 gap_to_eye = root-CAMERA_POSITION_WORLD;
	float near_eye = 1.-smoothstep(.13,.74,length(gap_to_eye.xz));
	near_eye *= 1.-smoothstep(.79,1.45,abs(gap_to_eye.y));
	VERTEX = mix(VERTEX,root,.93*near_eye);
	float depth_snow = textureLod(powder,(root.xz/25.+vec2(16.5))/vec2(33.),0.).r;
	VERTEX = mix(VERTEX,root,.51*seasons.w+.23*depth_snow);
	float worn = textureLod(footpaths,root.xz/vec2(800.)+.5,0.).r;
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
	vec3 look = normalize(VERTEX-CAMERA_POSITION_WORLD);
	against_light = smoothstep(.22,.99,dot(look,sun_ray))*smoothstep(.0,.24,sun_ray.y)*height;
	float length_scale = INSTANCE_CUSTOM.x;
	float lean = height * height * length_scale * (1.-near_eye);
	float force = length(wind - ambient);
	float response = force / (2.0 + force);
	vec2 bend = wind / (1.1 + length(wind));
	// The tips flutter in the passing front while the stems recover more slowly.
	float tremor = sin(elapsed * 24.0 + INSTANCE_CUSTOM.y + phase);
	vec2 flutter = vec2(sin(phase + INSTANCE_CUSTOM.y), cos(phase * 1.4)) * 0.035;
	flutter += vec2(-bend.y, bend.x) * tremor * response * height * 0.15;
	VERTEX.xz += (bend + flutter) * lean;
	VERTEX.y -= dot(bend, bend) * lean * 0.6;
	vec2 fold = MODEL_MATRIX[0].xz*(UV.x-.5);
	NORMAL = normalize(vec3(fold.x-bend.x,1.,fold.y-bend.y));
	vec3 base = mix(vec3(0.018, 0.07, 0.009), vec3(0.085, 0.19, 0.021), recovery);
	float meadow = .5 + .23 * sin(root.x * .52 + sin(root.z * .66)) + .27 * cos(root.z * .36 + root.x * .14);
	vec3 tip = mix(vec3(.047,.21,.083), vec3(.364,.394,.077), meadow * .72 + INSTANCE_CUSTOM.w * .28);
	base = mix(base, vec3(.019,.129,.092), 1. - meadow);
	bead = dew*(1.-response)*smoothstep(.82,.97,INSTANCE_CUSTOM.z)*smoothstep(.28,.93,sin(root.x*7.4+root.z*5.1+phase*.34));
	if (INSTANCE_CUSTOM.w>1.5) {
		base = vec3(.087,.146,.026);
		tip = mix(vec3(.215,.245,.042),vec3(.77,.564,.163),smoothstep(.67,.96,height));
	}
	vec2 shade_uv = root.xz+sun_ray.xz*smoothstep(.0,.23,sun_ray.y)*(2.3/max(.35,sun_ray.y));
	float shade = textureLod(overhang,shade_uv/overhang_span+.5,0.).r;
	float dapple = sin(root.x*3.31+phase*.26)*cos(root.z*4.28+sin(phase*.56));
	float gap = smoothstep(.24,.8,dapple)*shade*smoothstep(.08,.43,sun_ray.y);
	float pool = smoothstep(.28,.83,.5+.28*sin(root.x*1.24+root.z*.67)+.25*cos(root.z*1.97+root.x*.41));
	against_light *= (1.-.74*shade)*(1.-.81*cloud_shadow);
	tip *= mix(vec3(1.),vec3(.42,.63,.76),shade);
	tip *= mix(vec3(.7,.83,.86),vec3(1.16,1.09,.91),pool);
	base *= 1.-.42*shade;
	tip += gap*vec3(.28,.22,.041);
	// Low leaves stay in the cool shadow of their neighbours.
	base *= vec3(.74,.87,.97);
	tip *= mix(vec3(.56,.76,.82),vec3(1.11,1.06,.92),smoothstep(.14,.91,height));
	float pool_light = smoothstep(.11,.86,pool)*smoothstep(.03,.38,sun_ray.y)*(1.-cloud_shadow);
	tip *= mix(vec3(.59,.74,.8),vec3(1.19,1.08,.86),pool_light);
	tip *= .76+.32*recovery;
	float sheen = response * height * (0.58 + 0.14 * tremor);
	float flush = smoothstep(.21,.78,meadow*.58+pool*.42);
	tip *= mix(vec3(.77,1.09,.84),vec3(1.21,1.14,.71),flush)*seasons.x + vec3(1.-seasons.x);
	tip *= mix(vec3(1.),vec3(.55,.82,.89),seasons.y*(1.-pool*.73));
	base = mix(base,vec3(.124,.076,.023),seasons.z*.81);
	tip = mix(tip,mix(vec3(.52,.18,.031),vec3(.91,.59,.126),flush),seasons.z*.84);
	base = mix(base,vec3(.29,.26,.21),seasons.w*.72);
	tip = mix(tip,vec3(.77,.84,.87),min(1.,seasons.w*(.66+.32*pool)+depth_snow));
	// Cool occlusion at the sheath gives way to a thin sunlit edge.
	base *= mix(vec3(.48,.62,.74),vec3(.79,.83,.76),pool_light);
	tip = mix(tip,tip*vec3(1.41,1.12,.61),pool_light*flush*(1.-seasons.w));
	blade_color = mix(base, tip, height * 0.52 + height * height * 0.48) * (1.0 + 0.21 * length(bend) + sheen);
}

void fragment() {
	// Both sides of a curved blade share a sky-facing lighting normal.
	if (!FRONT_FACING) NORMAL = -NORMAL;
	float rib = 1.-smoothstep(.04,.36,abs(UV.x-.5));
	ALBEDO = blade_color*(.89+.14*rib+.12*UV.x);
	float lip = smoothstep(.27,.49,abs(UV.x-.5));
	float resolved = 1.-smoothstep(.11,.37,fwidth(UV.x));
	ALBEDO *= 1.+.07*lip+.086*sin(UV.x*23.)*UV.y*resolved;
	BACKLIGHT = blade_color*UV.y*vec3(.32,.28,.15);
	ALBEDO += against_light*vec3(.101,.078,.008)*(.31+lip);
	float drop = smoothstep(.885,.96,UV.y)*(1.-smoothstep(.975,1.,UV.y));
	EMISSION = blade_color*vec3(.57,.43,.099)*against_light + vec3(1.35,1.17,.76)*drop*bead*resolved+against_light*lip*vec3(.063,.049,.004);
}
