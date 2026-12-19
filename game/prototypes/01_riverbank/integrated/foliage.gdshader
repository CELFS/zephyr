shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;

uniform vec4 regions[24];
uniform vec4 flows[24];
uniform int source_count;
uniform int swirl_count;
uniform vec3 breeze;
uniform float elapsed;
uniform bool fabric = false;
varying vec2 threads;

void vertex() {
	threads = VERTEX.xy;
	vec3 base = MODEL_MATRIX[3].xyz;
	vec3 air = breeze;
	float phase = elapsed * 2.9 + dot(base.xz, vec2(0.7, 0.39));
	for (int i = 0; i < source_count; i++) {
		vec3 d = base - regions[i].xyz;
		float w = max(0., 1. - dot(d,d) / (regions[i].w * regions[i].w));
		air += (i < swirl_count ? vec3(-d.z, 0., d.x) : flows[i].xyz) * flows[i].w * w * w;
	}
	float h = abs(VERTEX.y);
	float force = length(air);
	vec3 lean = air / (1.25 + force);
	if (fabric) {
		float ripple = sin(phase * 2.1 + VERTEX.x * 11. + VERTEX.y * 5.);
		VERTEX.z += h * ripple * (0.05 + length(lean) * 0.18);
		VERTEX.y += h * length(lean) * 0.54;
	} else {
		vec3 away = base-CAMERA_POSITION_WORLD;
		float brushing = (1.-smoothstep(.21,.92,length(away.xz)))*(1.-smoothstep(.84,1.48,abs(away.y)));
		VERTEX.y -= h * (dot(lean, lean) * 0.42+.83*brushing);
		lean.xz += away.xz*brushing*1.34;
	}
	VERTEX += inverse(mat3(MODEL_MATRIX)) * (lean + vec3(0.04 * sin(phase),0.,0.025 * cos(phase))) * h * h;
}

void fragment() {
	if (!fabric && dot(VERTEX,VERTEX)<.104) discard;
	vec3 cloth = COLOR.rgb;
	if (fabric) {
		vec2 yarn = threads*vec2(103.,91.);
		float close = 1.-smoothstep(.14,.52,max(fwidth(yarn.x),fwidth(yarn.y)));
		float weave = sin(yarn.x*6.283)*sin(yarn.y*6.283);
		float pleats = .5+.5*sin(threads.x*21.+sin(threads.y*2.9+elapsed*1.7));
		cloth *= (.72+.28*pleats+.14*weave*close)*mix(vec3(.72,.79,.91),vec3(1.08,1.04,.94),smoothstep(.01,.31,abs(threads.y)));
	} else {
		cloth *= mix(vec3(.53,.68,.79),vec3(1.,.97,.83),smoothstep(.02,.89,threads.y));
	}
	ALBEDO = cloth;
	BACKLIGHT = cloth * .26;
}
