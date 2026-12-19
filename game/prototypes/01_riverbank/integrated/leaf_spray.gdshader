shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform vec4 seasons;
uniform sampler2D branch : filter_linear_mipmap, repeat_disable;
uniform float elapsed;
uniform vec3 sun_ray;
varying float transmitted;
uniform vec3 breeze;
uniform float dusk;
uniform vec3 eye_wind;
uniform vec3 eye;
varying vec3 tint;

void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	float phase = dot(p,vec3(.81,.52,1.65));
	float flex = (1.-UV.y)*(1.-UV.y);
	vec3 air = breeze + eye_wind*(1.-smoothstep(1.,9.,distance(eye,p)));
	VERTEX += flex*(.045*air/(.45+length(air))+vec3(.016*sin(phase+elapsed*2.8),.029*sin(phase+elapsed*3.7),.01*cos(phase)));
	vec3 from_eye = normalize(p-CAMERA_POSITION_WORLD);
	transmitted = smoothstep(.13,.98,dot(from_eye,sun_ray))*smoothstep(.0,.24,sun_ray.y)*flex;
	float cluster = sin(p.x*1.89+p.y*.46+cos(p.z*1.21))+sin(p.z*1.54-p.x*.37);
	vec3 facing = normalize(MODEL_NORMAL_MATRIX*NORMAL);
	float solar = max(0.,dot(facing,sun_ray));
	float light = smoothstep(-.47,1.84,cluster*.78+solar*.89+facing.y*.31);
	float fleck = smoothstep(.48,.98,sin(phase*2.18+elapsed*.41)*cos(p.y*4.8-p.z*1.3+flex));
	tint = COLOR.rgb*mix(vec3(.29,.51,.62),vec3(1.17,1.07,.73),light);
	tint = mix(tint,vec3(.59,.13,.026)+light*vec3(.34,.31,.04),seasons.z*(.66+.25*fleck));
	tint = mix(tint,vec3(.19,.26,.23)+light*vec3(.53,.54,.62),seasons.w*.78);
	tint += vec3(.16,.115,.035)*fleck*light*flex*(1.-dusk);
}

void fragment() {
	vec4 leaf = texture(branch,UV);
	float close = smoothstep(.28,.93,length(VERTEX));
	if (leaf.a*close*(1.-seasons.w*.54) < mix(.43,.16,smoothstep(10.,48.,length(VERTEX)))) discard;
	vec3 tone = tint*(.29+.74*leaf.r)*mix(.76,1.05,leaf.g);
	float rim = (1.-smoothstep(.46,.93,leaf.a))*(1.-dusk);
	ALBEDO = tone+vec3(.067,.051,.013)*rim;
	BACKLIGHT = tone*vec3(.38,.34,.18)*(1.-dusk*.68);
	EMISSION = transmitted*tone*vec3(.59,.47,.12);
	ROUGHNESS = .91;
}
