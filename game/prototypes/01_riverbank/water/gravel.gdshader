shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D stones : source_color,repeat_enable,filter_linear_mipmap;
varying vec2 river;
void vertex() {
	float edge = smoothstep(.72,1.,UV2.x);
	VERTEX.y -= mix(.81,.025,edge);
	river = (MODEL_MATRIX * vec4(VERTEX,1.)).xz;
}

float grain(vec2 p) {
	vec3 q = fract(p.xyx*vec3(.133,.109,.118));
	q += dot(q,q.yzx+31.79);
	return fract((q.x+q.y)*q.z);
}

float sediment(vec2 p) {
	vec2 cell = floor(p);
	vec2 d = smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(grain(cell),grain(cell+vec2(1.,0.)),d.x),
		mix(grain(cell+vec2(0.,1.)),grain(cell+1.),d.x),d.y);
}

void fragment() {
	float silt = sediment(river*vec2(.89,.41));
	float sand = sediment(river*vec2(2.6,1.21)+silt*1.9);
	float shallows = smoothstep(.58,1.,UV2.x+.23*(silt-.5));
	vec3 bed = mix(vec3(.007,.052,.063),vec3(.069,.154,.123),silt);
	ALBEDO = mix(bed,vec3(.29,.247,.139),shallows*(.48+.37*sand));
	if (length(VERTEX)<22. && shallows>.05) {
		vec3 gravel = texture(stones,river*.31).rgb;
		ALBEDO = mix(ALBEDO,gravel*vec3(.78,.92,.84),shallows*(1.-smoothstep(9.,22.,length(VERTEX))));
	}
}
