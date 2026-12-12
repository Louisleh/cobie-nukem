shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
uniform sampler2D nap : repeat_enable, filter_linear_mipmap;
uniform int braid = 0;
varying vec3 direction;
varying vec3 point;

void vertex() {
	direction = NORMAL;
	point = VERTEX;
}

float dot_print(vec2 p,float r,float aa) {
	return 1.-smoothstep(r-aa,r+aa,length(p));
}

float foil(vec2 p,float w) {
	vec2 d=vec2(abs(p.x),p.y);
	float base=dot_print((p+vec2(0.,.096))*vec2(.77,1.0),.125,w);
	base+=dot_print(d-vec2(.079,.132),.069,w);
	base+=dot_print(d-vec2(.206,.043),.057,w);
	base+=dot_print(d,.367,w)-dot_print(d,.344,w);
	float angle=atan(d.x,d.y+.000001);
	float dotline=dot_print(d,.405,w)-dot_print(d,.387,w);
	base+=dotline*smoothstep(.12,.56,cos(34.*angle));
	return clamp(base,0.,1.);
}

void fragment() {
	vec3 q=normalize(direction);
	vec3 n=normalize(NORMAL);
	vec3 v=normalize(VIEW);
	vec3 sun=normalize(vec3(-.51,.82,.53));
	vec3 cool=normalize(vec3(.63,.38,-.56));
	float front=max(0.,dot(n,v));
	float rim=pow(1.-front,2.);
	float diffuse=dot(sun,n);
	float golden=smoothstep(-.71,.72,diffuse);
	vec2 uv=vec2(.43*q.x+.22*q.z,q.y*.51+.24*q.z);
	vec3 velvet=texture(nap,uv).rgb;
	vec3 micro=texture(nap,1.94*uv).rgb;
	float grain=clamp((velvet.r-.5)*.69+(micro.g-.5)*.77,-.24,.24);
	float sky=max(0.,dot(n,cool));
	vec3 h=normalize(sun+v);
	float glint=pow(max(0.,dot(n,h)),44.);
	float spec=pow(max(0.,dot(n,h)),182.);
	vec3 high=vec3(1.,.979,.797);
	vec3 red=vec3(.688,.24,.021);
	vec3 dye=mix(red,vec3(1.04,.786,.108),golden);
	dye+=grain*vec3(.372,.541,.24);
	dye+=vec3(.11,.265,.44)*sky*sky;
	dye+=vec3(.87,.69,.24)*rim*.67;
	dye+=high*(.098*glint+.022*spec);
	if(braid==0) {
		vec2 p=vec2(q.x,q.y-.039);
		float aa=clamp(.57*(fwidth(q.x)+fwidth(q.y)),.006,.059);
		float stamp=foil(p,aa);
		float lip=foil(p+vec2(-.009,.019),aa)-foil(p-vec2(-.015,.013),aa);
		vec3 medal=mix(vec3(.237,.052,.032),vec3(.751,.256,.056),golden*.74);
		float edge=dot_print(p,.333,aa)-dot_print(p,.315,aa);
		dye=mix(dye,medal,stamp*.95);
		dye+=high*(lip*.29+edge*.23);
	} else {
		vec3 cord=normalize(point);
		float stitch=sin(atan(cord.y+.00001,cord.z)*88.0+cord.x*31.);
		vec3 thread=braid==1 ? mix(vec3(.228,.061,.015),vec3(.99,.447,.056),golden)
				: mix(vec3(.858,.408,.063),vec3(1.,.96,.708),golden);
		dye=thread+(.34*glint+.61*spec)*high+stitch*.039+rim*vec3(.61,.31,.11);
	}
	ALBEDO=dye;
}
