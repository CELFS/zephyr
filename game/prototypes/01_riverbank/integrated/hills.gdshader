shader_type spatial;
render_mode specular_disabled;

uniform sampler2D cover : filter_linear, repeat_disable;
uniform float cover_span;
uniform vec2 porch;
uniform vec2 landing;
varying vec3 terrain;

float seed(vec2 p) {
	vec3 a = fract(p.xyx * vec3(.103,.113,.137));
	a += dot(a,a.yzx+19.19);
	return fract((a.x+a.z)*a.y);
}

float wash(vec2 p) {
	vec2 a = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(seed(a),seed(a+vec2(1,0)),f.x),mix(seed(a+vec2(0,1)),seed(a+1.),f.x),f.y);
}

void vertex() {
	terrain = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}

void fragment() {
	vec2 p = terrain.xz;
	float ground = wash(p*.044);
	float patch = wash(p*.19+ground*2.9);
	float far_bank = smoothstep(23.,96.,length(VERTEX));
	float herbs = mix(wash(p*.98+patch*1.56),patch,far_bank);
	float flecks = mix(wash(p*4.1),.5,far_bank);
	float tone = ground*.56 + patch*.26 + herbs*.13 + flecks*.05;
	vec3 turf = mix(vec3(.038,.146,.092),vec3(.24,.39,.082),smoothstep(.22,.61,tone));
	turf = mix(turf,vec3(.65,.49,.137),smoothstep(.53,.79,tone));
	vec3 granite = mix(vec3(.086,.121,.14),vec3(.39,.343,.279),patch*.8+herbs*.2);
	float slope = 1.-abs((INV_VIEW_MATRIX * vec4(NORMAL,0.)).y);
	float rock = smoothstep(.12,.32,slope+ground*.11) * smoothstep(2.,13.,terrain.y);
	float shelf = terrain.y*.32 + p.x*.073 + ground*2.7;
	float seam = smoothstep(.84,.98,sin(shelf))*smoothstep(.16,.48,slope);
	granite = mix(granite,vec3(.15,.166,.159),.48*far_bank);
	granite *= 1. - .19*seam;
	turf = mix(turf,granite,rock);
	turf = mix(turf,vec3(.107,.19,.15),far_bank*.29);
	turf = mix(turf,vec3(.66,.73,.78),smoothstep(68.,101.,terrain.y+12.*herbs) * (1.-smoothstep(.19,.6,slope)));
	float bank = 1.-smoothstep(.02,.42,terrain.y + (herbs-.5)*.26);
	turf = mix(turf,mix(vec3(.18,.119,.061),vec3(.64,.488,.285),patch),bank);
	vec2 path = landing - porch;
	float t = clamp(dot(p - porch,path) / dot(path,path),0.,1.);
	float track = length(p - porch - path*t);
	float dust = 1.-smoothstep(.33,.84,track + (herbs-.5)*.23 + (flecks-.5)*.18);
	turf = mix(turf,vec3(.49,.295,.125)*(.91+.26*flecks),dust);
	vec2 local = p / cover_span;
	float edge = 1.-smoothstep(.43,.50,max(abs(local.x),abs(local.y)));
	float shade = texture(cover,local+.5).r * edge;
	ALBEDO = turf*(.79+.31*herbs+.1*flecks)*mix(vec3(1.),vec3(.29,.47,.49),shade);
}
