shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;

void vertex() {
	float extent = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(INV_VIEW_MATRIX[0].xyz * extent,0.),vec4(INV_VIEW_MATRIX[1].xyz * extent,0.),INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = abs(UV*2.-1.);
	float r = length(p);
	float beam = pow(max(0.,1.-min(p.x,p.y)*19.),3.) * max(0.,1.-r);
	ALBEDO = COLOR.rgb;
	ALPHA = (exp(-r*r*7.)*.43 + .62*beam + .62*(1.-smoothstep(.0,.17,r))) * COLOR.a;
}
