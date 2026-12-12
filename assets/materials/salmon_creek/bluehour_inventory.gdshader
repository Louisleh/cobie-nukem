shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

// Steady ink and lamp colours. Moving pieces live inside the model's
// authored cube. A single surface can carry all the mechanism's pivots.
uniform sampler2D labels : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : repeat_disable, filter_linear_mipmap;
uniform bool still = false;
varying flat float stock;
varying vec3 paint;
varying float height;

mat2 turn(float a) {
	float c = cos(a);
	float s = sin(a);
	return mat2(vec2(c, s), vec2(-s, c));
}

void vertex() {
	stock = floor(UV2.x + 0.5);
	paint = OUTPUT_IS_SRGB ? sqrt(max(COLOR.rgb, vec3(0.0))) : COLOR.rgb;
	height = VERTEX.y;
	int pivot = int(UV2.y + 0.5);
	if (!still && pivot != 0) {
		float t = TIME + dot(MODEL_MATRIX[3].xz, vec2(0.51, 0.248));
		if (pivot == 2 || pivot == 7) {
			// The clockwork pigeon looks down the path and back. On the
			// sprinkler the same axis drives a stream below the grating.
			vec2 hub = pivot == 2 ? vec2(-0.19, 0.082) : vec2(0.0);
			float a = pivot == 2 ? 0.42 * sin(t * 1.74 + 0.51 * sin(t * 2.83)) : t * 0.83;
			mat2 swing = turn(a);
			VERTEX.xz = hub + swing * (VERTEX.xz - hub);
			NORMAL.xz = swing * NORMAL.xz;
			TANGENT.xz = swing * TANGENT.xz;
			BINORMAL.xz = swing * BINORMAL.xz;
			if (pivot == 2) {
				VERTEX.y += 0.009 * sin(t * 3.46);
			}
		} else if (pivot == 4 || pivot == 5) {
			// Lift the tennis balls and the bubbles by a few millimetres.
			VERTEX.y += 0.008 * sin(t * 2.43 + float(pivot) * 2.71);
		} else {
			float hub = 0.279;
			float angle = 0.21 * sin(t * 2.55);
			if (pivot == 3) {
				hub = 0.186;
				angle = 0.71 + 0.25 * sin(t * 1.35) + 0.026 * sin(t * 7.12);
			} else if (pivot == 6) {
				hub = -0.0485;
				angle = 0.11 * sin(t * 1.63);
			}
			mat2 twist = turn(angle);
			VERTEX.xy = vec2(0.0, hub) + twist * (VERTEX.xy - vec2(0.0, hub));
			NORMAL.xy = twist * NORMAL.xy;
			TANGENT.xy = twist * TANGENT.xy;
			BINORMAL.xy = twist * BINORMAL.xy;
		}
	}
}

void fragment() {
	// The park's existing finish tiles, here at the scale of a small prop.
	vec2 quadrant = vec2(0.0);
	if (stock == 1.0) {
		quadrant.x = 0.5;
	} else if (stock == 2.0) {
		quadrant.y = 0.5;
	} else if (stock == 3.0) {
		quadrant = vec2(0.5);
	}
	vec2 cells = UV * 2.0;
	vec2 metric = cells * (496.0 / 1024.0);
	vec4 grain = textureGrad(relief, quadrant + (8.0 + fract(cells) * 496.0) / 1024.0,
			dFdx(metric), dFdy(metric));
	vec2 slope = (grain.rg - 0.5) * (stock == 2.0 ? 1.21 : 0.64);
	vec3 surface = normalize(NORMAL + TANGENT * slope.x - BINORMAL * slope.y);
	vec3 reflected = mat3(INV_VIEW_MATRIX) * reflect(-VIEW, surface);
	float rim = 1.0 - clamp(dot(VIEW, surface), 0.0, 1.0);
	float sky = smoothstep(-0.05, 0.48, reflected.y);
	float strip = max(0.0, 1.0 - abs(reflected.y - 0.36) * 4.25);
	float metal = stock == 3.0 ? 0.72 : (stock == 0.0 || stock == 2.0 ? 0.24 : 0.095);
	float occlusion = 0.53 + 0.47 * smoothstep(-0.545, -0.166, height);
	vec3 color = paint * (0.57 + 0.84 * grain.b);
	vec3 fill = color * (0.34 + metal * 0.19);
	vec3 gleam = mix(vec3(0.08, 0.09, 0.125), vec3(0.43, 0.55, 0.61), sky);
	fill += gleam * (strip * strip + rim * rim * rim) * (0.132 + metal * 0.52);
	if (stock == 8.0) {
		color = texture(labels, UV).rgb * (0.79 + 0.43 * grain.b);
		fill = color * 0.59;
	} else if (stock == 6.0 || stock == 7.0) {
		fill = paint * (stock == 6.0 ? 0.83 : 1.05);
		color *= 0.28;
	}
	NORMAL = surface;
	ALBEDO = color * occlusion * 0.87;
	EMISSION = fill * occlusion;
	METALLIC = metal;
	ROUGHNESS = clamp(grain.a * 0.9, 0.22, 0.77);
	SPECULAR = 0.29;
}
