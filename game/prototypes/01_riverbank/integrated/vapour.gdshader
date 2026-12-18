shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
varying float seed;

void vertex() {
	vec3 center = (VIEW_MATRIX*MODEL_MATRIX[3]).xyz;
	seed = dot(MODEL_MATRIX[3].xz,vec2(.54,.22));
	vec2 span = vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
	POSITION = PROJECTION_MATRIX*vec4(center+vec3(VERTEX.xy*span,0.),1.);
}

void fragment() {
	vec2 p = UV*2.-1.;
	float ridge = sin(p.x*8.+seed)*.11+sin(p.x*21.+seed*.73)*.039;
	p.y += ridge*(1.-abs(p.x));
	float veil = 1.-smoothstep(.06,.97,dot(p,p));
	ALBEDO = COLOR.rgb*mix(vec3(1.15,1.1,1.),vec3(.64,.76,.88),UV.y);
	ALPHA = COLOR.a*veil*veil;
}
