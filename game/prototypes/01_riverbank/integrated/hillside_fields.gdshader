shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;

uniform vec3 breeze;
uniform vec3 gust_center;
uniform vec3 gust;
uniform float ripeness;
uniform float winter;
uniform float harvest;
uniform bool tea;
varying vec3 tint;

void vertex() {
	vec3 p = MODEL_MATRIX[3].xyz;
	float h = max(0.,VERTEX.y);
	float ripple = sin(TIME*2.2+p.x*.62+p.z*.48)+.46*sin(p.z*1.73-p.x*.94+TIME*3.7);
	vec3 force = breeze*.074+gust*.23*(1.-smoothstep(.3,6.,distance(p,gust_center)));
	float row = .5+.5*sin(p.x*.67+p.z*.24);
	float cut = smoothstep(.0,.39,harvest-row*.59);
	VERTEX.y *= 1.-cut*(tea ? .23 : .61)-winter*.21;
	VERTEX.xz += h*h*(force.xz+vec2(.052,.038)*ripple);
	tint = mix(COLOR.rgb,tea ? vec3(.41,.54,.109) : vec3(.91,.57,.106),ripeness*smoothstep(.18,1.,h));
	tint = mix(tint,vec3(.71,.79,.82),winter*smoothstep(.12,.85,h));
	tint *= (.83+.17*sin(p.x*3.1+p.z*.8)+.09*ripple)*mix(.61,1.08,smoothstep(.06,.91,h));
}
void fragment() {
	ALBEDO = tint;
	BACKLIGHT = tint*.24;
}
