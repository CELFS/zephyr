shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Preserve the drawing's pigment under backlighting, including at dusk.
void fragment() {
	vec3 ink = COLOR.rgb;
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = ink * 0.68;
	EMISSION = ink * (0.41 + 0.33 * edge * edge);
	ROUGHNESS = 0.54;
	SPECULAR = 0.26;
}
