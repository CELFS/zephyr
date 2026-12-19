uniform vec2 advection;
uniform float cloud_cover;

float cloud_shade(sampler2D noise_map, vec2 p, vec3 sun_ray, bool simple) {
	vec2 cloud_uv = (p-advection+sun_ray.xz*(57./max(.16,sun_ray.y)))*.00071;
	float passing = textureLod(noise_map,cloud_uv,0.).r;
	if (!simple) {
		float region = textureLod(noise_map,cloud_uv*.31+vec2(.53,.37),0.).r;
		passing = mix(passing,region,.31);
	}
	float threshold = .594-.244*cloud_cover;
	return smoothstep(threshold-.047,threshold+.16,passing)*smoothstep(.08,.41,sun_ray.y);
}
