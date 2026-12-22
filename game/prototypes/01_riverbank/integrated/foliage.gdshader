shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;

uniform vec4 regions[24];
uniform vec4 flows[24];
uniform int source_count;
uniform int swirl_count;
uniform vec3 breeze;
uniform float elapsed;
uniform bool fabric = false;
uniform vec3 sun_ray;
uniform vec4 seasons;
varying float light_through;
varying vec2 threads;

void vertex() {
	threads = VERTEX.xy;
	light_through = 0.;
	vec3 base = MODEL_MATRIX[3].xyz;
	vec3 air = breeze;
	float phase = elapsed * 2.9 + dot(base.xz, vec2(0.7, 0.39));
	for (int i = 0; i < source_count; i++) {
		vec3 d = base - regions[i].xyz;
		float w = max(0., 1. - dot(d,d) / (regions[i].w * regions[i].w));
		air += (i < swirl_count ? vec3(-d.z, 0., d.x) : flows[i].xyz) * flows[i].w * w * w;
	}
	float h = abs(VERTEX.y);
	bool hanging = !fabric && VERTEX.y<-.08;
	float force = length(air);
	vec3 lean = air / (1.25 + force);
	if (fabric) {
		float through = abs(dot(normalize(MODEL_NORMAL_MATRIX*NORMAL),sun_ray));
		light_through = through*smoothstep(.0,.29,sun_ray.y)*smoothstep(.0,.21,h);
		float ripple = sin(phase * 2.1 + VERTEX.x * 11. + VERTEX.y * 5.);
		VERTEX.z += h * ripple * (0.05 + length(lean) * 0.18);
		VERTEX.y += h * length(lean) * 0.54;
	} else {
		vec3 away = base-CAMERA_POSITION_WORLD;
		float brushing = (1.-smoothstep(.21,.92,length(away.xz)))*(1.-smoothstep(.84,1.48,abs(away.y)));
		if (hanging) {
			// Long pendulous leaves lift at the tip under pressure.
			VERTEX.y += h*dot(lean,lean)*.34;
			lean *= .53;
		} else VERTEX.y -= h * (dot(lean, lean) * 0.42+.83*brushing);
		lean.xz += away.xz*brushing*1.34;
		if (UV.y>0.) {
			float rim = max(0.,dot(normalize(away),sun_ray));
			light_through = rim*rim*smoothstep(.0,.26,sun_ray.y)*UV.y;
			lean.xz += vec2(.018,-.011)*UV.y*sin(phase+VERTEX.x*8.);
		}
	}
	VERTEX += inverse(mat3(MODEL_MATRIX)) * (lean + vec3(0.04 * sin(phase),0.,0.025 * cos(phase))) * h * h;
}

void fragment() {
	if (!fabric && dot(VERTEX,VERTEX)<.104) discard;
	vec3 cloth = COLOR.rgb;
	if (fabric) {
		vec2 yarn = threads*vec2(103.,91.);
		float close = 1.-smoothstep(.14,.52,max(fwidth(yarn.x),fwidth(yarn.y)));
		float weave = sin(yarn.x*6.283)*sin(yarn.y*6.283);
		float pleats = .5+.5*sin(threads.x*21.+sin(threads.y*2.9+elapsed*1.7));
		cloth *= (.72+.28*pleats+.14*weave*close)*mix(vec3(.72,.79,.91),vec3(1.08,1.04,.94),smoothstep(.01,.31,abs(threads.y)));
		EMISSION = cloth*vec3(.19,.16,.11)*light_through;
	} else {
		cloth *= mix(vec3(.53,.68,.79),vec3(1.,.97,.83),smoothstep(.02,.89,abs(threads.y)));
		if (UV.y>0.) {
			float edge = abs(UV.x);
			float width = max(.014,fwidth(UV.x));
			float midrib = 1.-smoothstep(.0,width+.028,edge);
			float veins = smoothstep(.77,.99,cos(42.*(UV.y-edge*.24)))*(1.-smoothstep(.06,.2,width));
			cloth *= .78+.24*UV.y+.19*midrib+.083*veins;
			cloth = mix(cloth,cloth*vec3(1.78,.77,.32),seasons.z);
			cloth = mix(cloth,vec3(.57,.68,.66),seasons.w*.59);
			EMISSION = cloth*vec3(.71,.51,.12)*light_through;
		}
	}
	ALBEDO = cloth;
	BACKLIGHT = cloth * .26;
}
