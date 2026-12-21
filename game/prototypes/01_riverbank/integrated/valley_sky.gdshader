shader_type sky;

uniform vec3 axis = vec3(0.0, 1.0, 0.0);
uniform float night;
uniform float echo;
uniform float amber;
uniform vec2 travel;
uniform float altitude;
uniform sampler2D humidity : repeat_enable,filter_linear_mipmap;
uniform vec2 upper_travel;
uniform float evolution;
uniform mat3 stars_frame;
uniform vec3 moon_axis;
uniform float phase;
uniform bool simple_clouds = false;
uniform float overcast;

float hash(vec2 p) {
	vec3 q = fract(p.xyx * vec3(.1031,.1030,.0973));
	q += dot(q, q.yxz + 33.33);
	return fract((q.x + q.y) * q.z);
}

float grain(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1,0)), f.x),
		mix(hash(cell + vec2(0,1)), hash(cell + 1.0), f.x), f.y);
}

float layers(vec2 p) {
	mat2 turn = mat2(vec2(1.6,1.2),vec2(-1.2,1.6));
	float v = 0.;
	float weight = .55;
	for (int i = 0; i < 5; i++) {
		v += weight * grain(p);
		weight *= .48;
		p = turn * p + vec2(53.,17.);
	}
	return v;
}

float stars(vec2 uv, float cells, float chance) {
	vec2 p = uv * cells;
	float id = hash(floor(p));
	vec2 d = fract(p) - .24 - .52 * vec2(fract(id * 313.),fract(id * 73.));
	float radius = mix(.042,.145,fract(id * 81.));
	return smoothstep(chance,1.,id) * (1. - smoothstep(.0,radius,length(d)));
}

vec3 companion(vec3 sky, vec3 ray) {
	vec3 place = normalize(vec3(.58,.68,-.66));
	if (echo < .001 || dot(ray,place) < .94) return sky;
	vec3 right = normalize(cross(place, vec3(.0,1.,.0)));
	vec2 p = vec2(dot(ray,right), dot(ray,cross(right,place))) / .044;
	p = mat2(vec2(.93,-.368),vec2(.368,.93)) * p;
	float r = length(p);
	float ellipse = length(p * vec2(1.,3.65));
	float rings = smoothstep(1.19,1.28,ellipse) * (1.-smoothstep(1.96,2.04,ellipse));
	rings *= (.68+.18*cos(ellipse*78.)+.11*sin(ellipse*192.)) * smoothstep(.017,.044,abs(ellipse-1.62));
	vec3 planet = sky;
	if (r < 1.02) {
		vec3 n = vec3(p,sqrt(max(.0,1.-r*r)));
		float light = max(0.,dot(n,normalize(vec3(-.63,.61,.28))));
		float stripe = .48 + .24 * sin(23.*p.y + .38*sin(6.*p.x)) + .21 * cos(7.*p.y);
		vec3 stone = mix(vec3(.31,.127,.107),vec3(.99,.66,.35),stripe) * light;
		stone += vec3(.045,.077,.16) + vec3(.22,.34,.54) * pow(1.-n.z, 3.);
		planet = mix(sky, stone, 1.-smoothstep(.985,1.,r));
	}
	if (p.y < 0. || r > 1.) planet = mix(planet,vec3(.94,.68,.41),rings*.78);
	return mix(sky,planet,.58*night*echo);
}

void sky() {
	vec3 ray = EYEDIR;
	float h = clamp(ray.y, 0.0, 1.0);
	vec3 horizon = mix(vec3(.64,.817,.887),vec3(1.,.36,.135),amber);
	vec3 top = mix(vec3(.026,.225,.462),vec3(.111,.095,.29),amber);
	horizon = mix(horizon,vec3(.033,.078,.152),night);
	top = mix(top,vec3(.002,.005,.029),night);
	vec3 air = mix(horizon,top,pow(h,.41));
	float moon_fill = .5+.5*cos(phase);
	float above = smoothstep(51.,72.,altitude);
	float veil = overcast*(1.-above);
	float haze = (1.-smoothstep(.0,.38,h))*veil;
	air = mix(air,horizon,haze*.48);
	air *= 1.-vec3(.34,.23,.13)*above*h;
	if (night > .01 && h > .0) {
		vec3 pole = stars_frame * ray;
		vec2 uv = pole.xz / max(.27,1. + pole.y);
		float across = dot(pole,normalize(vec3(.34,-.38,.86)));
		float dust = simple_clouds ? texture(humidity,uv*.86).r : layers(uv * 8.31 + 64.3);
		float lace = simple_clouds ? texture(humidity,uv*3.1).r : layers(uv * 34.1);
		float belt = exp(-22.*across*across) * smoothstep(.17,.75,dust);
		float core = exp(-154.*pow(abs(across + .11*(dust-.5)),2.));
		float rift = smoothstep(.33,.64,lace) * core;
		vec3 galaxy = mix(vec3(.08,.23,.52),vec3(.44,.17,.38),dust);
		galaxy = galaxy * belt * (.35+lace) + core * vec3(.27,.22,.14) * dust;
		galaxy *= 1. - .89 * rift;
		float spark = stars(uv,53.,.7) * 1.9 + stars(uv,121.,.76) + stars(uv,251.,.58)*(.4+belt);
		float glare = moon_fill*max(.0,moon_axis.y);
		float glimmer = .91+.09*sin(evolution*3241.+dust*122.+uv.x*114.);
		air += (galaxy + spark*glimmer*mix(vec3(.65,.86,1.),vec3(1.,.86,.53),lace))*night*smoothstep(.01,.27,h)*(1.-glare*.43)*(1.-veil*.69);
	}
	air = companion(air,stars_frame * ray);
	float solar = max(0.,dot(ray,axis));
	float lunar = max(0.,dot(ray,moon_axis));
	air += vec3(1.,.65,.32)*(.42*pow(solar,18.)+1.1*pow(solar,360.));
	air += vec3(2.8,2.2,1.36)*smoothstep(.99931,.99942,solar);
	air += vec3(.25,.43,.75)*(.38*pow(lunar,90.)+.72*pow(lunar,600.))*moon_fill;
	if (lunar>.9992) {
		vec3 east = normalize(cross(moon_axis,abs(moon_axis.y)>.99 ? vec3(0.,0.,1.) : vec3(0.,1.,0.)));
		vec2 disc = vec2(dot(ray,east),dot(ray,cross(east,moon_axis)))/.036;
		float depth = sqrt(max(0.,1.-dot(disc,disc)));
		vec2 sun_side = vec2(dot(axis,east),dot(axis,cross(east,moon_axis)));
		sun_side /= max(.001,length(sun_side));
		float light = smoothstep(-.04,.09,depth*cos(phase)+dot(disc,sun_side)*abs(sin(phase)));
		float rock = .49+.36*grain(disc*3.6)+.23*grain(disc*11.);
		air = mix(air,vec3(.07,.11,.19)+light*rock*vec3(1.14,1.19,1.25),smoothstep(.99931,.9994,lunar));
	}
	if (h > 0.) {
		vec2 slope = ray.xz/max(.045,h);
		float fade = smoothstep(.052,.275,h);
		vec2 uv = (travel+slope*max(2.,57.-altitude))*.00071;
		vec2 upper = (upper_travel+slope*max(3.,134.-altitude))*vec2(.00066,.00126);
		float high = texture(humidity,upper).r;
		float wisps = smoothstep(.51,.77,high)*fade*(1.-smoothstep(108.,140.,altitude));
		air = mix(air,mix(vec3(.94,.94,.89),vec3(.055,.083,.13),night),.24*wisps);
		float broad = texture(humidity,uv).r;
		float curls = texture(humidity,uv*2.74+vec2(evolution,-evolution*.37)).r;
		float region = texture(humidity,uv*.31+vec2(.53,.37)).r;
		float vapour = broad*.58+curls*.11+region*.31;
		float ridge = broad;
		if (!simple_clouds) {
			// Sample higher slices along the view ray to round off the sunlit caps.
			vec2 step_uv = slope*.0034;
			float middle = texture(humidity,uv+step_uv+vec2(.001,evolution*.11)).r;
			float cap = texture(humidity,uv+step_uv*2.24+vec2(.002,evolution*.17)).r;
			ridge = max(middle-.054,cap-.125);
			vapour += .54*max(.0,ridge-broad);
		}
		float edge = .594-.244*overcast;
		float mass = smoothstep(edge,edge+.157,vapour)*fade*(1.-above);
		vec3 lit = mix(vec3(1.,.98,.89),vec3(1.,.56,.30),amber);
		float rim = 1.-smoothstep(edge+.036,edge+.21,vapour);
		if (!simple_clouds && mass>.001) {
			float flank = texture(humidity,uv+axis.xz*.009).r;
			float core = texture(humidity,uv+axis.xz*.027).r;
			rim = clamp(.46+3.4*(broad-flank)+1.84*(broad-core)+.25*rim+.41*(ridge-broad),.0,1.);
		}
		vec3 shadow = mix(vec3(.294,.41,.58),vec3(.3,.21,.36),amber);
		vec3 cloud = mix(shadow,lit,clamp(.12+rim*.79+solar*.16,0.,1.));
		cloud *= mix(vec3(1.),vec3(.54,.63,.73),overcast);
		// A thin warm edge wraps the side of the cloud facing the low sun.
		float forward_scatter = pow(solar,12.)*(1.-overcast*.84);
		float silver = rim*(1.-mass)*forward_scatter;
		cloud += mix(vec3(.86,.82,.69),vec3(1.,.51,.21),amber)*silver*1.44;
		cloud += vec3(.31,.21,.12)*solar*mass*(1.-mass)*3.;
		air = mix(air,mix(cloud,vec3(.026,.045,.088)+vec3(.22,.27,.35)*pow(lunar,18.)*rim*moon_fill,night),mass*.96);
	}
	vec3 sky_color = mix(air,horizon*.64,smoothstep(.0,.24,-ray.y));
	if (above>.0 && ray.y<-.01) {
		vec2 deck = (travel+ray.xz*(altitude-57.)/max(.045,-ray.y))*.00071;
		float cap = texture(humidity,deck).r;
		float body = cap*.69+.31*texture(humidity,deck*.31+vec2(.53,.37)).r;
		float edge = .594-.244*overcast;
		vec3 lit = mix(vec3(.98,.96,.89),vec3(.092,.127,.18),night);
		sky_color = mix(sky_color,lit*(.63+.49*cap),above*smoothstep(.01,.19,-ray.y)*smoothstep(edge,edge+.17,body));
	}
	COLOR = sky_color;
}
