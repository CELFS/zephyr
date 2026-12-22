shader_type spatial;
render_mode world_vertex_coords, depth_draw_always, cull_disabled;

#include "res://systems/cloud_shade.gdshaderinc"
varying float shade;

uniform vec4 fowl[13];
uniform int bird_count;
uniform vec4 shoals[12];
uniform float night;
uniform vec3 sun_ray;
uniform float sky_light;
uniform vec3 moon_ray;
uniform float moonlight;
uniform float sunset;
uniform sampler2D riffles : repeat_enable,filter_linear_mipmap;
uniform sampler2D stones : source_color,repeat_enable,filter_linear_mipmap;
uniform float rainfall;
uniform float winter;
uniform sampler2D bank_cover : filter_linear,repeat_disable;
uniform float cover_span = 256.;
uniform bool simple_water = false;
uniform bool clear_stream = false;
uniform mat4 to_house;
uniform vec3 walls;
uniform vec3 roof;
uniform int shoal_count;
uniform vec3 mail_boat;
uniform vec3 landing_light;
uniform float elapsed;
uniform float speed;
uniform vec4 regions[24];
uniform vec4 flows[24];
uniform vec4 previous_regions[24];
uniform int source_count;
uniform int swirl_count;
uniform vec4 trail[12];
uniform vec2 hull;
uniform mat4 to_paper;
uniform vec2 hull_motion;
uniform vec3 backwater;
varying vec2 water_xz;
varying vec2 gust;
varying float wake;
varying vec2 current;

// Intersect the disturbed reflection ray with the cottage facade and its two roof planes.
vec4 cottage(vec3 origin, vec3 ray) {
	vec3 p = (to_house*vec4(origin,1.)).xyz;
	vec3 d = mat3(to_house)*ray;
	if (dot(p,p)>1050. || p.z<walls.z*.5 || d.z>-.06 || d.y<=.0) return vec4(0.);
	vec3 wall = p+d*((walls.z*.5-p.z)/d.z);
	float fade = 1.-smoothstep(490.,1050.,dot(p,p));
	if (abs(wall.x)<walls.x*.5 && wall.y>.0 && wall.y<walls.y) {
		float window = step(abs(abs(wall.x)-1.85),.71)*step(abs(wall.y-1.91),.78);
		float door = step(abs(wall.x),.52)*step(wall.y,2.34);
		return vec4(mix(vec3(.57,.44,.25),vec3(.032,.089,.073),max(window,door)),fade);
	}
	float rise = 2.*roof.y/roof.z;
	float denominator = d.y+d.z*rise;
	if (abs(denominator)<.001) return vec4(0.);
	float t = (walls.y+roof.y-p.y-p.z*rise)/denominator;
	vec3 tile = p+t*d;
	float hit = float(t>.0 && abs(tile.x)<roof.x*.5 && tile.z>.0 && tile.z<roof.z*.5);
	return vec4(.32,.105,.042,fade*hit);
}

// Project the paper folds along a reflected ray into the boat's own horizontal plane.
float folded_face(vec2 p, vec2 a, vec2 b, vec2 c) {
	vec2 u = b-a;
	vec2 v = c-a;
	vec2 w = p-a;
	float area = u.x*v.y-u.y*v.x;
	vec2 uv = vec2(w.x*v.y-w.y*v.x,u.x*w.y-u.y*w.x)*sign(area);
	float edge = min(min(uv.x,uv.y),abs(area)-uv.x-uv.y);
	return smoothstep(-.006,.006,edge)*smoothstep(.0,.003,abs(area));
}

vec2 paper_image(vec3 origin, vec3 ray) {
	vec3 d = mat3(to_paper)*ray;
	vec3 o = (to_paper*vec4(origin,1.)).xyz;
	if (d.y<.056 || o.y>.51) return vec2(0.);
	vec2 slant = d.xz/d.y;
	vec2 p = o.xz-slant*o.y;
	float side = o.x<0. ? -1. : 1.;
	vec2 seam = vec2(.14*side,0.)+.07*slant;
	vec2 rim = vec2(.26*side,0.)-.14*slant;
	vec2 foot = vec2(.115*side,0.)-.085*slant;
	vec2 ridge = -.51*slant;
	vec2 paper = vec2(0.);
	for (int i = 0; i<2; i++) {
		float end = float(i)*2.-1.;
		vec2 tip = vec2(0.,.72*end)-.34*slant;
		vec2 keel = vec2(0.,.37*end)+.07*slant;
		vec2 crease = vec2(0.,.41*end)-.085*slant;
		paper.x = max(paper.x,folded_face(p,seam,tip,keel));
		paper.y = max(paper.y,folded_face(p,seam,rim,tip));
		paper.y = max(paper.y,folded_face(p,ridge,foot,crease));
	}
	return paper;
}

void vertex() {
	water_xz = VERTEX.xz;
	current = clear_stream ? vec2((COLOR.r-.5)/.15,1.)*speed*(COLOR.g/.8) : vec2(0.,speed);
	// Broad cloud shadows interpolate across the river mesh, including the far reach.
	shade = clear_stream ? cloud_shade(riffles,water_xz,sun_ray,simple_water) : 0.;
	gust = vec2(0.0);
	for (int i = 0; i < source_count; i++) {
		vec3 offset = VERTEX - regions[i].xyz;
		float r2 = regions[i].w * regions[i].w;
		float weight = max(0.0, 1.0 - dot(offset, offset) / r2);
		if (i < swirl_count) {
			gust += vec2(-offset.z, offset.x) * flows[i].w * weight * weight;
			continue;
		}
		vec3 prior = VERTEX - previous_regions[i].xyz;
		float tail = max(0.0, 1.0 - dot(prior, prior) / r2);
		vec2 push = flows[i].xz + offset.xz * abs(flows[i].y) / regions[i].w;
		gust += push * (weight * weight * flows[i].w + tail * tail * previous_regions[i].w * 0.32);
	}
	wake = 0.0;
	if (distance(hull, water_xz) < 10.0) {
		for (int i = 0; i < 12; i++) {
			float age = elapsed - trail[i].z;
			float ring = distance(water_xz, trail[i].xy) - 0.18 - age * 0.74;
			wake += trail[i].w * max(0.0, 1.0 - age / 2.4) * exp(-ring * ring * 32.0);
		}
	}
	float phase = (UV.y - speed * elapsed) * 4.0 + UV.x * 1.7;
	float wave = 0.012 * sin(phase) + 0.006 * sin(UV.x * 5.0 + elapsed * 2.1);
	float sea = clear_stream ? smoothstep(173.,245.,VERTEX.z) : 0.;
	float swell = sin(VERTEX.z*.42+VERTEX.x*.16+elapsed*1.32)+.56*cos(VERTEX.x*.33-VERTEX.z*.21+elapsed*1.13);
	VERTEX.y += sea*swell*.081;
	VERTEX.y += (wave + 0.006 * wake) * (1.0 - smoothstep(0.8, 1.0, clear_stream ? UV2.x : abs(UV.x)));
}

void fragment() {
	float range_m = length(VERTEX);
	float ocean = clear_stream ? smoothstep(164.,237.,water_xz.y) : 0.;
	vec3 horizon_tint = mix(vec3(.018,.096,.071),vec3(.023,.133,.181),ocean);
	float swell = sin(dot(water_xz,vec2(.35,.86))+elapsed*1.74);
	vec3 far_water = horizon_tint*(1.-.19*shade)*(1.-night*.72)*(1.+.096*swell);
	if (simple_water && range_m>84.) {
		ALBEDO = far_water;
		ROUGHNESS = .39;
		SPECULAR = .14;
		EMISSION = vec3(.0);
		ALPHA = 1.;
	} else {
	float far_wave = smoothstep(17.,88.,range_m);
	float bank = clear_stream ? UV2.x : abs(UV.x);
	float light = 1. - night*.76;
	// Soften the running highlights behind the stone. Gusts and wakes stay visible.
	float shelter = 1.0 - smoothstep(0.68, 1.0, distance(water_xz, backwater.xy) / max(backwater.z, 0.001));
	float downstream = UV.y - elapsed * speed;
	float across = water_xz.x*2.3 + sin(water_xz.y*.42);
	float drift = dot(water_xz,vec2(.73,.34))-elapsed*.17;
	float wave = sin(downstream * 5.0 + sin(across)) + 0.42 * sin(downstream * 11.0 - across * 2.0);
	wave += 0.33 * sin(downstream * 8.0 + across * 4.7 + sin(downstream * 14.0));
	wave *= 1.-.72*far_wave;
	float strength = length(gust);
	float pressure = strength / (1.0 + strength);
	// Keep the wave phases fixed in world space as overlapping gusts change direction.
	vec2 direction = gust / max(strength, 0.01);
	vec2 phase = water_xz * 17.0 + vec2(wave, -wave) * 0.65;
	vec2 ripples = sin(phase - sign(direction) * elapsed * 13.0);
	float ripple = dot(ripples, direction * direction);
	float crest = sin(21.0 * downstream + 2.0 * wave + sin(across * 3.0));
	vec2 slope = vec2(sin(across + wave),wave)*.014;
	slope += .012*vec2(sin(27.*drift+wave),sin(15.*drift-2.*wave));
	// Two advected, elongated scales break up the regular waves along the current.
	if (clear_stream && range_m<35.) {
		// Cross-fade two short displacements so neighbouring currents never stretch apart.
		float a = fract(elapsed*.22);
		float b = fract(a+.5);
		vec2 flow_uv = (water_xz-current*(a*4.545))*vec2(.081,.245);
		float drift_a = texture(riffles,flow_uv).r;
		float drift_b = texture(riffles,(water_xz-current*(b*4.545))*vec2(.081,.245)).r;
		float curl = mix(drift_b,drift_a,1.-abs(a*2.-1.))-.5;
		float nearby = 1.-smoothstep(18.,35.,range_m);
		slope = mix(slope,slope*.82+curl*(vec2(.071,.16)+current*.044),nearby);
	}
	slope *= 1.0 - 0.55 * shelter;
	slope += direction * ripple * pressure * (.18+.11*light) + wake * vec2(0.04, -0.06);
	NORMAL = normalize(mat3(VIEW_MATRIX) * vec3(slope.x, 1.0, slope.y+UV2.y));
	float pools = .5 + .3 * sin(water_xz.x * .94 + sin(water_xz.y*.73)) + .2 * cos(water_xz.y * 1.1);
	vec3 water = mix(vec3(.002,.034,.031), vec3(.008,.123,.078),pools);
	water = mix(water,vec3(.094,.238,.157), smoothstep(.63,1.,bank+.13*(pools-.5)));
	float lace_edge = smoothstep(.934,.993,bank + .03 * sin(downstream * 6.8 + wave));
	water += light * lace_edge * vec3(.058,.082,.049) * (.54 + .34 * sin(wave));
	float glint = smoothstep(.916,1.,crest)*smoothstep(.45,1.31,wave);
	glint *= smoothstep(-.5,.94,sin(across*1.52+downstream+wave));
	glint *= 1.0 - 0.72 * shelter;
	float foam = smoothstep(0.62, 1.0, ripple) * pressure + smoothstep(0.48, 2.0, wake);
	float riffle = smoothstep(.039,.15,UV2.y)*smoothstep(.22,1.52,wave+crest);
	water += vec3(.16,.23,.19)*riffle*light;
	water *= 1. + .14*ripple*pressure*light;
	// Project the bank's actual canopy mask onto the disturbed reflection ray.
	vec3 ray = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	vec2 bank_uv = (water_xz+ray.xz*(4.1/max(.26,ray.y)))/cover_span+.5;
	float low_canopy = 0.;
	float branches = clear_stream ? texture(bank_cover,bank_uv).r : 0.;
	if (clear_stream && !simple_water && range_m<31.) {
		vec2 low_uv = (water_xz+ray.xz*(1.74/max(.16,ray.y)))/cover_span+.5;
		float low_bank = texture(bank_cover,low_uv).r;
		low_canopy = low_bank;
		branches = max(branches,low_bank*.86*(1.-smoothstep(17.,31.,range_m)));
	}
	branches *= 1.-smoothstep(.42,.5,max(abs(bank_uv.x-.5),abs(bank_uv.y-.5)));
	// Break up reflected crowns along the current without another reflection pass.
	float streak = smoothstep(.27,.87,crest*.25+.44+wave*.16+slope.y*3.1);
	float canopy = branches*(.68+.32*streak);
	water = mix(water,vec3(.004,.027,.022)+vec3(.041,.067,.012)*streak,canopy*.86);
	water += vec3(.009,.029,.023)*streak*(1.-canopy)*light*(1.-far_wave);
	water += vec3(.027,.043,.021)*light*branches*smoothstep(.71,1.,crest);
	// In the shallows the two crossing wave trains focus light on the bed.
	float bed_light = smoothstep(.46,.9,bank)*(1.-smoothstep(.942,1.,bank));
	vec2 glass = water_xz*vec2(8.1,6.43)+slope*7.;
	vec2 refraction = sin(glass+sin(glass.yx*1.37+drift)+vec2(wave*.51,-elapsed*.6));
	float filaments = (1.-smoothstep(.014,.18,abs(refraction.x+refraction.y*.83)))*.31;
	filaments *= smoothstep(.21,.74,ray.y)*(1.-smoothstep(9.,17.,range_m));
	if (clear_stream && bed_light>.01 && range_m<20. && water_xz.y<164.) {
		vec2 uv = water_xz*.31+slope*.144;
		vec3 stone = texture(stones,uv).rgb;
		float clarity = bed_light*(1.-smoothstep(8.,20.,range_m))*(1.-pressure*.64);
		vec3 gravel = stone*mix(vec3(.39,.72,.65),vec3(.84,.91,.63),bank);
		gravel *= 1.+filaments*light*(1.-branches)*1.7;
		water = mix(water,gravel+vec3(.008,.059,.046),clarity*.86);
	}
	water += vec3(.093,.124,.064)*bed_light*filaments*light*(1.-branches*.78);
	water += vec3(.05,.091,.085)*smoothstep(.29,.86,ray.y)*light*(1.-branches)*(1.-bank);
	ALBEDO = water + vec3(0.52, 0.75, 0.78) * (light*(glint*.26+foam*.25));
	ALBEDO *= 0.65 + 0.35 * smoothstep(0.18, 0.67, distance(hull, water_xz));
	// Shallow gravel and the moving silhouettes below the reflected light.
	float lace = sin(across * 4.2 + wave) * sin(downstream * 9.0 + wave);
	ALBEDO += vec3(.114,.087,.034) * light * smoothstep(0.70, 1.0, bank) * (0.72 + 0.42 * lace);
	if (!simple_water || range_m<23.) for (int i = 0; i < shoal_count; i++) {
		vec2 delta = water_xz - shoals[i].xy;
		float ring = abs(length(delta) - (1. - shoals[i].z) * shoals[i].w);
		ALBEDO += vec3(.56,.75,.73) * (1.-smoothstep(.0,.043,ring)) * shoals[i].z;
	}
	vec2 distorted = water_xz + slope * 1.4;
	float bow = distance(distorted, mail_boat.xy);
	float shore = distance(distorted, landing_light.xy);
	float copper = mail_boat.z * exp(-bow * 1.7) + landing_light.z * exp(-shore * 1.35);
	EMISSION = vec3(1.,0.42,0.09) * copper * (0.38 + 0.26 * crest);
	ALBEDO += vec3(0.11,0.16,0.18) * mail_boat.z * (1. - smoothstep(0.02,0.16,abs(bow - 1.18))) * (0.6 + 0.4 * wave);
	if (!simple_water || range_m<23.) for (int i = 0; i < bird_count; i++) {
		vec2 d = water_xz - fowl[i].xy;
		if (dot(d,d) > 2.25) continue;
		vec2 heading = vec2(sin(fowl[i].z),cos(fowl[i].z));
		float back = -dot(d,heading);
		float along = abs(dot(d,vec2(heading.y,-heading.x)));
		float rim = abs(along-.16-max(back,0.)*.36+.021*wave);
		float line = (1.-smoothstep(.0,.064,rim))*smoothstep(-.14,.22,back)*(1.-smoothstep(.22,1.31,back));
		float radius = length(d);
		ALBEDO *= .54+.46*smoothstep(.13,.46,radius);
		ALBEDO += vec3(.48,.66,.63) * (line*fowl[i].w+.25*smoothstep(.78,1.,sin(24.*radius-4.*elapsed))*(1.-smoothstep(.26,.79,radius)));
	}
	ALBEDO = mix(ALBEDO,ALBEDO*vec3(.47,.68,.87)+vec3(.008,.031,.051),night);
	ROUGHNESS = .33 + pressure*.07 + night*.18;
	SPECULAR = (.105-.057*night)*(1.-branches*.89);
	if (clear_stream && water_xz.y>164.) {
		float tide = smoothstep(164.,237.,water_xz.y);
		float roll = sin(water_xz.y*.42+water_xz.x*.16+elapsed*1.32)+.56*cos(water_xz.x*.33-water_xz.y*.21+elapsed*1.13);
		float shallow = smoothstep(.09,.99,bank);
		vec3 bay = mix(vec3(.014,.175,.199),vec3(.032,.102,.188),smoothstep(211.,410.,water_xz.y));
		bay = mix(bay,vec3(.089,.413,.352),shallow);
		float comb = sin(dot(water_xz,vec2(.35,.86))+elapsed*1.74+roll*.86);
		float white = smoothstep(.72,1.,shallow)*smoothstep(.12,.87,comb+.22*wave);
		bay += vec3(.014,.053,.031)*shallow*roll;
		bay *= 1.-far_wave*.16;
		ALBEDO = mix(ALBEDO,bay*(.91+.14*roll)+light*(.53*white+.39*glint+.26*foam),tide);
	}
	if (rainfall > .015 && range_m<48.) {
		vec2 patch_uv = water_xz*1.57;
		vec2 tile = floor(patch_uv);
		float phase = fract(sin(dot(tile,vec2(54.37,19.12)))*831.4);
		float age = fract(elapsed*1.72+phase);
		vec2 center = vec2(.36)+.28*fract(vec2(phase*7.,phase*13.));
		float d = length(fract(patch_uv)-center);
		float ring = 1.-smoothstep(.0,.038,abs(d-age*.33));
		ALBEDO += vec3(.33,.48,.52)*ring*(1.-age)*rainfall*(1.-smoothstep(24.,48.,range_m));
	}
	float ice_edge = winter*smoothstep(.64,.95,bank+.056*sin(water_xz.y*3.1)+.025*sin(water_xz.x*9.))*(1.-smoothstep(150.,205.,water_xz.y));
	ALBEDO = mix(ALBEDO,vec3(.47,.68,.75)+.09*crest,ice_edge*.82);
	float grazing = 1.0 - max(dot(NORMAL,VIEW),0.);
	// A broken path of sky and reflected light between the shadowed banks.
	float direct_light = sky_light*(1.-.79*shade);
	ALBEDO *= 1.-.19*shade;
	SPECULAR *= 1.-.61*shade;
	float gap_light = direct_light*(1.-branches*.87)*(1.-ice_edge);
	// Sky fill and scattered light in the water remain visible beneath bank shadows.
	float daylight = (1.-night)*(1.-ice_edge)*(1.-ocean);
	float sky_band = smoothstep(.23,.83,grazing)*(.32+.68*streak)*(1.-branches*.77);
	vec3 body = mix(vec3(.004,.044,.039),vec3(.013,.078,.058),pools);
	vec3 skylight = mix(vec3(.07,.15,.207),vec3(.19,.09,.037),sunset);
	EMISSION += daylight*(body*(.52+.48*direct_light)*(1.-.61*bank)+skylight*sky_band*.59);
	EMISSION += vec3(.004,.009,.016)*night*(1.-ice_edge)*(.32+.68*sky_band);
	float facet = dot(ray,sun_ray);
	float glitter = smoothstep(.981,1.,facet)*(.19+.81*smoothstep(-.44,.86,crest+wave*.44));
	float reach = smoothstep(.29,.89,grazing)*(1.-smoothstep(.6,1.,bank));
	vec3 reflected = mix(vec3(.47,.61,.62),vec3(.18,.39,.53),smoothstep(.04,.58,ray.y));
	if (clear_stream && !simple_water && range_m<42. && ray.y>.035) {
		vec2 sky_uv = (water_xz-advection+ray.xz*(57./max(.045,ray.y)))*.00071;
		float vapour = .69*texture(riffles,sky_uv).r+.31*texture(riffles,sky_uv*.31+vec2(.53,.37)).r;
		float cloud = smoothstep(.594-.244*cloud_cover,.751-.244*cloud_cover,vapour);
		reflected = mix(reflected,vec3(.85,.88,.83),cloud*(1.-smoothstep(26.,42.,range_m)));
	}
	reflected = mix(reflected,vec3(.91,.427,.187),sunset*smoothstep(.15,.94,facet));
	// A grazing view picks up the sky. Looking down reveals the green
	// channel, with narrow reflected leaves broken by the moving current.
	float fresnel = .024+.976*pow(clamp(grazing,0.,1.),4.);
	float mirror = (.12+.19*streak+.37*fresnel)*gap_light*reach;
	ALBEDO = mix(ALBEDO,reflected,mirror);
	if (clear_stream && !simple_water && range_m<28.) {
		vec2 moving = (water_xz-current*elapsed*.36)*vec2(.46,1.39);
		float thread = texture(riffles,moving+slope*.36).r;
		float broken = smoothstep(.52,.85,thread+.076*streak);
		float reflected_edge = 4.*branches*(1.-branches);
		float bank_light = daylight*direct_light*(1.-smoothstep(17.,28.,range_m));
		vec3 green = mix(vec3(.001,.026,.015),vec3(.136,.184,.042),broken);
		ALBEDO = mix(ALBEDO,green,bank_light*reflected_edge*(.19+.58*fresnel));
		EMISSION += bank_light*broken*fresnel*(1.-branches)*skylight*.42;
	}
	float spark = smoothstep(.91,.995,facet)*smoothstep(.63,.97,crest)*smoothstep(.12,.9,wave);
	EMISSION += vec3(.81,.76,.51)*spark*gap_light*(1.-far_wave);
	if (clear_stream && !simple_water && range_m<27. && daylight>.0) {
		vec4 house = cottage((INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz,ray);
		float reflection = house.a*daylight*(1.-low_canopy)*smoothstep(.19,.79,grazing);
		ALBEDO = mix(ALBEDO,house.rgb,.67*reflection);
		EMISSION += house.rgb*reflection*direct_light*.18;
	}
	float moon = smoothstep(.968,1.,dot(ray,moon_ray))*moonlight*smoothstep(.0,.14,moon_ray.y);
	EMISSION += vec3(.43,.64,.86)*moon*(1.-branches)*(1.-ice_edge)*(.19+.78*smoothstep(.04,.96,crest));
	float ribbon = smoothstep(.78,.99,sin(downstream*17.+wave*1.23+across*.21));
	EMISSION += vec3(.33,.31,.19)*gap_light*reach*.42*ribbon*smoothstep(.21,.84,crest)*(1.-far_wave);
	float shards = smoothstep(.32,.97,crest)*smoothstep(-.25,.87,sin(12.*drift+wave*2.));
	EMISSION += vec3(1.56,1.21,.63)*gap_light*glitter*(.17+.83*shards);
	// A short broken reflection follows the paper hull at grazing angles.
	vec2 to_boat = hull-water_xz;
	if (dot(to_boat,to_boat)<10.) {
		if (daylight>.01 && range_m<24. && ray.y>.04) {
			vec3 origin = (INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
			vec2 panels = paper_image(origin,ray);
			float fade = (1.-smoothstep(3.,10.,dot(to_boat,to_boat)))*(1.-smoothstep(16.,24.,range_m));
			float paper = max(panels.x,panels.y)*fade*daylight*(.51+.22*shards)*(1.-.42*pressure);
			vec3 ivory = mix(vec3(.49,.34,.17),vec3(.89,.79,.59),panels.y);
			ALBEDO = mix(ALBEDO,ivory,paper);
			EMISSION = mix(EMISSION,ivory*(.11+.26*direct_light),paper);
		}
		float pace = length(hull_motion);
		vec2 heading = hull_motion/max(.01,pace);
		float behind = dot(to_boat,heading);
		float rail = abs(dot(to_boat,vec2(-heading.y,heading.x)));
		float open = smoothstep(-.18,.28,behind)*(1.-smoothstep(.56,2.45,behind));
		float rim = rail-.173-.22*behind+.022*wave;
		float wash = (1.-smoothstep(.0,.057,abs(rim)))+.45*(1.-smoothstep(.0,.036,abs(rim+.128)));
		EMISSION += vec3(.52,.72,.68)*wash*open*light*smoothstep(.056,.57,pace)*(.42+.46*shards);
	}
	EMISSION += vec3(.52,.73,.66)*shards*gap_light*reach*.10;
	EMISSION += vec3(.16,.22,.17)*gap_light*filaments*bed_light;
	ROUGHNESS = mix(.24,.42,clamp(pressure+ice_edge+.26*rainfall,0.,1.));
	// Refraction bands narrow towards the wet margin and vanish under ice or heavy rain.
	if (clear_stream && !simple_water && range_m<24. && bed_light>.0) {
		vec2 shoal = water_xz*.34-current*.095*sin(elapsed*.67);
		float bend = texture(riffles,shoal).r;
		float crossing = texture(riffles,shoal.yx*1.62+wave*.024+elapsed*.018).r;
		float caustic = 1.-smoothstep(.012,.095,abs(bend-crossing));
		float clarity = gap_light*bed_light*(1.-rainfall)*(1.-smoothstep(12.,24.,range_m));
		EMISSION += vec3(.24,.275,.16)*caustic*clarity;
	}
	float clear_bank = smoothstep(.32,.88,bank + .12*(pools-.5));
	float sheen = .81 - .19*clear_bank + .22*pow(grazing,2.) + light*(.16*glint+.14*foam);
	float clear_pool = (1.-smoothstep(5.,15.,range_m))*(1.-smoothstep(.13,.7,grazing));
	sheen -= .29*clear_pool*(1.-ice_edge)*(1.-.79*pressure)*(1.-.65*rainfall);
	sheen += .13*ice_edge;
	ALPHA = clear_stream && water_xz.y>185. ? 1. : clear_stream ? mix(min(.96,sheen),1.,smoothstep(32.,70.,range_m)) : 1.;
	if (simple_water && range_m>60.) {
		float fade = smoothstep(60.,84.,range_m);
		ALBEDO = mix(ALBEDO,far_water,fade);
		EMISSION *= 1.-fade;
		ROUGHNESS = mix(ROUGHNESS,.39,fade);
		SPECULAR = mix(SPECULAR,.14,fade);
	}
	}
}
