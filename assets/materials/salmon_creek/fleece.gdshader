shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_back;

uniform sampler2D weave : repeat_enable, filter_linear_mipmap;
uniform bool free_paw = false;
uniform float gloss = 0.0;
uniform float grain = 0.14;
varying vec2 thread;

void vertex() {
	thread = (VERTEX.xy + VERTEX.z * vec2(0.73, 0.48)) * 1.6;
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	// Keep the jacket inside the first-person depth slice.
	if (free_paw) POSITION.z = mix(POSITION.w, POSITION.z, 0.16);
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	vec3 key = normalize(vec3(-0.48, 0.84, 0.33));
	vec3 rim = normalize(vec3(0.69, 0.55, -0.53));
	float ndl = dot(n, key);
	float band = smoothstep(-0.4, 0.5, ndl);
	float gleam = pow(max(0.0, dot(n, normalize(key+v))), 25.0);
	float edge = pow(1.0 - max(0.0,dot(n, v)), 2.5);
	vec3 dye = mix(vec3(0.028, 0.046, 0.085), pow(max(COLOR.rgb,vec3(0.0)),vec3(0.69)),0.86);
	vec3 bounce = mix(vec3(0.64, 0.48, 0.63), vec3(1.05, 1.01, 0.94), band);
	float fiber = texture(weave, thread).g - 0.5;
	ALBEDO = dye * (bounce + ndl * 0.085 + grain * fiber)
			+ vec3(0.47, 0.72, 0.81) * max(0.0, dot(n,rim)) * (0.09 + 0.40 * edge)
			+ vec3(1.0, 0.86, 0.47) * (gloss * gleam + edge * band * 0.24);
}
