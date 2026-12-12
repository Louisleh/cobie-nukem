shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
#include "res://assets/materials/salmon_creek/wet_glass.gdshaderinc"

// In metres, including sloped slabs. World projection keeps adjoining pieces
// continuous. Reverse the projection for walls without duplicating their UVs.
uniform sampler2D paint : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 bounce : source_color;
uniform float width = 7.5;
uniform float section = 0.0;
uniform float tiling = 0.25;
uniform float metal = 0.24;
uniform float spacing = 6.0;
uniform float offset = 0.0;
uniform float lamp_length = 2.0;
uniform float deck_height = 4.0;
uniform float level = 1.0;
varying vec3 pos;
varying vec3 surface;
varying vec2 panel;

void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	surface = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	vec3 axis = abs(surface);
	panel = axis.y > 0.7 ? pos.xz : (axis.x > 0.7 ? pos.zy : pos.xy);
}

float cycle(float x, float period) {
	return abs(fract(x / period + 0.5) - 0.5) * period;
}

void fragment() {
	vec2 uv = panel * tiling;
	vec3 base = texture(paint, uv).rgb;
	vec3 shape = texture(relief, uv).rgb;
	vec2 slope = (shape.xy - 0.5) * 1.36;
	vec3 basis = abs(surface.y) > 0.7 ? vec3(slope.x, 0.0, slope.y) :
		(abs(surface.x) > 0.7 ? vec3(0.0, slope.y, slope.x) : vec3(slope, 0.0));
	NORMAL = normalize(mat3(VIEW_MATRIX) * (surface + basis));
	vec3 incident = pos - CAMERA_POSITION_WORLD;
	vec3 reflected = reflect(normalize(incident), normalize(surface + basis * 0.36));
	float across = abs(pos.x);
	float beam = cycle(pos.z - offset, spacing);
	float pool = 1.0 - smoothstep(0.0, spacing * 0.52, beam);
	float edges = smoothstep(0.0, 1.85, width - across);
	float floor_fade = smoothstep(-0.18, 1.16, pos.y);
	float ao = mix(0.42 + floor_fade * 0.58, 0.55 + edges * 0.45, step(0.7, surface.y));
	float old = texture(relief, panel * 0.036).b;
	float wet = smoothstep(0.34, 0.72, 0.82 - shape.b * 0.67 + (old - 0.55) * 0.85);
	vec3 p = pos + reflected * ((deck_height - pos.y) / max(0.055, reflected.y));
	float x = abs(p.x);
	float z = cycle(p.z - offset, spacing);
	if (section > 3.5) {
		x = abs(x - 11.7);
	}
	float blur = 0.29 + 0.84 * shape.b;
	float band = 1.0 - smoothstep(lamp_length, lamp_length + blur, x);
	float spec = band * (1.0 - smoothstep(0.02, blur, z));
	float haze = 1.0 / (1.0 + z*z + 0.26*x*x);
	float grazing = smoothstep(0.0, 0.16, reflected.y);
	float contact = abs(surface.y) > 0.7 ? 1.0 : 0.22;
	float shine = (spec * 0.55 + haze * 0.39) * grazing * contact * (0.13 + wet * 0.9);
	// Settled rubber at the edges of the walking lane, inlaid markings.
	float lane = abs(across - width * 0.51);
	float worn = smoothstep(0.05, 0.13, 0.19 - lane);
	float line = (1.0 - smoothstep(0.016, 0.035 + fwidth(pos.x), abs(lane - 0.10)));
	line *= step(0.94, surface.y) * (0.42 + shape.x * 0.5);
	vec3 ink = section < 2.5 ? vec3(0.96, 0.65, 0.21) : vec3(0.43, 0.79, 0.77);
	if (section > 3.5) { line *= 0.0; }
	base = mix(base, ink, line) * (1.0 - 0.08 * worn);
	vec3 luminous = (0.19 + pool * 0.34) * mix(vec3(0.56,0.74,0.88), bounce, pool);
	ALBEDO = level * base * ao * (1.08 - wet * 0.28);
	METALLIC = metal;
	ROUGHNESS = clamp(shape.b - wet * 0.14, 0.22, 0.88);
	SPECULAR = 0.33;
	EMISSION = level * ao * (base * luminous + bounce * shine * 1.2);
	if (half_extent.y > 0.0 && surface.y > 0.9 && (section < 1.5 || section > 2.5) && abs(pos.y) < 0.16) {
		bool outside = section > 3.5;
		vec2 water = vec2(0.0);
		if (outside) {
			water = drizzle(pos.xz*1.27,TIME) * (1.0 - still_water) * (1.0-smoothstep(4.0,14.0,length(incident)));
		}
		vec3 perturbed = normalize(surface + basis*0.54 + vec3(water.x,0.0,water.y)*0.084);
		vec3 ray = reflect(normalize(incident),perturbed);
		vec3 room = mirror_room(pos,ray,(outside ? 1.84 : 2.3) - 1.23*wet);
		float strength = (0.12 + pow(1.0-clamp(ray.y,0.0,1.0),2.0)*0.61) * (0.42 + 0.62*wet);
		strength *= outside ? 0.89 : 0.69;
		ALBEDO *= 1.0 - strength*0.69;
		EMISSION = mix(EMISSION,room*ao,strength) + 0.21*length(water);
	}
}
