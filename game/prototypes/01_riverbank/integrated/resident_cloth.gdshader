shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform vec3 linen : source_color;
uniform vec3 cuff : source_color;
uniform vec3 skin_tone : source_color;

void fragment() {
	float drop = UV.y;
	vec3 tint = mix(linen,sqrt(linen),.68);
	float fabric = 1.;
	if (UV2.x>3.5) {
		float edge = abs(UV.x);
		tint = vec3(.089,.181,.189);
		if (UV2.y<0. && edge<.62 && drop>.4) {
			tint = vec3(.134,.277,.284);
			if (edge>.58 || mod(drop-.4,.045)<.009 && drop<.51) tint = linen;
		}
	} else if (UV2.x>2.5) {
		tint = vec3(.134,.113,.117);
		tint *= 1.-.19*exp(-abs(drop-.394)*48.)+.14*smoothstep(.64,.66,drop);
	} else if (UV2.x>1.5) {
		tint = mix(skin_tone,sqrt(skin_tone),.81);
		if (drop>.494 && drop<.506) tint = mix(cuff,linen,.54);
		fabric = 0.;
	} else if (UV2.x>.5) {
		tint = drop>.34 ? mix(linen,cuff,.29) : cuff;
	} else {
		tint *= 1.-.22*smoothstep(.197,.281,drop)+UV2.y*2.;
	}
	vec2 weave = UV*vec2(17.,122.);
	float thread = 1.-smoothstep(.11,.49,max(fwidth(weave.x),fwidth(weave.y)));
	float edge = 1.-abs(dot(NORMAL,VIEW));
	tint *= 1.+.11*edge*edge;
	BACKLIGHT = tint*.16;
	ALBEDO = tint*(1.+.09*thread*fabric*sin(weave.x*6.283)*sin(weave.y*6.283));
	ROUGHNESS = .87;
}
