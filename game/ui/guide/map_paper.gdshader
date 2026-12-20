shader_type canvas_item;
uniform sampler2D paths : filter_linear_mipmap, repeat_disable;
uniform sampler2D encounters : filter_linear, repeat_disable;
uniform vec2 eye;
uniform float span;
void fragment() {
	vec2 q = (UV-.5)/.45;
	vec2 metres = eye+q*span+vec2(400.);
	vec2 p = metres/(vec2(textureSize(TEXTURE,0))*2.);
	vec3 ink = texture(TEXTURE,p).rgb;
	float path = metres.y<800. ? texture(paths,metres/800.).r : 0.;
	ink = mix(ink,vec3(.97,.86,.59),smoothstep(.02,.55,path));
	ink = mix(mix(ink,vec3(.84,.79,.63),.7),ink,texture(encounters,p).r);
	vec2 edge = abs(p-.5);
	float wash = smoothstep(.47,.53,max(edge.x,edge.y));
	ink = mix(ink,vec3(.87,.8,.63),wash);
	COLOR = vec4(ink,1.-smoothstep(1.,1.028,length(q)));
}
