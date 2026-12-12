shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
#include "res://assets/materials/salmon_creek/wet_glass.gdshaderinc"

// Five sites along the harbour. The reflected skyline stays world-locked
// with the same shader path and a different room for each block.
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pavers : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform int site = 0;
varying vec3 world;

void vertex(){
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

float cycle(float x, float width) {
	return abs(fract(x/width+.5)-.5)*width;
}

float paint(float x,float width){
	float softness = clamp(.81*fwidth(x),.004,.24);
	return 1.0-smoothstep(width-softness,width+softness,abs(x));
}

void fragment(){
	vec2 q=world.xz;
	float x=abs(q.x);
	vec2 uv=q*(site==0 ? .29 : .173);
	vec4 load=texture(grain,q*.283);
	vec4 b=texture(grain,q*vec2(.061,.082));
	vec4 s=texture(detail,uv);
	vec3 deck=texture(pavers,uv).rgb;
	vec3 ray=world-CAMERA_POSITION_WORLD;
	float distance_to_eye=length(ray);
	float wear=smoothstep(.27,.68,load.b+.1*b.b);
	float grate=0.;
	float edge=max(0.,1.-smoothstep(.0,1.51,half_extent.x-x));
	if(site==0){
		float shoulder=smoothstep(2.89,2.96,x);
		vec3 road = vec3(.133,.159,.215)*(.62+.47*wear);
		deck=mix(road,deck*.78,shoulder);
		float gutter=paint(x-2.99,.117);
		float tile=paint(cycle(q.y,.146),.044);
		grate=paint(x-2.99,.096)*step(2.48,cycle(q.y,6.0));
		deck=mix(deck,vec3(.19,.31,.36),gutter*.59);
		deck*=1.-.79*tile*grate;
		float line=paint(x-2.51,.073)*wear;
		line+=paint(x-2.77,.021)*.76;
		deck=mix(deck,vec3(1.,.52,.064),clamp(line*.85,0.,1.));
		float crossing=paint(world.z+15.6,1.16)*paint(cycle(q.x,.73),.204)*paint(q.x,2.85);
		deck=mix(deck,vec3(.71,.782,.88),crossing*clamp(.84*wear,.04,1.));
		s.xy=mix(vec2(.5),s.xy,shoulder);
	} else {
		float seam=abs(x-half_extent.x*.59);
		float edge_line=paint(seam,.072)+paint(seam-.23,.025);
		float border=paint(seam,.36)*(site>=3 ? .76 : .20);
		float tread=paint(cycle(world.z+x*.93,1.36),.34);
		deck=mix(deck,vec3(.065,.121,.154),border);
		deck=mix(deck,vec3(.84,.524,.13),wear*clamp(edge_line+border*tread,0.,1.));
	}
	float channel=1.-smoothstep(.0,.73,abs(x-2.77));
	float height=load.b*.14+b.b*.76+.18*channel;
	float wet=smoothstep(.363,.532,height);
	vec2 rings=vec2(.0);
	if (site!=3 && distance_to_eye<15. && still_water<.99){
		rings=drizzle(q*1.29,TIME)*wet*(1.-smoothstep(7.,15.,distance_to_eye));
	}
	vec2 slope=(load.xy-.5)*.416 + (s.xy-.5)*.729;
	vec2 soft=slope*(.57-.515*wet)+(b.xy-.5)*.03+.083*rings;
	vec3 light=reflect(normalize(ray),normalize(vec3(soft.x,1.,soft.y)));
	float blur=2.42-1.70*wet+.61*load.b;
	vec3 image=mirror_room(world,light,blur);
	float gloss=.179+.69*pow(1.-clamp(light.y,0.,1.),2.2);
	float weight=(.32+.65*wet)*gloss;
	weight*=1.-.81*grate;
	vec3 fire=vec3(.0);
	if (site<=1) {
		float side=site==0 ? 4.25 : (q.x < .0 ? 4.70 : 8.61);
		float glow=1./(1.+1.31*pow(abs(x-side),2.)+.9*pow(cycle(q.y+.87,6.92),2.));
		fire+=vec3(.38,.149,.041)*glow;
		fire+=vec3(.02,.062,.118)*exp(-x*.42);
	}
	vec3 dir=normalize(vec3(slope.x,.962,slope.y));
	NORMAL=normalize(mat3(VIEW_MATRIX)*dir);
	ALBEDO=(site == 0 ? deck : deck*.63)*(1.-.24*wet)*(1.-weight*.64)*(1.-.59*edge);
	EMISSION=fire+deck*vec3(.18,.23,.36)*(1.-weight)+image*weight*(site==0 ? 1.15 : .91)+.24*length(rings);
	METALLIC=site>=3 ? .31 : .076;
	ROUGHNESS=.62-.362*wet;
	SPECULAR=.37;
}
