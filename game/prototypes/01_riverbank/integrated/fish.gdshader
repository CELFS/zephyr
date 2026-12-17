shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform float elapsed;
void vertex() {
	float stroke = elapsed*7. + float(INSTANCE_ID)*2.3;
	VERTEX.x += sin(stroke - VERTEX.z*9.) * (.009+.114*smoothstep(-.08,.49,VERTEX.z));
}
void fragment() {
	ALBEDO = COLOR.rgb;
	EMISSION = COLOR.rgb * .26;
}
