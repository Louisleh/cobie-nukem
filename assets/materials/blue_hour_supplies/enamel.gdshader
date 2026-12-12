shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

// The glTF stores linear face-corner colours. Compatibility shades in sRGB.
varying vec3 dye;
varying float grain_axis;

void vertex() {
	dye = COLOR.rgb;
	if (OUTPUT_IS_SRGB) {
		dye = mix(12.92 * dye, 1.055 * pow(dye, vec3(1.0 / 2.4)) - 0.055,
				step(vec3(0.0031308), dye));
	}
	float height = clamp(0.5 + 1.5 * VERTEX.y - 0.2 * VERTEX.x, 0.0, 1.0);
	dye *= mix(vec3(0.96, 0.86, 0.92), vec3(1.04, 1.06, 1.04), height);
	grain_axis = dot(VERTEX.xy, vec2(0.96, -0.34));
}

void fragment() {
	// UV is a pair of material values, so leather, frosting and brass can all
	// live on the same opaque surface. The bevels receive real scene light.
	float polish = UV.x;
	float luminosity = UV.y;
	vec3 n = normalize(NORMAL);
	float edge = 1.0 - clamp(dot(n, VIEW), 0.0, 1.0);
	float sky = clamp(n.y * 0.5 + 0.5, 0.0, 1.0);
	vec3 rim = mix(vec3(0.04, 0.19, 0.24), vec3(0.31, 0.67, 0.66), sky);
	rim *= edge * edge * edge * (0.25 + 0.48 * polish);

	// A broad, slanted reflection travels over the polished inlays only as
	// the model or camera turns. There is no autonomous animation clock.
	float offset = grain_axis + 0.60 * n.x + 0.28 * VIEW.x + 0.09;
	float streak = 1.0 - smoothstep(0.018, 0.090, abs(offset));
	float glint = 1.0 - smoothstep(0.012, 0.039, abs(offset + 0.078));
	float foil = smoothstep(0.46, 0.80, polish) * luminosity;
	rim += vec3(0.28, 0.26, 0.21) * (streak + 0.67 * glint) * foil;

	ALBEDO = dye * 0.36;
	ROUGHNESS = mix(0.92, 0.31, polish);
	METALLIC = 0.32 * polish * polish;
	SPECULAR = 0.21 + 0.19 * polish;
	EMISSION = dye * (0.47 + 0.42 * luminosity + 0.14 * sky) + rim;
}
