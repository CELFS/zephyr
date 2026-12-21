shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform vec3 linen : source_color;
uniform vec3 cuff : source_color;
uniform vec3 skin_tone : source_color;
uniform float seated = 0.;

void vertex() {
	// Correct the apron over both knees after skinning. The back folds onto the seat.
	if (seated>0. && UV2.x>3.5 && UV2.x<4.5) {
		float along = clamp((.9-UV.y)/.58,0.,1.);
		float front = -UV2.y;
		float span = UV.x;
		float lip = smoothstep(.69,1.,along);
		float top = smoothstep(.08,.56,front);
		float fluting = .011*cos(span*18.)*along;
		float depth = mix(.163,.47,smoothstep(0.,.84,along));
		float y = mix(.9,.706,along)+top*(.21*along-.17*lip+fluting);
		float z = -front*mix(.16,depth,smoothstep(-.4,.23,front));
		z *= 1.+.38*span*span;
		vec3 lap = vec3(span*(.21+.076*along),y,z);
		VERTEX = mix(VERTEX,lap,seated);
		vec3 drape = vec3(span,.16+top*(1.-lip),-front*(.18+lip));
		NORMAL = normalize(mix(NORMAL,normalize(drape),seated));
	}
}

void fragment() {
	float drop = UV.y;
	vec3 tint = mix(linen,sqrt(linen),.68);
	float fabric = 1.;
	if (UV2.x>4.5) {
		tint = mix(skin_tone,sqrt(skin_tone),.81);
		float nail = smoothstep(.71,.81,drop)*(1.-smoothstep(.9,1.,drop))*(1.-UV2.y);
		tint *= 1.-.16*(1.-smoothstep(.0,.25,drop))+.084*nail;
		fabric = 0.;
	} else if (UV2.x>3.5) {
		float edge = abs(UV.x);
		tint = vec3(.089,.181,.189);
		if (UV2.y<0. && edge<.62 && drop>.4) {
			tint = vec3(.134,.277,.284);
			float stitch = abs(fract(UV.x*13.)-.5);
			float wave = .498+.009*abs(sin(UV.x*41.));
			if (edge>.58 || abs(drop-.438)<.007 || abs(drop-wave)<.006) tint = linen;
			if (abs(drop-.463)<.008 && stitch<.21) tint = mix(linen,cuff,.36);
			// Double topstitch on the turned pocket, with shadow below the lip.
			float pocket = max(edge*.28-.114,abs(drop-.634)-.084);
			float border = max(fwidth(pocket),.0008);
			tint *= 1.-.18*(1.-smoothstep(.0,.009,abs(pocket)));
			tint = mix(tint,linen,.44*(1.-smoothstep(.001,.001+border,abs(pocket+.008))));
			tint *= .86+.14*cos(UV.x*19.);
		}
	} else if (UV2.x>2.5) {
		tint = vec3(.134,.113,.117);
		float crease = abs(drop-.394+.017*sin(UV.x*2.));
		tint *= 1.-.19*exp(-crease*48.)+.14*smoothstep(.64,.66,drop);
		tint *= 1.-.14*(1.-smoothstep(.001,.009,abs(drop-.659)));
		tint *= 1.+.062*smoothstep(.963,.999,abs(cos(UV.x)));
	} else if (UV2.x>1.5) {
		tint = mix(skin_tone,sqrt(skin_tone),.81);
		if (drop>.494 && drop<.506) tint = mix(cuff,linen,.54);
		fabric = 0.;
	} else if (UV2.x>.5) {
		float seam = smoothstep(.19,.34,abs(fract(UV.x*3.183)-.5));
		tint = drop>.34 ? mix(linen,cuff,.29) : cuff;
		float binding = smoothstep(.331,.336,drop)-smoothstep(.343,.348,drop);
		tint = mix(tint,linen,binding*.48);
		if (abs(drop-.318)<.0028) tint = mix(tint,linen,seam*.62);
	} else {
		tint *= 1.-.22*smoothstep(.197,.281,drop)+UV2.y*2.;
		float fold = abs(drop-.224+.014*sin(UV.x*3.));
		tint *= 1.-.16*(1.-smoothstep(.003,.016,fold));
		tint = mix(tint,cuff,.24*(1.-smoothstep(.002,.006,abs(drop-.076))));
	}
	vec2 weave = UV*vec2(17.,122.);
	float thread = 1.-smoothstep(.11,.49,max(fwidth(weave.x),fwidth(weave.y)));
	float edge = 1.-abs(dot(NORMAL,VIEW));
	tint *= 1.+.11*edge*edge;
	BACKLIGHT = tint*.16;
	ALBEDO = tint*(1.+.09*thread*fabric*sin(weave.x*6.283)*sin(weave.y*6.283));
	ROUGHNESS = mix(.69,.89,fabric);
}
