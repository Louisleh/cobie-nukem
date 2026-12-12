shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
#include "res://assets/materials/salmon_creek/wet_glass.gdshaderinc"

// The field is a horizontal 26 x 36 m slab. Project the shed lights onto
// a broken wet surface without sampling the screen or a reflection viewport.
uniform sampler2D turf : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D fibers : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world.xz;
	vec3 nap = texture(turf, p * 0.31).rgb;
	vec3 bumps = texture(fibers, p * 0.31).rgb;
	float grain = nap.g * 0.57;
	float swale = texture(fibers, p * vec2(0.061, 0.097)).b * 0.272;
	float ripples = texture(fibers, p * vec2(0.13, 0.91)).g * 0.34;
	float hill = sin(p.x*1.78 + sin(p.y*2.63)*0.55) * cos(p.y*2.46 + 0.7*sin(p.x*1.44));
	float hollow = swale + (grain - 0.18) * 0.13 + 0.026 * hill;
	float puddles = smoothstep(0.195,0.218,hollow);
	float damp = smoothstep(0.164,0.20,hollow);
	float stripe = smoothstep(-0.15, 0.15, sin(p.y * 1.5708));
	vec3 grass = mix(vec3(0.038, 0.114, 0.107), vec3(0.092, 0.29, 0.226), grain * 1.8 + stripe * 0.22);
	vec3 ray = world - CAMERA_POSITION_WORLD;
	float facing = smoothstep(0.0, 0.5, -normalize(ray).z);
	float depth = max(0.08, -ray.z);
	float reach = (p.y + 18.6) / depth;
	vec2 mirror = vec2(p.x + ray.x * reach, -ray.y * reach);
	mirror += (ripples - 0.16) * vec2(3.2, 12.0);
	float glow = 1.0 - smoothstep(0.0, 1.75, abs(abs(mirror.x) - 4.27));
	float window = 1.0 - smoothstep(4.6, 7.7, abs(mirror.x));
	float roof = 1.0 - smoothstep(0.0, 2.5, abs(mirror.y - 5.2));
	float lamp = glow * (1.0 - smoothstep(0.0, 4.3, abs(mirror.y - 2.8)));
	float amber = (0.48 * window * roof + lamp) * facing;
	float edge = 1.0 - smoothstep(7.5, 13.0, abs(p.x));
	float broken = (0.21 + puddles * 0.79) * clamp(0.62 + (ripples - 0.17) * 2.9, 0.10, 1.0);
	ALBEDO = mix(grass, nap, 0.65) * (0.64 + 0.36 * edge) * (0.95 + stripe * 0.18 - 0.5 * puddles);
	vec3 direct = normalize(ray);
	float angle = 1.0 - clamp(-direct.y,0.0,1.0);
	vec2 ring = drizzle(p*1.42,TIME) * (1.0 - still_water) * (1.0 - smoothstep(5.0,15.0,length(ray)));
	vec2 scatter = (bumps.xy - 0.5)*0.126 + ring * 0.113;
	vec3 reflected = reflect(direct,normalize(vec3(scatter.x,1.0,scatter.y)));
	vec3 stands = mirror_room(world,reflected,1.95-1.24*puddles);
	float frost = (0.09 + 0.75*puddles + 0.16*damp) * (0.46 + 0.52*angle*angle);
	ALBEDO *= (1.0 - frost*0.81) * vec3(1.21,1.09,0.95);
	vec2 blade = (bumps.xy - 0.5) * mix(0.70, 0.12, puddles);
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX)*vec3(blade.x, 0.0, blade.y));
	ROUGHNESS = mix(0.87, 0.26, puddles);
	SPECULAR = 0.32;
	EMISSION = broken * (vec3(0.059, 0.155, 0.205) * (0.4 + 0.6 * puddles)
			+ vec3(1.08, 0.57, 0.16) * amber)
			+ stands*frost*vec3(0.96,1.0,1.09) + vec3(0.44,0.72,1.0)*length(ring)*puddles*0.48;
}
