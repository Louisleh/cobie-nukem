shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

// Shared vertex paint for the Summit Lift hall. Colours come from the
// editable shop palette. The second UV channel value is the baked bounce.
uniform bool powered = false;
varying vec3 dye;
varying vec3 deck;

void vertex() {
	deck = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	dye = COLOR.rgb;
	if (OUTPUT_IS_SRGB) {
		dye = mix(12.92 * dye, 1.055 * pow(dye, vec3(1.0 / 2.4)) - 0.055,
				step(vec3(0.0031308), dye));
	}
}

void fragment() {
	float finish = UV.x;
	float bounce = UV.y;
	vec3 base = dye;
	float polish = smoothstep(0.21, 0.86, finish);
	float across = abs(deck.x);
	float crown = smoothstep(3.5, 7.75, deck.y);
	float centre = 1.0 - smoothstep(1.5, 5.6, across);
	// Cool reflected clerestory light and a warm work strip run down the truss.
	float pool = 0.5 + 0.5 * cos(deck.z * 0.78539816);
	float bay = 0.5 - 0.5 * cos((deck.z + 116.0) * 1.04719755);
	vec3 strip = vec3(1.0, 0.55, 0.19) * (0.31 + 0.36 * pool) * centre;
	vec3 side = vec3(0.15, 0.62, 0.94) * (0.23 + 0.38 * bay) * (1.0 - centre);
	vec3 fill = mix(vec3(0.51, 0.66, 0.87), vec3(0.91, 0.66, 0.42), crown);
	if (finish < 0.095) {
		// Subtle long grain in the sawn cedar boards. No grain in distant views.
		float x = deck.x + deck.y * 0.32;
		float rings = sin(x * 84.0 + 4.9 * sin(x * 12.0 + deck.z * 0.63));
		base *= 1.0 + 0.035 * rings * (1.0 - smoothstep(0.01, 0.056, fwidth(x)));
	}
	vec3 scatter = base * (0.12 + bounce * 0.77) * (fill + strip + side);
	if (finish > 0.90) {
		// A change in colour indicates accepted power. The housings remain
		// illuminated with reduced motion enabled, even when the pulleys stop.
		if (finish > 0.96) {
			base = powered ? vec3(0.27, 1.0, 0.82) : vec3(1.0, 0.56, 0.12);
		}
		scatter = base * (0.38 + bounce * 0.69);
		polish = 0.1;
		base *= 0.23;
	}
	ROUGHNESS = 0.87 - 0.49 * polish;
	SPECULAR = 0.15 + 0.21 * polish;
	METALLIC = 0.23 * polish;
	ALBEDO = base * 0.76;
	EMISSION = scatter;
}
