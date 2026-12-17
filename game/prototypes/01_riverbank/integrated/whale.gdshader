shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform float time;
uniform float presence;
uniform float assembly;
varying vec3 tint;

void vertex() {
	float tail = smoothstep(-2.,10.,VERTEX.z);
	float fin = smoothstep(2.4,7.,abs(VERTEX.x))*(1.-smoothstep(3.,6.,VERTEX.z));
	float sweep = sin(time * 1.35 - VERTEX.z*.31);
	VERTEX.y += 2.74 * sweep * tail + 1.31 * fin * sin(time*.97-abs(VERTEX.x)*.42);
	VERTEX.z -= .52 * tail * sweep * sweep;
	NORMAL.z += .45 * cos(time * 1.35 - VERTEX.z*.31)*tail*NORMAL.y;
	float curl = time * 1.65 + UV.x * 42.;
	float free_leaf = smoothstep(.7,1.,UV.x);
	float spread = (1.-assembly)*4. + .054 + free_leaf*1.17;
	VERTEX += UV.y * spread * vec3(cos(curl),sin(curl),sin(curl*.58)+free_leaf*2.);
	tint = COLOR.rgb;
}

void fragment() {
	float edge = pow(1.-abs(dot(normalize(NORMAL),VIEW)),2.4);
	ALBEDO = tint;
	EMISSION = tint * (.48 + 1.4 * step(.9,tint.g)) + vec3(.31,.19,.062)*edge;
	// Coverage fading keeps the far fin and eye behind the near side of the body.
	if (presence < 1.0 && fract(dot(floor(FRAGCOORD.xy),vec2(.754877,.56984))) > presence) discard;
}
