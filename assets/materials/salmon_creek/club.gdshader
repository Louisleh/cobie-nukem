shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
uniform vec3 dye : source_color = vec3(.07,.14,.24);
uniform float polish = .58;
uniform bool painted = false;
varying vec3 pos;
varying vec3 enamel;

void vertex(){
	pos=VERTEX;
	enamel=painted ? pow(max(COLOR.rgb,vec3(.0001)),vec3(.535)) : dye;
}

void fragment(){
	vec3 n=normalize(NORMAL);
	vec3 v=normalize(VIEW);
	float grain=texture(noise_map,pos.xy*.59+pos.z*vec2(.42,.137)).b;
	float fleck=texture(noise_map,pos.xz*vec2(1.36,.38)).r;
	float edge=1.-clamp(dot(n,v),0.,1.);
	vec3 key=normalize(vec3(-.54,.91,.32));
	float sun=smoothstep(-.52,.67,dot(n,key));
	vec3 r=reflect(-v,n);
	float tube=smoothstep(.62,.98,sin(6.3*r.y+1.21*r.x+.2));
	float rim=smoothstep(.53,.99,dot(r,normalize(vec3(.64,.34,-.73))));
	float sheen=pow(max(0.,dot(n,normalize(v+key))),45.);
	float nick=pow(abs(fleck-.5)*1.88,4.);
	float dim=.92+.26*(grain-.5)+.18*(fleck-.5);
	vec3 bronze=vec3(1.,.779,.39);
	vec3 steel=vec3(.32,.87,1.);
	vec3 color=enamel*dim*mix(vec3(.57,.46,.51),vec3(1.15,1.16,1.05),sun);
	color+=polish*(.184*tube*mix(steel,bronze,sun)+bronze*sheen*.71);
	color+=steel*polish*(rim*.65+edge*.28);
	if(painted) {
		float glow=step(.54,enamel.g)*step(enamel.r,.58);
		color+=steel*glow*.25;
	} else {
		float cuts=1.-smoothstep(.018,.073,abs(sin(63.*pos.y+2.1*pos.x)));
		color+=vec3(.38,.42,.46)*polish*max(nick*.5,cuts*.138);
	}
	ALBEDO=color;
}
