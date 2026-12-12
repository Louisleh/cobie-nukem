shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

// One opaque draw for unlike materials within each local batch. Finish index
// arrives via UV2.x. UV2.y is the cloth weight, zero at the bolted edge.
uniform sampler2D relief : repeat_disable, filter_linear_mipmap;
uniform sampler2D clubs : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform float seconds = 0.0;
uniform float impounded = 0.0;
uniform float notice = 0.0;
varying flat float plate;
varying vec3 ink;
varying vec3 world;

void vertex() {
	plate = floor(UV2.x + 0.5);
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Embedded glTF pigments are linear. Use the Compatibility output space.
	ink = OUTPUT_IS_SRGB ? sqrt(max(COLOR.rgb, vec3(0.0))) : COLOR.rgb;
	float flex = UV2.y;
	if (flex > 0.001) {
		float t = seconds * 2.34 + world.x * 0.38 + world.z * 0.46;
		float wave = sin(t - flex * 3.7) * 0.74 + sin(t * 1.73 - flex * 4.1) * 0.26;
		float lift = cos(t * 0.77 - flex * 2.87);
		VERTEX += vec3(0.052 * wave, 0.085 * lift, 0.162 * wave) * flex;
	}
}

void fragment() {
	// Work in physical units. Derivatives use continuous coordinates before
	// wrapping the tile, so the mip level stays stable along the seams.
	vec2 tile = vec2(0.0);
	if (plate == 1.0 || plate == 9.0) {
		tile = vec2(0.5, 0.0); // fibrous wood and cloth
	} else if (plate == 2.0) {
		tile = vec2(0.0, 0.5); // perforated screen
	} else if (plate == 3.0) {
		tile = vec2(0.5); // burnished copper
	}
	vec2 metric = UV * (496.0 / 1024.0);
	vec4 metal = textureGrad(relief, tile + (8.0 + fract(UV) * 496.0) / 1024.0,
			dFdx(metric), dFdy(metric));
	vec2 slopes = (metal.rg - 0.5) * (plate == 2.0 ? 1.46 : 0.85);
	vec3 n = normalize(NORMAL + TANGENT * slopes.x - BINORMAL * slopes.y);
	vec3 reflection = mat3(INV_VIEW_MATRIX) * reflect(-VIEW, n);
	float side = 1.0 - max(dot(n, VIEW), 0.0);
	float grazing = side * side * side;
	float sky = smoothstep(-0.19, 0.37, reflection.y);
	float highlight = max(0.0, 1.0 - abs(reflection.y - 0.31) * 3.83);
	float toe = smoothstep(-0.16, 0.77, world.y);
	float iron = (plate == 3.0 ? 0.66 : (plate == 0.0 || plate == 2.0 ? 0.36 : 0.085));
	vec3 tone = ink * (0.42 + 0.99 * metal.b) * (0.58 + 0.42 * toe);
	vec3 response = mix(vec3(0.055, 0.065, 0.085), vec3(0.25, 0.37, 0.44), sky);
	vec3 fill = tone * (0.29 + iron * 0.21) + response * iron * (0.11 + 0.35 * grazing);
	float rough = clamp(metal.a, 0.24, 0.84);
	if (plate == 3.0) {
		fill += tone * (0.07 + 0.36 * highlight * highlight);
	} else if (plate == 5.0) {
		// Window glass. A muted sky strip and reflected edges, no screen read.
		fill = response * (0.53 + grazing * 0.61) + tone * highlight * 0.34;
		rough = 0.19;
	} else if (plate == 6.0 || plate == 7.0 || plate == 11.0) {
		fill = mix(ink, tone, 0.17) * (plate == 7.0 ? 1.12 : 0.82);
		tone *= 0.24;
		if (plate == 11.0) {
			float edge = smoothstep(0.26, 0.50, distance(UV, vec2(0.5)));
			fill *= vec3(1.08, 1.035, 0.99) - edge * vec3(0.28, 0.39, 0.42);
		}
	} else if (plate == 13.0) {
		vec2 crossing = vec2(world.z + world.y, world.z - world.y) * 5.4;
		vec2 edge = abs(fract(crossing) - 0.5);
		vec2 pixel = max(fwidth(crossing), vec2(0.015));
		vec2 wire = 1.0 - smoothstep(vec2(0.018), vec2(0.027) + pixel, edge);
		float mesh = max(wire.x, wire.y) * (1.0 - smoothstep(0.21, 0.62, max(pixel.x, pixel.y)));
		tone += vec3(0.11, 0.16, 0.15) * mesh;
		fill += vec3(0.038, 0.07, 0.08) * mesh;
	} else if (plate == 12.0) {
		// Nine hinged slats turn over in a short cascade. The two faces occupy
		// slots four and fourteen on the signwriter's sheet.
		vec2 before = UV;
		vec2 after = UV + vec2(0.0, 0.625);
		float leaf = floor((before.y - 0.25) * 72.0);
		float turn = smoothstep(0.0, 1.0, impounded * 2.0 - leaf * 0.125);
		float shade = abs(2.0 * turn - 1.0);
		vec3 legend = mix(texture(clubs, before).rgb, texture(clubs, after).rgb, turn);
		fill = legend * (0.33 + shade * 0.5) + vec3(1.0, 0.53, 0.12) * notice * 0.26;
		tone = legend * shade * 0.4;
	} else if (plate == 8.0) {
		vec3 enamel = texture(clubs, UV).rgb * ink;
		tone = enamel * (0.79 + 0.32 * metal.b);
		fill = tone * 0.51;
	} else if (plate == 9.0) {
		fill = tone * 0.43;
		rough = 0.82;
	} else if (plate == 10.0) {
		// Analogue chart recorder. The pen falls back under spring tension.
		vec2 xy = UV * vec2(3.0, 1.0);
		float cycle = fract(xy.x - seconds * 0.24);
		float y = 0.54 + 0.11 * sin(6.283 * cycle);
		y -= 0.38 * smoothstep(0.25, 0.32, cycle) * (1.0 - smoothstep(0.32, 0.39, cycle));
		y += 0.27 * smoothstep(0.32, 0.42, cycle) * (1.0 - smoothstep(0.42, 0.50, cycle));
		float width = 0.01 + min(fwidth(xy.y), 0.14);
		float pen = 1.0 - smoothstep(0.008, width + 0.026, abs(xy.y-y));
		vec2 cell = abs(fract(xy * 6.0) - 0.5);
		float lines = step(0.46, max(cell.x, cell.y));
		fill = tone * (0.65 + lines * 0.25) + vec3(0.53, 1.0, 0.79) * pen;
		tone *= 0.16;
	}
	NORMAL = n;
	ROUGHNESS = rough;
	METALLIC = iron;
	SPECULAR = 0.29;
	ALBEDO = tone * 0.86;
	EMISSION = fill;
}
