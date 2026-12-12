shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform sampler2D nap : repeat_enable, filter_linear_mipmap;
varying vec3 felt_direction;

void vertex() {
	felt_direction = NORMAL;
}

// A two-sided paw stamp in the nap. Each pair of toes shares a distance.
float paw(vec2 p, float aa) {
	p.x = abs(p.x);
	float pad = min(length(p - vec2(0.105, -0.17)) - 0.153,
			length((p - vec2(0.0, -0.079)) * vec2(0.90, 1.13)) - 0.158);
	float inside = length((p - vec2(0.123, 0.224)) * vec2(1.16, 0.91)) - 0.10;
	float outside = length((p - vec2(0.313, 0.087)) * vec2(1.12, 0.92)) - 0.088;
	return 1.0 - smoothstep(-aa, aa, min(pad, min(inside, outside)));
}

void fragment() {
	vec3 q = normalize(felt_direction);
	vec2 grain_uv = vec2(q.x * 0.46 + q.z * 0.19, q.y * 0.62 - q.z * 0.23);
	vec2 fibre = texture(nap, grain_uv).rg;
	float grain = 0.87 + 0.20 * fibre.x + 0.17 * (fibre.y - 0.5);
	float slope = q.y - 0.64 * (q.x * q.x - q.z * q.z);
	float dist = abs(slope);
	float width = clamp(0.55 * fwidth(slope), 0.008, 0.135);
	float groove = 1.0 - smoothstep(0.122 - width, 0.122 + width, dist);
	float piping = 1.0 - smoothstep(0.076 - width, 0.076 + width, dist);

	vec3 felt = mix(vec3(0.48, 0.76, 0.045), vec3(0.87, 1.0, 0.24), 0.61 + 0.39 * q.y);
	felt = mix(felt, vec3(0.24, 0.54, 0.15), 0.69 * groove);
	felt = mix(felt, vec3(1.0, 0.995, 0.88), piping);
	float size = max(fwidth(q.x), fwidth(q.y));
	float stamp = paw(q.xy - vec2(0.0, 0.18), clamp(0.52 * size, 0.005, 0.15));
	felt = mix(felt, vec3(0.035, 0.236, 0.24), stamp * (1.0 - smoothstep(0.13, 0.37, size)));
	float edge = 1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);

	ROUGHNESS = 0.94;
	ALBEDO = felt * grain * 0.49;
	EMISSION = felt * grain * (0.57 + 0.12 * q.y) + vec3(0.31, 0.35, 0.22) * edge * edge * edge;
}
