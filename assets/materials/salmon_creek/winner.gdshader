shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, fog_disabled, depth_draw_never;
uniform float seconds = 0.0;
uniform float power = 1.0;
uniform bool still = false;
varying float sparkle;
varying float bloom;

void vertex() {
	float id=COLOR.r;
	float s=length(MODELVIEW_MATRIX[0].xyz);
	vec3 centre=MODELVIEW_MATRIX[3].xyz;
	vec2 p=UV*2.-1.;
	float t=seconds;
	float sky=COLOR.g;
	float angle=COLOR.b*TAU+t*(.161+.22*sky);
	vec2 radial=vec2(cos(angle),sin(angle));
	float turn=angle*1.78+sky*2.89;
	float age=fract(t*(.47+.25*sky)+id*9.71);
	float glow=pow(max(0.,sin(PI*age)),4.);
	float scale=mix(.074,.288,sky)*(.26+.74*glow);
	sparkle=(still ? .0 : glow)*power;
	bloom=0.;
	if(id<.01){
		centre.xy+=p*1.13*s;
		centre.z-=.047*s;
		bloom=power;
		sparkle=0.;
	} else {
		vec2 point=radial*(.54+.327*age+.18*sky);
		point.y+=age*.21-.046;
		centre.xy+=s*(point+mat2(vec2(cos(turn),sin(turn)),vec2(-sin(turn),cos(turn)))*p*scale);
		centre.z-=.132*s;
	}
	POSITION=PROJECTION_MATRIX*vec4(centre,1.);
}

void fragment(){
	vec2 d=abs(UV*2.-1.);
	float r=length(d);
	float crosslet=1.-smoothstep(.084,.91,sqrt(d.x)+sqrt(d.y));
	float centre=1.-smoothstep(.028,.139,r);
	float flare=(crosslet*2.21+centre*.91+.12*exp(-5.*r))*sparkle;
	float outer=bloom*pow(max(0.,1.-r),2.1);
	ALBEDO=vec3(1.,.377,.035)*outer*2.3+vec3(1.,.901,.467)*flare;
	ALPHA=1.;
}
