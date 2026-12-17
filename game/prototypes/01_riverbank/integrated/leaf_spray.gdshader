shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform sampler2D branch : filter_linear_mipmap, repeat_disable;
uniform float elapsed;
uniform vec3 breeze;
uniform float dusk;
uniform vec3 eye_wind;
uniform vec3 eye;
varying vec3 tint;

void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	float phase = dot(p,vec3(.81,.52,1.65));
	float flex = (1.-UV.y)*(1.-UV.y);
	vec3 air = breeze + eye_wind*(1.-smoothstep(1.,9.,distance(eye,p)));
	VERTEX += flex*(.045*air/(.45+length(air))+vec3(.016*sin(phase+elapsed*2.8),.029*sin(phase+elapsed*3.7),.01*cos(phase)));
	float cluster = sin(p.x*1.89+p.y*.46+cos(p.z*1.21))+sin(p.z*1.54-p.x*.37);
	float light = smoothstep(-.77,1.62,cluster+NORMAL.y*.46);
	tint = COLOR.rgb*mix(vec3(.77,.85,.89),vec3(1.32,1.16,.86),light);
}

void fragment() {
	vec4 leaf = texture(branch,UV);
	float close = smoothstep(.28,.93,length(VERTEX));
	if (leaf.a*close < mix(.43,.16,smoothstep(10.,48.,length(VERTEX)))) discard;
	vec3 tone = tint*(.35+.82*leaf.r);
	ALBEDO = tone;
	BACKLIGHT = tone*vec3(.51,.44,.21)*(1.-dusk*.68);
	ROUGHNESS = .91;
}
