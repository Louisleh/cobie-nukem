shader_type sky;
render_mode disable_fog;

// The painted sky spans a half turn. Roll it over the two distant meridians
// away from the main axis. The opposite valley sits under a cooler cloud bank.
// Intentionally static so reflections only need one radiance update.
uniform sampler2D mountains : source_color, filter_linear_mipmap, repeat_disable;
void sky() {
	vec2 view = normalize(EYEDIR.xz + vec2(0.000001));
	float y = asin(clamp(EYEDIR.y, -1.0, 1.0));
	float east = dot(view, vec2(0.969, -0.247));
	float south = dot(view, vec2(0.247, 0.969));
	float u = 0.5 + 0.32 * asin(clamp(east, -0.997, 0.997));
	float v = clamp(1.03 - y * 0.83, 0.001, 0.999);
	vec3 plate = textureLod(mountains, vec2(u, v), 0.0).rgb;
	vec3 south_color = plate * vec3(0.45, 0.6, 0.86) + vec3(0.03,0.036,0.06);
	plate = mix(plate, south_color, smoothstep(-0.1,0.64,south));
	vec3 top = vec3(0.049,0.107,0.27);
	COLOR = mix(plate * vec3(0.96, 0.98, 1.0), top, smoothstep(1.03, 1.52, y));
	if (AT_CUBEMAP_PASS) {
		// A cool stadium bounce in the lower hemisphere. Keep sunset specular
		// localized so the lab and tunnel never reflect a second outdoor sky.
		COLOR = mix(vec3(0.17,0.27,0.36), COLOR, 0.32 + 0.23 * smoothstep(0.2,0.8, y));
	}
}
