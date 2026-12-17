shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
uniform int finish_kind;
varying vec3 local;
varying vec3 direction;
void vertex() {
	local = VERTEX;
	direction = NORMAL;
}
void fragment() {
	vec3 tint = COLOR.rgb;
	vec2 plane = vec2(local.x + .61*local.z,local.y + .16*local.z);
	float tone;
	if (finish_kind == 0) {
		float warp = texture(grain,plane*.17).r;
		float grain_line = texture(grain,plane*vec2(1.14,.097)+warp*.07).r;
		tone = .62+.68*grain_line;
		tint = mix(tint,vec3(.235,.244,.117),.63*smoothstep(.49,.79,warp)*smoothstep(.17,.54,grain_line));
	} else if (finish_kind == 1) {
		vec3 weights = pow(abs(normalize(direction)),vec3(3.));
		weights /= max(.001,weights.x+weights.y+weights.z);
		float dapple = dot(weights,vec3(texture(grain,local.zy*.139).r,texture(grain,local.xz*.139).r,texture(grain,local.xy*.139).r));
		float veins = texture(grain,(local.xz+local.y*vec2(.57,.21))*.48).r;
		tone = .48+.65*dapple+.33*veins;
		tone *= .84+.19*smoothstep(-.85,1.1,local.y);
		tint = mix(tint,tint*vec3(1.28,1.12,.78),smoothstep(.51,.75,dapple));
		BACKLIGHT = tint*.36;
	} else if (finish_kind == 2) {
		float nap = texture(grain,local.xz*.73+local.yz*vec2(2.9,.34)).r;
		float hair = texture(grain,vec2(local.x+local.y,local.z)*vec2(9.6,1.54)+nap*.073).r;
		tone = .73+.24*nap+.31*hair;
		tint += tint*.14*pow(1.-abs(dot(normalize(NORMAL),VIEW)),3.);
	} else {
		vec2 boards = abs(direction.y)>.67 ? local.xz : plane;
		float wash = texture(grain,boards*.18).r;
		float fleck = texture(grain,boards*vec2(.16,1.72)+wash*.05).r;
		tone = .71+.29*wash+.31*fleck;
		float eave = smoothstep(2.48,3.36,local.y)*(1.-smoothstep(3.36,3.65,local.y));
		tone *= 1.-.28*eave-.22*(1.-smoothstep(.08,.57,local.y))*abs(direction.z);
	}
	ALBEDO = tint*tone;
}
