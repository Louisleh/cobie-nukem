shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

uniform sampler2D powder : repeat_enable, filter_linear_mipmap;
uniform bool powered = false;
uniform bool lodge_colours = false;

varying vec3 dye;
varying vec3 local_position;

void vertex() {
	local_position = VERTEX;
	dye = COLOR.rgb;
	if (OUTPUT_IS_SRGB) {
		dye = mix(12.92 * dye, 1.055 * pow(dye, vec3(1.0 / 2.4)) - 0.055,
				step(vec3(0.0031308), dye));
	}
	// The second snowman wears the lodge colours. Only wool changes hue.
	if (lodge_colours && UV.x > 0.10 && UV.x < 0.13) {
		if (dye.r > dye.b * 1.36 && dye.g < dye.r * 0.68) {
			dye = dye.r * vec3(0.12, 0.73, 0.72);
		} else if (dye.b > dye.r * 1.3) {
			dye = vec3(dye.b, dye.r * 0.67, 0.19 + dye.g * 0.45);
		}
	}
}

void fragment() {
	float finish = UV.x;
	float glow = UV.y;
	vec3 base = dye;
	vec3 n = normalize(NORMAL);
	float edge = 1.0 - clamp(dot(n, VIEW), 0.0, 1.0);
	float sky = clamp(0.5 + 0.5 * n.y, 0.0, 1.0);
	float scatter = 0.13 + glow * 0.42;
	float gloss = smoothstep(0.32, 0.84, finish);
	vec3 glint = vec3(0.16, 0.37, 0.46) * edge * edge * edge * (0.26 + 0.60 * gloss);

	if (finish < 0.04) {
		// Snow in deep shade keeps a cool bounce along its lower rim.
		vec2 slope = vec2(local_position.x + local_position.z * 0.81,
				local_position.y - local_position.z * 0.19 + local_position.x * 0.22);
		vec3 powder_grain = texture(powder, slope * 0.42).rgb;
		base *= vec3(0.93, 0.975, 1.0) + 1.1 * (powder_grain - vec3(0.94, 0.963, 0.97));
		scatter = 0.12 + 0.12 * glow;
		glint += vec3(0.026, 0.049, 0.077) * (1.0 - sky);
	} else if (finish > 0.10 && finish < 0.13) {
		// A tiny chevron weave, stopped before the stitches become subpixel.
		vec2 yarn = vec2(local_position.x + 0.36 * local_position.z, local_position.y) * vec2(74.0, 60.0);
		float scale = max(fwidth(yarn.x), fwidth(yarn.y));
		float knot = abs(fract(yarn.y + abs(fract(yarn.x) - 0.5)) - 0.5);
		base *= 1.0 + (knot - 0.25) * 0.38 * (1.0 - smoothstep(0.23, 0.63, scale));
	} else if (finish > 0.96) {
		base = powered ? vec3(0.19, 0.91, 0.71) : vec3(1.0, 0.57, 0.12);
		scatter = 0.86;
	}

	ROUGHNESS = 0.91 - 0.57 * gloss;
	METALLIC = 0.31 * gloss;
	SPECULAR = 0.13 + 0.26 * gloss;
	ALBEDO = base * 0.73;
	EMISSION = base * scatter + glint;
}
