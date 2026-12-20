shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform float elapsed;
uniform float sunlight;
varying float glint;
void vertex() {
	float stroke = elapsed*7. + float(INSTANCE_ID)*2.3;
	VERTEX.x += sin(stroke - VERTEX.z*9.) * (.009+.114*smoothstep(-.08,.49,VERTEX.z));
	vec3 p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	glint = smoothstep(.56,.99,sin(p.z*10.+p.x*7.-elapsed*2.6))*sunlight;
}
void fragment() {
	ALBEDO = COLOR.rgb*vec3(.78,.96,.97)+vec3(.16,.25,.23)*glint;
	EMISSION = COLOR.rgb*vec3(.08,.13,.15)*glint;
	ROUGHNESS = .48;
}
