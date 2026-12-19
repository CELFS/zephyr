shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;

uniform vec4 regions[24];
uniform vec4 flows[24];
uniform int source_count;
uniform int swirl_count;
uniform vec3 breeze;
uniform float elapsed;
uniform bool fabric = false;

void vertex() {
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
	ALBEDO = COLOR.rgb;
	BACKLIGHT = COLOR.rgb * 0.32;
}
