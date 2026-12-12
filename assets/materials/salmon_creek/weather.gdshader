shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform bool snow;
varying float opacity;

void vertex(){
	// Face the screen and fade out before a nearby streak fills the lens.
	// CPUParticles3D and GPUParticles3D both supply per-particle transforms.
	vec4 centre = VIEW_MATRIX * MODEL_MATRIX[3];
	opacity = smoothstep(.79,2.48,-centre.z);
	MODELVIEW_MATRIX = mat4(vec4(1.,0.,0.,0.),vec4(0.,1.,0.,0.),vec4(0.,0.,1.,0.),centre);
	if (!snow) {
		vec3 wind = mat3(VIEW_MATRIX)*vec3(.12,0.,.05);
		VERTEX.x -= VERTEX.y*wind.x;
	}
}

void fragment(){
	vec2 p = UV*2.-1.;
	float r = dot(p,p);
	float falloff = 1.-smoothstep(.02,1.,r);
	float tail = .36+.52*UV.y;
	ALBEDO = snow ? vec3(.86,.94,1.) : vec3(.47,.69,.91);
	ALPHA = opacity*falloff*(snow ? .78 : tail*.63);
}
