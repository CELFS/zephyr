shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
#include "res://systems/cloud_shade.gdshaderinc"
uniform vec4 seasons;
uniform bool simple = false;
uniform float moisture;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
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
	float shade = cloud_shade(grain,p.xz,sun_ray,simple);
	vec3 flutter = vec3(.0,.029*sin(phase+elapsed*3.7),.0);
	if (!simple) flutter.xz = vec2(.016*sin(phase+elapsed*2.8),.01*cos(phase));
	flutter.y -= moisture*.034;
	VERTEX += flex*(.045*air/(.45+length(air))+flutter);
	vec3 from_eye = normalize(p-CAMERA_POSITION_WORLD);
	transmitted = smoothstep(.13,.98,dot(from_eye,sun_ray))*smoothstep(.0,.24,sun_ray.y)*flex;
	transmitted *= 1.-.83*shade;
	float cluster = sin(p.z*1.54-p.x*.37);
	if (!simple) cluster += sin(p.x*1.89+p.y*.46+cos(p.z*1.21));
	vec3 facing = normalize(MODEL_NORMAL_MATRIX*NORMAL);
	float solar = max(0.,dot(facing,sun_ray));
	float light = smoothstep(-.47,1.84,cluster*.78+solar*.89+facing.y*.31);
	float fleck = simple ? smoothstep(.79,1.,cluster) : smoothstep(.48,.98,sin(phase*2.18+elapsed*.41)*cos(p.y*4.8-p.z*1.3+flex));
	tint = COLOR.rgb*mix(vec3(.21,.405,.59),vec3(1.32,1.16,.55),light);
	tint = mix(tint,vec3(.59,.13,.026)+light*vec3(.34,.31,.04),seasons.z*(.66+.25*fleck));
	tint = mix(tint,vec3(.19,.26,.23)+light*vec3(.53,.54,.62),seasons.w*.78);
	tint *= mix(vec3(1.),vec3(.71,.81,.92),shade)*(1.-.15*moisture);
	tint += vec3(.16,.115,.035)*fleck*light*flex*(1.-dusk)*(1.-shade);
	if (!simple && moisture>.01 && sun_ray.y>.0) {
		float glint = smoothstep(.91,.998,dot(reflect(from_eye,facing),sun_ray));
		tint += vec3(.46,.51,.39)*glint*moisture*(1.-shade)*flex;
	}
}

void fragment() {
	vec4 leaf = texture(branch,UV);
	float range_m = length(VERTEX);
	float close = smoothstep(.28,.93,range_m);
	if (leaf.a*close*(1.-seasons.w*.54) < mix(.43,.16,smoothstep(10.,48.,range_m))) discard;
	vec3 tone = tint*(.29+.74*leaf.r)*mix(.76,1.05,leaf.g);
	float rim = (1.-smoothstep(.46,.93,leaf.a))*(1.-dusk);
	ALBEDO = tone+vec3(.067,.051,.013)*rim;
	BACKLIGHT = tone*vec3(.38,.34,.18)*(1.-dusk*.68);
	EMISSION = transmitted*(tone*vec3(1.06,.79,.25)+rim*vec3(.41,.31,.061));
	ROUGHNESS = .91;
}
