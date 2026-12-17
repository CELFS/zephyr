shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;

void fragment() {
	ALBEDO = COLOR.rgb;
	// Keep the folds legible in deep shade under the riverbank tree.
	EMISSION = COLOR.rgb * 0.42;
	ROUGHNESS = 0.92;
}
