shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

// Repeated mineral samples are in metres. A second projection at a
// different angle breaks up the repeating shapes on long sightlines.
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
uniform int family = 0;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}

float stripe(float d, float w) {
	float px = clamp(fwidth(d),.001,.18);
	return 1.-smoothstep(w-px,w+px,abs(d));
}

float course(float x,float period) {
	return abs(fract(x/period+.5)-.5)*period;
}

void fragment() {
	vec2 q = world.xz;
	vec4 g = texture(grain,q*.072);
	vec4 s = texture(grain,q*.58);
	vec4 a = texture(grain,mat2(vec2(.04,.031),vec2(-.031,.04))*q);
	float breakage = .23*g.b + .21*a.b + .56*s.b;
	float shade = smoothstep(.16,.85,breakage);
	vec2 normal = g.xy-.5+(s.xy-.5)*.46;
	vec3 rock = vec3(.05);
	vec3 fill = vec3(.0);
	float rough = .87;
	float metal = 0.;
	float x = abs(q.x);
	float gleam = 0.;
	float gain = 1.;
	if (family <= 1) {
		// Ejecta ridges with their own relief and self-shadow. The two
		// track ribbons line up with the landing sledge beside the airlock.
		vec2 gradient = vec2(texture(grain,q*.072+vec2(.0015,0.)).a,
			texture(grain,q*.072+vec2(0.,.0015)).a) - g.a;
		normal -= gradient*3.28;
		float track = abs(x-1.78-.092*sin(q.y*.71)*sign(q.x));
		float tread = stripe(track,.34)*stripe(course(q.y+.73*track,.345),.105);
		float height = .68*g.a+.32*a.a;
		float light = clamp(.27+height+dot(gradient,vec2(-1.6,.94)),.30,1.18);
		rock = mix(vec3(.103,.102,.153),vec3(.55,.578,.72),.22+.79*shade);
		rock *= light*(family == 1 ? .57 : .96);
		fill = vec3(.044,.044,.114)*light+.16*rock;
		if (family == 0) {
			rock *= 1.-.49*tread;
			float radius = length(q);
			float paint = stripe(radius-6.81,.127)+stripe(radius-7.38,.031);
			float tick = stripe(sin(32.*atan(q.y,q.x+.00001)),.084)*stripe(radius-6.49,.174);
			float lettering = max(stripe(x-4.8,.058),stripe(x-5.,.028))*step(7.,radius);
			float coat = clamp(paint+tick+lettering,0.,1.)*smoothstep(.29,.52,breakage);
			rock = mix(rock,vec3(1.,.79,.31),coat);
			fill += coat*vec3(.19,.121,.027);
		}
		gain = 1.47;
	} else if (family < 6) {
		float folds = sin(q.x*2.6+1.51*sin(q.y*.77)+.83*sin(q.x*1.74+q.y*.22));
		float snow = clamp(.11+.64*g.b+.26*a.b+.29*s.b+.08*folds,.22,1.);
		float tire = abs(x-1.41-.17*sin(q.y*.43)*sign(q.x));
		float cost = stripe(tire,.213)+.21*stripe(tire,.331);
		float ridge = cost*(.14+.17*stripe(course(q.y-tire*.63,.32),.07));
		normal += vec2(.044*folds,.016*cos(q.y*4.));
		float rut = family == 2 || family == 5 ? ridge : 0.;
		rock = mix(vec3(.218,.353,.588),vec3(.767,.816,.923),snow-rut);
		fill = vec3(.048,.067,.108)*(1.-rut);
		rough = .69;
		float frost = texture(grain,q*2.85).r;
		gleam = smoothstep(.76,.886,frost)*smoothstep(.31,.48,g.b);
		if (family == 3) {
			rock = mix(rock,vec3(1.,.82,.67),.18);
			fill += .072;
		} else if (family == 4) {
			rock *= vec3(.29,.63,.89)*mix(.46,1.07,g.b);
			normal *= .51;
			float cracks = stripe(g.b-.57,.006)*stripe(a.b-.33,.19);
			fill += vec3(.094,.275,.38)*(.51+cracks+.26*g.r);
			rough = .12;
			metal = .21;
		} else if (family == 5) {
			float damp = smoothstep(.25,.76,g.b);
			vec3 road = vec3(.12,.15,.22)*(.53+.87*shade-.35*cost);
			float line = stripe(x-.158,.068)*step(1.37,course(q.y,4.6));
			road = mix(road,vec3(.94,.62,.083),line*smoothstep(.21,.57,s.b));
			road = mix(road,vec3(.76,.82,.84),stripe(x-4.74,.095));
			float churn = clamp(.25*pow(g.b,2.)+.19*cost+smoothstep(3.8,9.2,x+2.*(g.b-.5)),0.,1.);
			rock = mix(road,rock,churn);
			rough = mix(.37+.16*damp,.76,churn);
			fill *= .39+.57*churn;
		}
	} else if (family == 6) {
		float wash = .83*sin(q.x*.82+q.y*.43)+.28*sin(q.y*1.72)+a.b;
		float edge = smoothstep(5.,10.9,x+wash*1.16);
		float ripple = sin(q.x*14.2+wash*2.88+s.b*.38);
		float dune = smoothstep(-.76,.92,ripple);
		// Darker, combed sand where the breakers passed. Let the wet edge
		// wander rather than drawing a straight boundary along the beach.
		float detail = 1.-smoothstep(.032,.21,length(fwidth(q)));
		float ridge = pow(max(0.,ripple),2.)*detail;
		float rake = smoothstep(.0,.47,abs(fract(q.y*.187+.501*s.b)-.5));
		normal += vec2(.081*ripple,.026*dune)*detail;
		rock = mix(vec3(.518,.315,.189),vec3(.882,.643,.413),.14+.76*shade+.14*dune);
		rock *= (.91+.074*ridge+.05*rake)*(1.-.54*edge);
		float runup = (1.-smoothstep(.03,.52,abs(x+wash*.96-8.26)))*edge;
		float seafoam = runup*smoothstep(.32,.79,s.a+.278*g.b);
		vec3 ray = normalize(world-CAMERA_POSITION_WORLD);
		float sunset = pow(max(0.,dot(ray,normalize(vec3(-.34,-.11,-.94)))),13.);
		fill = vec3(.114,.068,.059)*(1.-.68*edge);
		fill += edge*(vec3(.071,.134,.182)+vec3(.57,.232,.098)*(dune*.38+sunset*.43));
		fill += seafoam*vec3(.677,.65,.58);
		rough = .81-.586*edge;
	} else {
		// Terrazzo promenade. Cast-in brass strips and a faded fan motif.
		vec2 tile = q/1.48;
		tile.x += floor(tile.y)*.5;
		float joint = min(course(tile.y,1.),course(tile.x,1.));
		float band = abs(x-3.97);
		float edge = stripe(joint,.009);
		float inset = 1.-smoothstep(.27,.31,band);
		float radius = length(vec2(course(q.y,.94),band));
		float fan = stripe(radius-.226,.047)*inset;
		rock = mix(vec3(.46,.315,.222),vec3(.79,.638,.48),.26+.49*shade);
		rock = mix(rock,vec3(.086,.34,.34),inset*.88);
		rock = mix(rock,vec3(1.,.644,.204),clamp(fan+stripe(band-.309,.032),0.,1.));
		// Late sun falls across the polished centre. The recessed counter
		// fronts cast long soft strips of shade toward the line of play.
		float stall = course(q.y-23.13+(.91*x-5.94),4.65);
		float cast = 1.-smoothstep(.08,.57,stall);
		float roll = smoothstep(1.82,6.29,x);
		float shade_edge = smoothstep(5.41,6.79,x);
		float canopy = clamp(roll*(.17+.42*cast)+.72*shade_edge,0.,1.);
		float body = fract(dot(floor(tile),vec2(.7296,.6469)));
		rock *= (.86+body*.19+shade*.13)*(1.-edge*.56);
		rock *= mix(vec3(1.),vec3(.24,.37,.52),canopy);
		float grits = smoothstep(.51,.88,s.b)*.25;
		normal *= .41+.99*grits;
		vec3 sight = normalize(world-CAMERA_POSITION_WORLD);
		float shine = pow(clamp(1.-abs(sight.y),0.,1.),3.);
		float path = abs(sight.x+.33+.014*normal.x)+abs(sight.z+1.)*.36;
		float hot = (1.-smoothstep(.03,.69,path)) * shine;
		fill = rock*vec3(.21,.13,.18) + vec3(.84,.292,.088)*hot*(.37+grits)*(1.-edge);
		fill += vec3(.145,.061,.191)*shine*(1.-canopy*.75);
		metal = mix(.042,.27,inset);
		rough = .41+.29*grits+.27*edge;
	}
	vec3 dir = normalize(vec3(normal.x*gain,1.,normal.y*gain));
	NORMAL = normalize(mat3(VIEW_MATRIX)*dir);
	ALBEDO = rock;
	METALLIC = metal;
	ROUGHNESS = rough;
	SPECULAR = .33;
	EMISSION = fill+vec3(.88,.91,1.)*gleam*.84;
}
