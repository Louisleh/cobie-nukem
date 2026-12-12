shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;

// One quad per fixture. Keep depth testing so walls mask the shaft.
varying float atten;

void vertex() {
	vec3 anchor = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	atten = smoothstep(1.0, 3.6, -anchor.z) * (1.0 - smoothstep(32.0, 65.0, -anchor.z));
	anchor.xy += UV2;
	POSITION = PROJECTION_MATRIX * vec4(anchor, 1.0);
}

void fragment() {
	vec2 q = abs(UV * 2.0 - 1.0);
	float falloff = max(0.0, 1.0 - length(q));
	float streak = max(0.0, 1.0 - q.x) * exp(-q.y * 31.0);
	ALBEDO = COLOR.rgb * (falloff * falloff + streak * 0.27);
	ALPHA = COLOR.a * atten;
}
