shader_type spatial;
render_mode specular_disabled;
#include "res://systems/cloud_shade.gdshaderinc"

uniform vec4 seasons;
uniform bool simple_ground = false;
uniform float wind_time;
uniform float wetness;
uniform vec3 sun_ray;
uniform sampler2D powder : hint_default_black,filter_linear,repeat_disable;
uniform sampler2D sward : repeat_enable,filter_linear_mipmap;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
uniform sampler2D cover : filter_linear, repeat_disable;
uniform float cover_span;
uniform vec2 porch;
uniform vec2 landing;
uniform sampler2D traffic_wear : hint_default_black, filter_linear, repeat_disable;
uniform sampler2D footpaths : hint_default_black, filter_linear_mipmap, repeat_disable;
varying vec3 terrain;

float seed(vec2 p) {
	vec3 a = fract(p.xyx * vec3(.103,.113,.137));
	a += dot(a,a.yzx+19.19);
	return fract((a.x+a.z)*a.y);
}

float wash(vec2 p) {
	vec2 a = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(seed(a),seed(a+vec2(1,0)),f.x),mix(seed(a+vec2(0,1)),seed(a+1.),f.x),f.y);
}

void vertex() {
	terrain = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}

void fragment() {
	// Both channels reveal the same gravel mesh under the waterline.
	if (UV2.y > .5 && terrain.y < UV2.x-.003) discard;
	vec2 p = terrain.xz;
	float ground = texture(grain,p*.0016).r;
	float patch = texture(grain,p*.005+ground*.043).r;
	float far_bank = smoothstep(23.,96.,length(VERTEX));
	// Folds of pasture break up the exposed slopes, without moving the walkable surface.
	float relief = texture(grain,p*.016+ground*.16).r;
	float herbs = simple_ground || far_bank>.98 ? patch : mix(wash(p*.98+patch*1.56),patch,far_bank);
	float flecks = mix(texture(grain,p*.77).r,.5,far_bank);
	float tone = ground*.33 + patch*.23 + relief*.18 + herbs*.13 + flecks*.04 + .057;
	vec3 turf = mix(vec3(.039,.099,.048),vec3(.236,.317,.064),smoothstep(.22,.61,tone));
	turf = mix(turf,vec3(.44,.372,.09),smoothstep(.53,.79,tone));
	vec3 granite = mix(vec3(.086,.121,.14),vec3(.39,.343,.279),patch*.8+herbs*.2);
	float slope = 1.-abs((INV_VIEW_MATRIX * vec4(NORMAL,0.)).y);
	float rock = smoothstep(.12,.32,slope+ground*.11) * smoothstep(2.,13.,terrain.y);
	float shelf = terrain.y*.32 + p.x*.073 + ground*2.7;
	float strata = shelf+patch*3.1+herbs*.38+sin(p.y*.094+p.x*.048);
	float seam = smoothstep(.69,.96,sin(strata*2.6))*smoothstep(.09,.38,slope);
	granite *= mix(vec3(.78,.87,.94),vec3(1.16,1.08,.86),smoothstep(.18,.82,herbs*.68+patch*.32));
	granite += vec3(.072,.057,.032)*smoothstep(.63,.82,patch)*smoothstep(.13,.41,slope);
	turf *= mix(vec3(.73,.89,.83),vec3(1.09,1.05,.82),smoothstep(.26,.68,patch));
	granite = mix(granite,vec3(.15,.166,.159),.48*far_bank);
	granite *= 1. - .19*seam;
	turf = mix(turf,granite,rock);
	float grove = smoothstep(.42,.66,relief*.73+patch*.27);
	turf *= mix(vec3(.75,.86,.93),vec3(1.09,1.04,.92),grove);
	turf = mix(turf,vec3(.079,.156,.121),far_bank*.16);
	turf = mix(turf,vec3(.075,.146,.097),smoothstep(62.,120.,terrain.y));
	float level = UV2.x;
	float bank = 1.-smoothstep(.02,.42,terrain.y-level + (herbs-.5)*.26);
	turf = mix(turf,mix(vec3(.18,.119,.061),vec3(.64,.488,.285),patch),bank);
	vec2 path = landing - porch;
	float t = clamp(dot(p - porch,path) / dot(path,path),0.,1.);
	float track = length(p - porch - path*t);
	float branch = length(p-vec2(14.,-9.)-vec2(9.,2.3)*clamp(dot(p-vec2(14.,-9.),vec2(9.,2.3))/86.29,0.,1.));
	track = min(track,branch);
	float dust = 1.-smoothstep(.33,.84,track + (herbs-.5)*.23 + (flecks-.5)*.18);
	turf = mix(turf,vec3(.49,.295,.125)*(.91+.26*flecks),dust);
	vec2 local = p / cover_span;
	float edge = 1.-smoothstep(.43,.50,max(abs(local.x),abs(local.y)));
	vec2 shadow_shift = sun_ray.xz*smoothstep(.0,.23,sun_ray.y)*(2.3/max(.35,sun_ray.y))/cover_span;
	float shade = texture(cover,local+.5+shadow_shift).r * edge;
	// Keep the contact darkening at the roots as the sun moves the cast shadow.
	float root = texture(cover,local+.5).r*edge;
	float contact = smoothstep(.28,.95,root)*(1.-far_bank);
	float shaft = smoothstep(.46,.84,herbs+.16*sin(dot(p,vec2(2.1,1.37))+wind_time*.67));
	shade *= 1.-shaft*.52*smoothstep(.04,.48,sun_ray.y);
	float canopy = texture(grain,p*.064).r;
	shade *= .81+.38*smoothstep(.29,.71,canopy);
	// Wind moves the small gaps inside the actual canopy footprint.
	float close_leaf = (1.-far_bank)*shade*smoothstep(.0,.32,sun_ray.y);
	vec2 cast_uv = p*.42+sun_ray.xz*.65+vec2(.041,-.064)*sin(wind_time*.93+canopy*8.);
	float broken_light = texture(grain,cast_uv).r;
	float gaps = smoothstep(.46,.69,broken_light+.095*(herbs-.5));
	float rim = close_leaf * smoothstep(.59,.83,broken_light) * (1.-wetness);
	turf += vec3(.108,.069,.021)*rim;
	shade = clamp(shade-close_leaf*gaps*.65,0.,1.);
	turf += vec3(.095,.066,.012)*close_leaf*gaps;
	float low = 1.-smoothstep(.0,.38,max(.0,terrain.y-level));
	turf *= 1.-.16*low;
	float depth = max(0.,level-terrain.y);
	vec3 wet = mix(vec3(.036,.098,.079),vec3(.013,.063,.065),smoothstep(.0,.3,depth));
	turf = mix(turf,wet,1.-smoothstep(-.055,.061,terrain.y-level));
	float beach = smoothstep(156.,206.,terrain.z)*(1.-smoothstep(.47,4.3,terrain.y+patch*.69));
	turf = mix(turf,vec3(.63,.475,.265)*(.72+flecks*.46),beach);
	float ripple = sin(terrain.x*5.1+terrain.z*12.7+ground*13.+patch*3.);
	float washline = beach*(1.-smoothstep(.02,.97,terrain.y-level));
	turf = mix(turf,vec3(.32,.244,.146)*(.96+.13*ripple),washline*.84);
	turf += beach*vec3(.065,.054,.037)*smoothstep(.39,1.,ripple)*herbs;
	float worn = texture(footpaths,p/vec2(800.)+.5).r;
	float tread = texture(traffic_wear,p/vec2(800.)+.5).r * worn;
	vec3 clay = mix(vec3(.37,.239,.119),vec3(.73,.59,.343),beach);
	clay = mix(clay,clay*vec3(1.17,1.19,1.23),tread);
	turf = mix(turf,clay*(.78+.28*flecks+.16*herbs),smoothstep(.08,.86,worn+.12*(herbs-.5)));
	vec2 cell_uv = (p/25.+vec2(16.5))/vec2(33.);
	vec4 habitat = texture(powder,cell_uv);
	float depth_snow = habitat.r;
	// Preserve trail wear and the edge of the water across seasonal transitions.
	float open_soil = (1.-worn)*(1.-rock)*smoothstep(.01,.31,terrain.y-level);
	float grove_floor = habitat.g*open_soil*(1.-beach);
	float reeds = habitat.b*open_soil*(1.-smoothstep(.36,2.6,terrain.y-level))*(1.-habitat.a);
	float scree = rock*smoothstep(17.,42.,terrain.y);
	vec3 moss = mix(vec3(.024,.072,.046),vec3(.197,.24,.072),herbs);
	moss += vec3(.093,.14,.028)*seasons.x*flecks;
	moss = mix(moss,vec3(.26,.116,.037),seasons.z*(.35+.49*patch));
	turf = mix(turf,moss,grove_floor*.64);
	vec3 rush = mix(vec3(.047,.159,.122),vec3(.243,.291,.067),herbs);
	rush = mix(rush,vec3(.34,.23,.083),seasons.z+.54*seasons.w);
	turf = mix(turf,rush,reeds*.73);
	turf *= 1.+scree*(vec3(.16,.067,.014)*seasons.z-vec3(.17,.09,.0)*seasons.w);
	turf += beach*habitat.a*(1.-worn)*vec3(.102,.074,.031)*seasons.y*flecks;
	// A continuous layer of flattened litter remains between the live grass clumps.
	float meadow = (1.-max(max(beach,rock),max(bank,dust)))*(1.-smoothstep(.05,.59,worn));
	float near_field = 1.-smoothstep(10.,42.,length(VERTEX));
	if (near_field*meadow>.001) {
		vec2 soil = p*.43+vec2(patch,ground)*.61;
		vec3 blades = texture(sward,soil).rgb;
		if (!simple_ground) {
			vec3 bent = texture(sward,vec2(-soil.y,soil.x)*.59).rgb;
			blades = mix(blades,bent,smoothstep(.26,.74,herbs)*.57);
		}
		vec3 litter = vec3(.055,.102,.024)+blades*blades*vec3(.64,.85,.75);
		turf = mix(turf,turf*(.29+.93*blades.g)+litter*.43,near_field*meadow);
		turf *= 1.-.24*near_field*meadow;
	}
	float dusting = smoothstep(.025,.48,depth_snow+.27*seasons.w+seasons.w*.24*(patch-.45)-.36*slope-.11*worn-.32*tread);
	turf = mix(turf,turf*vec3(1.42,.86,.57)+vec3(.055,.011,.0),seasons.z*(1.-beach));
	dusting *= 1.-.85*washline;
	turf = mix(turf,vec3(.71,.8,.87)*(.83+.29*flecks),dusting*.93);
	turf *= 1.-wetness*(.12+.17*worn+.063*low+.31*tread);
	ROUGHNESS = .94-wetness*(.17+.32*low);
	if (!simple_ground && length(VERTEX)<16.) {
		vec2 gravel = p*vec2(17.,21.)+vec2(p.y*.6,sin(p.x*4.)*.12);
		// Offset and flatten each grain inside its cell. Fade before the rim becomes subpixel.
		vec2 cell = floor(gravel);
		float pebble = seed(cell);
		float drift = seed(cell+vec2(37.,13.));
		vec2 chips = fract(gravel)-.5-(vec2(pebble,drift)-.5)*.23;
		chips.y = chips.y*(1.+.71*drift)+chips.x*(pebble-.5);
		float rim_size = .13+.164*drift;
		float radius = length(chips);
		float lip = 1.-smoothstep(rim_size*.53,rim_size,radius);
		float exposed = max(max(beach,worn),max(bank,rock));
		float gravel_mix = exposed*(1.-dusting)*(1.-smoothstep(3.,16.,length(VERTEX)));
		float relief_chip = lip*(.69-chips.y)-(1.-smoothstep(rim_size,rim_size+.064,radius))*.31;
		turf += mix(vec3(.13,.103,.076),vec3(.098,.112,.136),pebble)*relief_chip*gravel_mix*smoothstep(.24,.72,pebble);
	}
	turf *= 1.-.24*cloud_shade(grain,p,sun_ray,simple_ground);
	turf *= mix(vec3(1.),vec3(.56,.65,.72),contact*(1.-.57*dusting));
	float distant = smoothstep(105.,480.,length(VERTEX));
	float hollow = 1.-smoothstep(9.,79.,terrain.y+15.*relief);
	float veil = distant*(.27+.36*hollow)+.13*smoothstep(370.,670.,length(VERTEX));
	turf = mix(turf,vec3(.119,.209,.232),veil*(1.-dusting*.71));
	ALBEDO = turf*(.79+.31*herbs+.1*flecks)*mix(vec3(1.),vec3(.41,.61,.68),shade);
}
