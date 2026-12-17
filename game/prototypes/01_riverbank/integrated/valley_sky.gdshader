shader_type sky;

uniform vec3 axis = vec3(0.0, 1.0, 0.0);
uniform float night;
uniform float amber;

float speck(vec3 p) {
	vec3 q = fract(p * vec3(.1031,.1030,.0973));
	q += dot(q, q.yxz + 33.33);
	return fract((q.x + q.y) * q.z);
}

void sky() {
	vec3 ray = EYEDIR;
	float h = clamp(ray.y, 0.0, 1.0);
	vec3 horizon = mix(vec3(0.93,0.86,0.72), vec3(1.,0.37,0.16), amber);
	vec3 top = mix(vec3(0.038,0.23,0.56), vec3(0.11,0.085,0.24), amber);
	horizon = mix(horizon, vec3(0.043,0.086,0.16), night);
	top = mix(top, vec3(0.003,0.009,0.044), night);
	vec3 air = mix(horizon, top, pow(h,0.48));
	float solar = max(0., dot(ray, axis));
	float lunar = max(0., dot(ray,-axis));
	air += vec3(1.0,0.63,0.25) * (0.56 * pow(solar, 18.) + 1.1 * pow(solar, 360.));
	air += vec3(2.8,2.2,1.36) * smoothstep(0.99931,0.99942, solar);
	air += vec3(0.25,0.43,0.75) * (0.38 * pow(lunar, 90.) + 0.72 * pow(lunar, 600.));
	air += vec3(1.14,1.19,1.25) * smoothstep(0.99947,0.99955,lunar);
	vec3 cell = ray * 104.;
	float mag = speck(floor(cell));
	float star = smoothstep(0.91, 1., mag) * (1. - smoothstep(0.025,0.14,length(fract(cell) - .5)));
	air += star * vec3(0.83,0.91,1.) * night * smoothstep(0.,0.28,h);
	COLOR = mix(air, horizon * 0.66, smoothstep(0.,0.25,-ray.y));
}
