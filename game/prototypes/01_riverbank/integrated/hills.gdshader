shader_type spatial;
render_mode specular_disabled;

uniform float elapsed;
uniform vec2 porch;
uniform vec2 landing;
varying vec2 ground;

void vertex() {
	ground = (MODEL_MATRIX * vec4(VERTEX, 1.)).xz;
}

void fragment() {
	vec2 p = ground;
	float patch = sin(p.x * 0.73 + 1.27 * sin(p.y * 0.56)) * cos(p.y * 0.48 + sin(p.x * 0.37));
	float moss = sin(p.y * 3.8 + sin(p.x * 5.1)) * sin(p.x * 2.81 + patch);
	float shade = sin(p.x * 0.078 + elapsed * 0.071) + cos(p.y * 0.13 + p.x * 0.066 - elapsed * 0.095);
	float light = smoothstep(-1.2, 0.8, shade + 0.25 * patch);
	vec3 grass = mix(vec3(0.092, 0.235, 0.064), vec3(0.49, 0.57, 0.126), 0.49 + 0.22 * patch + 0.09 * moss + 0.15 * sin(p.x * 0.21 + p.y * 0.27));
	grass = mix(grass, COLOR.rgb, 0.24);
	vec2 path = landing - porch;
	float t = clamp(dot(p - porch, path) / dot(path,path), 0., 1.);
	float track = length(p - porch - path * t);
	float dust = 1. - smoothstep(0.38, 0.82, track + moss * 0.11 + patch * 0.13);
	grass = mix(grass, vec3(0.56,0.39,0.18) * (1. + moss * 0.11), dust);
	ALBEDO = grass * mix(vec3(0.54,0.69,0.75), vec3(1.05,1.,0.95), light);
}
