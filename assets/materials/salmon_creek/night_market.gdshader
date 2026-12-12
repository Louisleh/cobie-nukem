shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
uniform sampler2D relief : filter_linear_mipmap,repeat_enable;
uniform int finish = 0;
uniform bool pacific = false;
uniform bool enamel = false;
uniform bool shutters = false;

varying vec3 local;
varying vec3 wall;
varying vec3 tint;

void vertex() {
	local = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	wall = normalize(MODEL_NORMAL_MATRIX*NORMAL);
	tint = COLOR.rgb;
}

float edge(float x,float size){
	float px = clamp(fwidth(x),.002,.12);
	return smoothstep(-px,px,size-abs(x));
}

float dash(float x,float size){
	return abs(fract(x/size+.5)-.5)*size;
}

float hash(vec2 cell){
	vec3 k=fract(cell.xyx*vec3(.113,.1031,.121));
	k+=dot(k,k.yzx+22.73);
	return fract((k.x+k.z)*k.y);
}

void fragment(){
	vec2 uv=abs(wall.x)>.5 ? local.zy : local.xy;
	if (abs(wall.y)>.5) uv=local.xz;
	vec4 s=texture(relief,uv*.219);
	float field=texture(relief,uv*.063).b;
	vec3 c = pow(max(tint,vec3(.002)),vec3(.728));
	float gain = 1.00;
	float x=abs(local.x);
	float y=local.y;
	float z=local.z;
	bool near = abs(x-5.33)<2.42 && z > -52.;
	float glaze=0.;
	vec3 fill=vec3(.0);
	vec2 low = uv;
	float side = step(0.,local.x);
	float bay = dash(z+side*1.5-1.,7.);
	if(pacific){
		// Salt-washed plaster, alternating shutters and awnings.
		float unit=floor((z+8.5)/9.);
		float choice=hash(vec2(unit,side));
		vec3 seaside=mix(vec3(.71,.274,.167),vec3(.085,.428,.467),step(.5,choice));
		if (shutters){
			float pane=1.-edge(dash(z-5.,.55),.018)-edge(dash(y-.42,.32),.014);
			vec3 sky=mix(vec3(.072,.14,.238),vec3(.256,.51,.62),s.b);
			vec3 glow=mix(vec3(.92,.43,.195),vec3(1.,.83,.42),s.b);
			vec3 glass=mix(sky,glow,step(.46,hash(floor(uv/vec2(.55,1.81)))));
			c=mix(vec3(.045,.13,.19),glass,clamp(pane,0.,1.));
			fill=.58*c;
			glaze=.91;
		} else if(enamel) {
			float course=dash(y,.245);
			float coat=edge(course,.014);
			vec3 washed=mix(seaside,vec3(.95,.66,.39),smoothstep(.67,.76,choice));
			c=washed*(.83+.34*s.b-.31*coat);
			c=mix(c,vec3(.989,.819,.615),edge(dash(y-3.27,1.77),.049)*.67);
			c*=.61+.39*smoothstep(2.61,3.97,y);
			fill=c*vec3(.24,.159,.231);
		} else {
			fill=c*.22;
			// Reflected sunset and a band of pale sky on kiosk glass.
			if (x>6.65 && x<7.5 && y<2.82 && abs(wall.x)>.87) {
				vec3 ray=reflect(normalize(local-CAMERA_POSITION_WORLD),normalize(wall));
				float horizon=smoothstep(-.24,.28,ray.y);
				float blinds=edge(dash(y+.4,.47),.017);
				vec3 sunset=mix(vec3(.17,.062,.11),vec3(.38,.245,.26),horizon);
				fill+=sunset*(.71+.56*s.b)*(.52-.38*blinds);
				glaze=.87;
			}
		}
	} else {
		// Recessed panes, alternately bonded brickwork and worn edges.
		float warm = step(.33,c.r)*step(.61,c.g);
		float pane = step(.074,c.g)*step(c.r,c.g*.76);
		float glass = pane * step(.79,abs(wall.x));
		vec2 bricks=uv*vec2(1.76,4.63);
		bricks.x+=.5*floor(bricks.y);
		float joint=min(dash(bricks.x,1.)*.53,dash(bricks.y,1.));
		float mortar=edge(joint,.034);
		float patina=.86+.23*hash(floor(bricks))+.15*(s.b-.5);
		float ground=1.-smoothstep(.01,.65,y);
		float structure=smoothstep(4.81,5.26,x)*step(-52.,z)*(1.-glass)*step(.76,abs(wall.x));
		c=mix(c,mix(c*patina,vec3(.53,.42,.36),mortar*.337),structure);
		float lamp=1./(1.+pow(max(0.,bay-2.73),2.)+1.7*pow(abs(y-2.54),2.)+.9*pow(abs(bay-2.73),2.));
		float retail=1.-smoothstep(2.5,4.26,y);
		vec3 spill = vec3(.923,.36,.081)*lamp+vec3(.87,.18,.03)*retail*.29;
		spill+=mix(vec3(.29,.067,.12),vec3(.041,.294,.34),side)*exp(-.42*abs(y-4.7));
		fill=c*(vec3(.34,.45,.66)+spill*.94)*(1.-.77*ground);
		if (near) fill+=spill*(.134+.14*s.b);
		if(glass>.5){
			vec2 cell=floor(uv/vec2(1.65,2.12));
			float life=step(.59,hash(cell));
			float shutter=edge(dash(y+.42,.16),.023);
			vec3 light=mix(vec3(.02,.119,.19),vec3(.853,.36,.113),life);
			fill+=light*(.37+.46*s.b)*(.89-.46*shutter);
		}
		glaze=.82*glass;
	}
	if(finish>0) {
		float d=hash(floor(vec2(z*.61,y*.49)));
		vec3 lamp = finish==1 ? mix(vec3(.97,.387,.123),vec3(1.,.82,.541),d) : vec3(.14,.847,1.);
		if(pacific) lamp=mix(lamp,vec3(1.,.79,.51),.49);
		float slats=1.-.193*edge(dash(y,.178),.017);
		fill=lamp*slats*(.87+.23*field);
		c=lamp*.19;
	}
	float grain = mix(.88,1.034,s.g)+.088*(field-.43);
	ALBEDO=c*grain*gain;
	ROUGHNESS=.75-.49*glaze;
	METALLIC=.117+glaze*.31;
	SPECULAR=.31;
	EMISSION=fill*grain;
}
