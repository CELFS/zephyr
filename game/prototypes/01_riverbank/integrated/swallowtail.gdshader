shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;

uniform float beat;
uniform float rest;
uniform float dusk;

void vertex() {
	float a = sign(VERTEX.x) * mix(.31+.94*sin(beat),1.08+.21*sin(beat*.21),rest);
	a *= smoothstep(.003,.014,abs(VERTEX.x));
	mat2 fold = mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
	VERTEX.xy = fold*VERTEX.xy;
	NORMAL.xy = fold*NORMAL.xy;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = .68;
	BACKLIGHT = COLOR.rgb*.45;
	EMISSION = COLOR.rgb*(.11+.62*dusk);
}
