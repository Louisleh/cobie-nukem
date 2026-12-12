// Static architecture only. A fresh camera ray intersects the room envelope,
// so a reflected sign stays below the real one when the viewer strafes.
// Five 91-degree tiles from tools/bake_blue_hour_probes.gd.
uniform sampler2D gallery : source_color, repeat_disable, filter_linear_mipmap;
uniform vec3 centre;
uniform vec3 half_extent;
uniform float still_water = 0.0;

vec3 mirror_room(vec3 world, vec3 bounce, float blur) {
	vec3 local = world - centre;
	vec3 safe_ray = mix(vec3(-1.0), vec3(1.0), step(vec3(0.0),bounce)) * max(abs(bounce),vec3(0.0001));
	vec3 distance_to_edge = (sign(safe_ray) * half_extent - local) / safe_ray;
	float travel = max(0.01,min(distance_to_edge.x,min(distance_to_edge.y,distance_to_edge.z)));
	vec3 ray = local + bounce * travel;
	ray.y = max(ray.y,0.017);
	vec3 a = abs(ray);
	vec2 tile;
	vec2 p;
	if (a.y > max(a.x,a.z)) {
		tile = vec2(1.0,1.0);
		p = vec2(ray.x,-ray.z) / a.y;
	} else if (a.x > a.z) {
		tile = ray.x > 0.0 ? vec2(1.0,0.0) : vec2(0.0,1.0);
		p = vec2(ray.z * sign(ray.x),-ray.y) / a.x;
	} else {
		tile = ray.z < 0.0 ? vec2(0.0,0.0) : vec2(2.0,0.0);
		p = vec2(-ray.x * sign(ray.z),-ray.y) / max(0.0001,a.z);
	}
	vec2 uv = (tile + 0.5 + p * 0.49135) / vec2(3.0,2.0);
	return textureLod(gallery,uv,blur).rgb;
}

// A sparse, dephased set of concentric wave fronts, in world metres.
vec2 drizzle(vec2 plane, float time) {
	vec2 cell = floor(plane);
	vec3 h = fract(cell.xyx * vec3(0.1013, 0.1031, 0.0971));
	h += dot(h, h.yzx + 33.33);
	h = fract((h.xxy + h.yzz) * h.zyx);
	float elapsed = fract(h.z + time * 0.80);
	vec2 d = fract(plane) - mix(vec2(0.32), vec2(0.68), h.xy);
	float radius = length(d);
	float distance_to_crest = elapsed * 0.47 - radius;
	float damp = smoothstep(0.0,0.032,distance_to_crest) * (1.0-smoothstep(0.035,0.105,distance_to_crest));
	float wave = damp * sin(distance_to_crest*133.0) * (1.0 - smoothstep(0.04,0.30,radius));
	return wave * d / max(0.02,radius);
}
