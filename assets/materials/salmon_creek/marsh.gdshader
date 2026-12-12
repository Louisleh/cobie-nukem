shader_type spatial;
render_mode unshaded, world_vertex_coords, cull_disabled, shadows_disabled;

// A fixed, world-aligned moving window of sprung blades. The far edge
// retracts below the pitch before the next cell recycles.
uniform float wind = 1.0;
uniform sampler2D relief : filter_linear_mipmap, repeat_enable;
varying vec3 glint;

void vertex() {
	vec3 eye = CAMERA_POSITION_WORLD;
	vec2 anchor = floor(eye.xz * 0.5) * 2.0;
	vec3 point = VERTEX;
	point.xz += anchor;
	vec2 p = point.xz;
	float range = length(p-eye.xz);
	float edge = smoothstep(4.5,10.6,abs(p.x));
	float band = 1.0 - smoothstep(6.0,10.0,range);
	float extent = min(12.8-abs(p.x),17.9-abs(p.y));
	float grass = band * smoothstep(0.05,0.45,extent);
	vec2 delta = p - eye.xz;
	float away = smoothstep(0.1,1.0,range);
	float ground = 0.5 + 0.5 * sin(p.x*2.53 + 0.7*sin(p.y*1.25)) * cos(p.y*2.37 - 0.1*sin(p.x*0.87));
	float phase = sin(TIME*2.9 + 1.94*p.x + 0.82*p.y) * wind;
	float spring = mix(0.48,1.26,edge) * mix(0.51,1.25,ground) * grass;
	// Keep lines just as short as their painted turf. Leave the puddles open.
	spring *= smoothstep(0.04,0.16,abs(mod(p.y,8.0)-4.0));
	spring *= smoothstep(0.04,0.18,abs(abs(p.x)-10.0));
	float moisture = textureLod(relief, p*vec2(0.061,0.097),1.0).b;
	spring *= 1.0 - smoothstep(0.68,0.735,moisture) * (1.0-edge*0.68);
	point.y = -0.007 + point.y*spring*away;
	point.x += ((0.32 + phase*0.25) * point.y);
	VERTEX = point;
	vec3 root = vec3(0.037,0.191,0.159);
	vec3 tip = mix(vec3(0.072,0.46,0.332),vec3(0.37,0.59,0.348),COLOR.g*ground);
	glint = mix(root,tip,UV.y*0.84 + COLOR.r*0.11) * (0.63+0.45*COLOR.b);
	if (COLOR.r > 0.91) {
		glint += UV.y*vec3(0.29,0.18,0.11) * (0.6+0.4*phase);
	}
}

void fragment() {
	ALBEDO = glint;
}
