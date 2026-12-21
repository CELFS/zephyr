shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
uniform vec4 seasons;
uniform float wetness;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
// Red stores oak fibres, green lime pits and blue clay inclusions.
uniform sampler2D finishes : repeat_enable,filter_linear_mipmap;
// Packed tangent slope, roughness and reflectance. Procedural meshes use local projection.
uniform sampler2D relief : repeat_enable,filter_linear_mipmap;
uniform bool grain_uv = false;
uniform float relief_range = 24.;
uniform int finish_kind;
uniform bool river_stone = false;
uniform bool simple_canopy = false;
uniform vec3 face_motion;
varying vec3 local;
varying vec3 direction;
void vertex() {
	local = VERTEX;
	direction = NORMAL;
	if (finish_kind == 9) {
		float front = smoothstep(.07,.14,-local.z);
		float jaw = front*(1.-smoothstep(.553,.616,local.y));
		float cheek = front*(1.-smoothstep(.014,.062,abs(local.y-.628)))*smoothstep(.018,.078,abs(local.x));
		VERTEX.y -= .017*face_motion.x*jaw;
		VERTEX.z += .005*face_motion.x*jaw;
		VERTEX.y += cheek*(.006*face_motion.y+.002*face_motion.z);
		VERTEX.z -= cheek*.004*max(.0,face_motion.y);
	}
	if (finish_kind == 11) {
		// Petals emerge after the pads and close before the winter dieback.
		float flower = smoothstep(.16,.42,COLOR.r);
		float bloom = .47*seasons.x+seasons.y+.12*seasons.z;
		VERTEX *= mix(1.-seasons.w,bloom,flower);
		VERTEX.y -= .12*seasons.w;
	}
	if (river_stone) {
		// World scale grain and a common wet line across stones of different sizes.
		vec3 at = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
		local = vec3(at.x,at.y-INSTANCE_CUSTOM.x,at.z);
		COLOR.rgb *= mix(vec3(.69,.82,.92),vec3(1.18,1.05,.93),INSTANCE_CUSTOM.y);
		direction = normalize(MODEL_NORMAL_MATRIX*NORMAL);
	}
}
void fragment() {
	SPECULAR = 0.;
	vec3 tint = COLOR.rgb;
	vec2 plane = vec2(local.x + .61*local.z,local.y + .16*local.z);
	float tone;
	if (finish_kind == 11) {
		tint = mix(tint,vec3(.34,.177,.025),.74*seasons.z);
		tone = .91+.17*seasons.y;
		BACKLIGHT = tint*.19;
		ROUGHNESS = .58;
	} else if (finish_kind == 10) {
		float leaf = smoothstep(.003,.045,tint.g-tint.r);
		float fibre = texture(grain,plane*vec2(3.6,.68)).r;
		tint *= mix(vec3(1.),vec3(.79,1.14,1.11),leaf*seasons.y);
		tint = mix(tint,vec3(.54,.24,.043),seasons.z*leaf*(.7+.3*fibre));
		tint = mix(tint,vec3(.32,.27,.17),leaf*seasons.w);
		tint = mix(tint,vec3(.82,.88,.91),seasons.w*smoothstep(.23,.8,direction.y));
		tone = .72+.54*fibre;
		ROUGHNESS = .89;
	} else if (finish_kind == 7) {
		vec2 face = local.xz+local.y*vec2(.37,.76);
		float worn = texture(grain,face*.63).r;
		float speck = texture(grain,face*2.41+direction.xy*.014).r;
		float seam = texture(grain,local.xy*vec2(.67,1.52)+local.z*.41).r;
		float moss = smoothstep(.18,.71,direction.y+.52*(worn-.5))*smoothstep(.43,.62,worn*.61+speck*.29+seam*.23);
		float wet = 1.-smoothstep(-.083,.087,local.y+.06*(speck-.5));
		float band = smoothstep(.42,.58,seam+.17*sin(32.*local.y+5.*worn));
		tint *= mix(vec3(.72,.84,.93),vec3(1.12,1.05,.91),band);
		tint = mix(tint,vec3(.082,.143,.036),moss*(.62+.32*speck));
		tint *= 1.-.26*wet*(1.-moss);
		if (river_stone) {
			float tide = 1.-smoothstep(.0,.036,abs(local.y-.055+.05*(speck-.5)));
			tint += vec3(.08,.071,.047)*tide*(1.-moss);
			tint *= mix(vec3(.69,.78,.83),vec3(1.),smoothstep(-.04,.16,local.y));
		}
		tone = (.42+.31*worn+.49*speck+.21*seam)*(1.-wet*.39);
		ROUGHNESS = .91-.58*wet;
	} else if (finish_kind == 8) {
		vec2 cloth = plane*vec2(1.4,1.);
		float dye = texture(grain,cloth*.48).r;
		vec2 thread = cloth*137.;
		float visible = 1.-smoothstep(.18,.59,max(fwidth(thread.x),fwidth(thread.y)));
		float weave = sin(thread.x*6.283)*sin(thread.y*6.283);
		tone = .82+.32*dye+visible*.13*weave;
		tint *= mix(vec3(.87,.92,.98),vec3(1.07,1.04,.94),smoothstep(-.15,.38,local.y));
		ROUGHNESS = .94;
		BACKLIGHT = tint*.17;
	} else if (finish_kind == 9) {
		float grain_value = texture(grain,plane*1.9).r;
		float soft = smoothstep(.53,.72,local.y);
		tone = .84+.13*grain_value+.11*soft;
		float cheek = 1.-smoothstep(.0,.046,length(vec2(abs(local.x)-.079,local.y-.631)));
		tint = mix(tint,vec3(.91,.25,.144),cheek*smoothstep(.095,.14,-local.z)*max(.0,face_motion.y)*.19);
		float edge = 1.-clamp(abs(dot(NORMAL,VIEW)),.0,1.);
		BACKLIGHT = tint*vec3(.36,.16,.09)*edge;
		ROUGHNESS = .83;
	} else if (finish_kind == 0) {
		float warp = texture(grain,plane*.17).r;
		float grain_line = texture(grain,plane*vec2(1.14,.097)+warp*.07).r;
		float fissure = texture(grain,plane*vec2(2.32,.42)+grain_line*.094).r;
		tone = .43+.65*grain_line+.39*fissure;
		float ridges = smoothstep(.31,.56,fissure)-smoothstep(.56,.8,fissure);
		tone *= .81+.29*ridges;
		float lichen = smoothstep(.61,.71,warp*.59+fissure*.41);
		tint = mix(tint,vec3(.38,.41,.237),lichen*.62);
		tone *= .76+.24*smoothstep(.18,.39,fissure);
		float foot = 1.-smoothstep(.0,.78,local.y);
		tone *= 1.-.26*foot;
		float shelf = smoothstep(.45,.76,warp+.24*direction.y);
		tint = mix(tint,vec3(.089,.128,.032),shelf*foot*.84);
		tint = mix(tint,vec3(.235,.244,.117),.63*smoothstep(.49,.79,warp)*smoothstep(.17,.54,grain_line));
	} else if (finish_kind == 6) {
		float tuft = texture(grain,plane*.59).r;
		float frost = smoothstep(.16,.79,direction.y+.34*tuft)*seasons.w;
		tone = .72+.61*tuft;
		tint *= mix(vec3(.76,.89,1.02),vec3(1.04,1.14,.91),smoothstep(1.,7.,local.y));
		tint = mix(tint,vec3(.69,.79,.8),.71*frost);
	} else if (finish_kind == 1) {
		float dapple = texture(grain,plane*.139).r;
		if (!simple_canopy && length(VERTEX)<43.) {
			vec3 weights = abs(direction*direction*direction);
			weights /= max(.001,weights.x+weights.y+weights.z);
			float detail = dot(weights,vec3(texture(grain,local.zy*.139).r,texture(grain,local.xz*.139).r,texture(grain,local.xy*.139).r));
			dapple = mix(detail,dapple,smoothstep(26.,43.,length(VERTEX)));
		}
		float veins = texture(grain,(local.xz+local.y*vec2(.57,.21))*.48).r;
		tone = .48+.65*dapple+.33*veins;
		tone *= .81+.22*smoothstep(-.85,1.1,local.y);
		float crown_light = smoothstep(.32,.67,.69*dapple+.31*veins);
		tint *= mix(vec3(.79,.86,.92),vec3(1.13,1.08,.92),crown_light);
		tint = mix(tint,tint*vec3(1.28,1.12,.78),smoothstep(.51,.75,dapple));
		vec3 copper = mix(vec3(.39,.094,.032),vec3(.95,.48,.058),crown_light);
		tint = mix(tint,copper,seasons.z*(.61+.28*veins));
		tint *= vec3(1.,1.,1.) + seasons.x*vec3(.21,.18,.0) + seasons.y*vec3(-.09,.0,.12);
		tint = mix(tint,mix(vec3(.085,.115,.109),vec3(.73,.81,.79),smoothstep(.13,.86,direction.y)),seasons.w*.84);
		float rim = pow(max(0.,1.-abs(dot(NORMAL,VIEW))),3.);
		float filtered = smoothstep(.17,.69,veins*.6+.4*dapple);
		tone *= mix(.71,1.04,filtered);
		tint *= mix(vec3(.76,.91,.93),vec3(1.04,1.03,.86),filtered);
		tint *= mix(vec3(.83,.94,.96),vec3(1.18,1.11,.87),veins);
		BACKLIGHT = tint*(.32+.33*rim+.12*seasons.x);
		EMISSION = tint*rim*crown_light*.094;
	} else if (finish_kind == 2) {
		float nap = texture(grain,local.xz*.73+local.yz*vec2(2.9,.34)).r;
		float hair = texture(grain,vec2(local.x+local.y,local.z)*vec2(9.6,1.54)+nap*.073).r;
		tone = .73+.24*nap+.31*hair;
		tint += tint*.14*pow(1.-abs(dot(normalize(NORMAL),VIEW)),3.);
	} else {
		vec3 face = abs(cross(dFdx(local),dFdy(local)));
		vec2 boards = face.y>max(face.x,face.z) ? local.xz : (face.x>face.z ? local.zy : local.xy);
		if (finish_kind == 4) {
			float plaster = texture(grain,boards*.23).r;
			float lime = texture(finishes,boards*.76).g;
			float foot = 1.-smoothstep(.07,.42+plaster*.52,local.y);
			float rain = texture(grain,boards*vec2(.74,.062)).r;
			tint = mix(tint,tint*vec3(.59,.64,.46),foot*smoothstep(.21,.67,rain));
			tone = .58+.37*plaster+.35*lime;
			tint = mix(tint,vec3(.96,.896,.744),.21*(1.-foot));
			float flake = smoothstep(.55,.69,plaster+.16*(lime-.5))*(.21+.79*foot);
			tint = mix(tint,vec3(.39,.274,.165),flake*.64);
			float runoff = smoothstep(.52,.72,rain)*(1.-smoothstep(.31,2.24,local.y));
			tone *= 1.-.19*runoff-wetness*(.21*foot+.13*runoff);
			float lintel = smoothstep(2.39+rain*.42,3.4,local.y);
			float splash = smoothstep(.25,.8,rain)*(1.-smoothstep(.0,.48,local.y));
			tone *= 1.-.42*lintel-.19*splash;
			tint *= mix(vec3(1.04,1.,.96),vec3(.87,.92,1.),lintel);
			ROUGHNESS = .96;
		} else if (finish_kind == 5) {
			vec2 pitch = vec2(local.x,local.z+sign(local.z)*.21*(5.-local.y));
			float clay = texture(grain,pitch*.51).r;
			float crust = texture(finishes,pitch*1.36).b;
			float moss = smoothstep(.52,.72,clay*.74+crust*.26);
			tint = mix(tint,vec3(.125,.154,.046),moss*(local.z<0. ? .8 : .36));
			tone = .46+.38*clay+.45*crust;
			tint *= mix(vec3(.82,.88,.93),vec3(1.16,1.01,.92),smoothstep(.21,.89,direction.y));
			tone *= 1.-wetness*(.18+.14*crust)*(1.-seasons.w*.68);
			float dust = smoothstep(.52,.79,clay)*smoothstep(.23,.76,crust);
			tint = mix(tint,vec3(.49,.27,.128),dust*.34);
			tint = mix(tint,vec3(.77,.82,.88),smoothstep(.1,.63,direction.y)*seasons.w*.68);
			ROUGHNESS = .84;
		} else {
		float wash = texture(grain,boards*.18).r;
		float fleck = texture(finishes,boards*vec2(.34,1.26)+wash*.023).r;
		float ring = texture(grain,boards*vec2(.32,3.61)+fleck*.077).r;
		tone = .36+.26*wash+.71*fleck+.24*ring;
		float eave = smoothstep(2.48,3.36,local.y)*(1.-smoothstep(3.36,3.65,local.y));
		tone *= 1.-.28*eave-.22*(1.-smoothstep(.08,.57,local.y))*abs(direction.z);
		}
	}
	if (finish_kind == 3 || finish_kind == 5) {
		float distance_m = length(VERTEX);
		float near_weight = 1.-smoothstep(relief_range*.52,relief_range,distance_m);
		float exposed = clamp(direction.y*.6+.48,.0,1.);
		float damp = wetness*exposed*(1.-seasons.w*.76);
		ROUGHNESS = .84-.32*damp;
		SPECULAR = .14+.24*damp;
		if (near_weight>.001) {
			vec3 n = abs(direction);
			vec2 grain_plane = n.y>max(n.x,n.z) ? local.xz : (n.x>n.z ? local.zy : local.xy);
			vec2 coords = grain_uv ? UV : grain_plane*vec2(.58,1.23);
			vec4 layer = texture(relief,coords);
			float patina = layer.a-.63;
			tone *= 1.+near_weight*(patina*.73-.16*damp);
			ROUGHNESS = mix(ROUGHNESS,clamp(layer.b-.37*damp,.19,.98),near_weight);
			vec2 slope = layer.rg*2.-1.;
			if (grain_uv) {
				NORMAL = normalize(NORMAL+(TANGENT*slope.x+BINORMAL*slope.y)*near_weight*.63);
			} else {
				vec3 tilt = n.y>max(n.x,n.z) ? vec3(slope.x,0.,slope.y) : (n.x>n.z ? vec3(0.,slope.y,slope.x) : vec3(slope,0.));
				NORMAL = normalize(NORMAL+mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*tilt*near_weight*.36);
			}
		}
	}
	ALBEDO = tint*tone;
}
