shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;

varying vec3 paper;
void vertex() {
	paper = VERTEX;
}

void fragment() {
	vec2 fold = vec2(abs(paper.z)+.19*paper.y,paper.y-.26*abs(paper.z));
	float ticket = step(.092,abs(paper.x))*smoothstep(.014,.024,fold.y)*(1.-smoothstep(.093,.1,fold.y));
	float rule = 1.-smoothstep(.001,.003,abs(fold.y-.07));
	float marks = step(.4,fract(fold.x*10.))*step(.52,fract(fold.y*71.));
	ALBEDO = mix(COLOR.rgb,vec3(.096,.154,.148),ticket*max(.6*rule,.32*marks));
	// A faded ferry seal on the folded timetable. Soften the ink at a distance.
	vec2 stamp = vec2(paper.z-.045,paper.y-.246);
	float width = max(.0015,fwidth(length(stamp)));
	float ring = 1.-smoothstep(.004,.004+width,abs(length(stamp)-.061));
	float stripe = (1.-smoothstep(.035,.035+width,abs(stamp.x))) *
		(1.-smoothstep(.004,.004+width,abs(abs(stamp.y)-.014)));
	ALBEDO = mix(ALBEDO,vec3(.55,.084,.044),.79*max(ring,stripe)*(1.-smoothstep(.012,.045,width)));
	// Keep the folds legible in deep shade under the riverbank tree.
	vec2 grain = fold*vec2(814.,573.);
	float fibre = sin(grain.x+2.*sin(grain.y*.19))*sin(grain.y+grain.x*.41);
	float damp = 1.-smoothstep(-.018,.034,paper.y+fibre*.003);
	ALBEDO *= (1.+fibre*.031*(1.-smoothstep(.002,.009,width)))*mix(vec3(1.),vec3(.69,.62,.53),damp);
	BACKLIGHT = ALBEDO*vec3(.25,.21,.13);
	float edge = smoothstep(.04,.21,paper.y);
	float facing = dot(NORMAL,VIEW);
	ALBEDO *= mix(vec3(.93,.84,.72),vec3(1.,.99,.92),edge);
	EMISSION = ALBEDO * (.089+.087*edge+.035*(1.-abs(facing)));
	ROUGHNESS = 0.92;
}
