shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 sun_axis;
uniform bool simple;
varying vec4 cell;
varying vec2 sun_side;

void vertex() {
	vec3 center = (VIEW_MATRIX*MODEL_MATRIX[3]).xyz;
	cell = INSTANCE_CUSTOM;
	sun_side = (mat3(VIEW_MATRIX)*sun_axis).xy;
	vec2 span = vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
	POSITION = PROJECTION_MATRIX*vec4(center+vec3(VERTEX.xy*span,0.),1.);
}

void fragment() {
	vec2 p = UV*2.-1.;
	vec2 uv = cell.xy+p*vec2(.12,.061)+cell.w*.01;
	float noise = texture(grain,uv).r;
	float edge = noise;
	if (!simple) edge = .7*noise+.3*texture(grain,uv*3.1+cell.xy).r;
	float mass = 1.-smoothstep(.04,1.,dot(p,p)+(.5-edge)*.86);
	float rim = clamp(.52+.46*dot(vec2(p.x,-p.y),sun_side)+.53*(noise-.5),.0,1.);
	ALBEDO = COLOR.rgb*mix(vec3(.57,.69,.83),vec3(1.23,1.15,1.),rim);
	ALPHA = COLOR.a*mass*mix(.62,1.24,edge);
}
