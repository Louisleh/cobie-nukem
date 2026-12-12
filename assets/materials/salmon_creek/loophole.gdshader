shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D plaque : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D stipple : filter_linear_mipmap, repeat_enable;
uniform float open = 0.;
uniform float damage = 0.;

void vertex() {
	// UV2 is the centre of a fragment in metres. All vertices in that
	// fragment follow the same ballistic arc, including the brass edges.
	vec2 pivot = UV2;
	float phase = fract(dot(pivot, vec2(47.81, 36.13)));
	float travel = max(open - .056 * length(pivot), 0.);
	float angle = travel * (phase - .5) * 11.;
	vec3 offset = VERTEX - vec3(pivot, 0.);
	float co = cos(angle);
	float si = sin(angle);
	offset.xz = mat2(vec2(co, si), vec2(-si, co)) * offset.xz;
	offset.xy = mat2(vec2(co, -si), vec2(si, co)) * offset.xy;
	vec3 arc = vec3(pivot.x * 1.61, 1.75 + pivot.y * 1.24, -2.7 + phase * 2.55);
	arc.y -= 8.8 * travel;
	VERTEX = vec3(pivot, 0.) + offset * (1. - smoothstep(.5, .79, travel)) + arc * travel;
}

void fragment() {
	vec3 base = texture(plaque, UV).rgb;
	vec3 decal = texture(stipple, UV * vec2(2.8, 2.1)).rgb;
	float brushed = .81 + .44 * decal.r;
	float stripe = sin(9. * (UV.x + .6 * UV.y) + 1.7 * VIEW.x + .35 * decal.g);
	float satin = pow(.5 * stripe + .5, 7.) * (.29 + 1.37 * base.r);
	float bevel = smoothstep(.38, .82, COLOR.r);
	float crack = smoothstep(.72 - .27 * damage, .94, COLOR.r);
	float flare = max(0., 1. - 9. * abs(open - .085)) * step(.0001, open);
	vec3 face = base * brushed + satin * vec3(.29, .3, .25);
	face = mix(face, vec3(.017, .047, .069), COLOR.b);
	face *= 1. - .8 * bevel;
	vec3 leak = vec3(1., .59, .18) * (1.14 + .48 * damage + .33 * flare);
	ALBEDO = mix(face, leak, crack) + vec3(.38, .21, .07) * flare;
}
