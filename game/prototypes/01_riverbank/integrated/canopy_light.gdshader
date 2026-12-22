shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 sun_axis;
uniform float strength;
uniform float clock;
uniform vec3 hue;
varying float amount;

// Thin shafts share a draw call per crown. The cut through the trunk is kept
// parallel to sunlight as the day changes. Fade at the eye and at both ends.
void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz+VERTEX;
	vec3 sight = CAMERA_POSITION_WORLD-origin;
	vec3 across = cross(sun_axis,normalize(sight));
	float height = max(.29,sun_axis.y);
	float bias = COLOR.r*6.283;
	float drift = .045*sin(clock*.83+bias);
	float width = (.052+.32*COLOR.g)*(.64+UV.y);
	vec3 pos = origin-sun_axis*(UV.y*4.4/height);
	pos += across*(width*(UV.x*2.-1.)+drift)/max(.26,length(across));
	vec3 view_ray = CAMERA_POSITION_WORLD-pos;
	float looking = clamp(dot(-normalize(view_ray),sun_axis),0.,1.);
	float fade = 1.-smoothstep(13.,27.,length(view_ray));
	amount = strength*fade*(.13+.81*looking*looking)*(.56+.29*sin(bias+clock*.47));
	amount *= smoothstep(.15,1.64,length(view_ray));
	VERTEX = (inverse(MODEL_MATRIX)*vec4(pos,1.)).xyz;
}

void fragment() {
	float cross_section = 1.-abs(UV.x*2.-1.);
	float haze = cross_section*cross_section*smoothstep(.0,.26,UV.y)*(1.-smoothstep(.32,1.,UV.y));
	ALBEDO = hue;
	ALPHA = amount*haze;
}
