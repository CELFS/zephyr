shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;

uniform sampler2D print_map : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D fibres : filter_linear_mipmap, repeat_enable;
uniform float gust;
uniform float phase;
varying float fold;

void vertex() {
	float hem = smoothstep(-.57,.57,VERTEX.z);
	float wave = VERTEX.x*5.3 - TIME*3.4 + phase + VERTEX.z*3.;
	float lean = hem*hem*(.024+.076*abs(gust));
	fold = cos(wave)*lean;
	VERTEX.y += lean*(sin(wave)+.36*sin(wave*2.4))+.14*gust*hem;
	VERTEX.z -= hem*abs(gust)*.027;
	NORMAL = normalize(NORMAL+vec3(-5.3*fold,0.,-3.*fold));
}

void fragment() {
	vec2 weft = UV*vec2(13.,8.);
	float thread = texture(fibres,weft).r;
	vec3 ink = texture(print_map,UV).rgb;
	float fringe = 1.-smoothstep(.002,.013,min(UV.x,1.-UV.x));
	ink = mix(ink,vec3(.86,.60,.31),fringe*.8);
	ALBEDO = ink*(.84+.31*thread+.24*fold);
	BACKLIGHT = ALBEDO*.42;
	ROUGHNESS = .91;
}
