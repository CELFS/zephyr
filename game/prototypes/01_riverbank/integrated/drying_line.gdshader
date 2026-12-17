shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform sampler2D textile : source_color,filter_linear_mipmap;
uniform sampler2D thread : filter_linear_mipmap,repeat_enable;
uniform float elapsed;
uniform vec2 air;
void vertex() {
	float drop = 1.-UV.y;
	float t = elapsed*3.1+UV.x*4.+drop*1.7;
	float force = min(1.,length(air)*.31);
	VERTEX.z += drop*(.043*sin(t)+.016*sin(19.*UV.x+drop*3.)+air.y*.1);
	VERTEX.x += drop*air.x*.075;
	VERTEX.y += drop*drop*(force*.4+.026*sin(t*1.7));
	NORMAL = normalize(vec3(-.16*cos(t*2.),.06+.25*force,1.));
}
void fragment() {
	vec3 ink = texture(textile,UV).rgb;
	float linen = texture(thread,UV*vec2(2.,2.5)).r;
	ALBEDO = ink*(.77+.32*linen-.12*smoothstep(.94,1.,UV.y));
	BACKLIGHT = ink*.23;
}
