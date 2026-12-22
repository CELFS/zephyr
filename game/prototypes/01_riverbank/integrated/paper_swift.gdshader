shader_type spatial;
render_mode cull_disabled;
void vertex() {
	float wing = smoothstep(.054,.46,abs(VERTEX.x));
	float beat = sin(TIME*7.6)*(.32+.68*smoothstep(-.42,.72,sin(TIME*1.86)));
	VERTEX.y += wing*beat*.23;
	VERTEX.x *= 1.-.13*wing*beat*beat;
}
void fragment() {
	vec3 paper = COLOR.rgb;
	ALBEDO = paper;
	ROUGHNESS = .76;
	BACKLIGHT = paper*.38;
	EMISSION = paper*vec3(.46,.31,.13);
}
