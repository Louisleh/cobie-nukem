shader_type spatial;
render_mode diffuse_lambert;
// Coordinates stay on the rolling door as it moves. Use filtered dark reveals
// instead of additional slats, shadow casters or geometry in the doorway.
varying vec2 panel;
void vertex() {
	panel = VERTEX.xy;
}
void fragment() {
	float x = abs(panel.x);
	float slat = (panel.y + 2.0) * 4.0;
	float aa = max(fwidth(slat), 0.015);
	float rib = smoothstep(0.025 - aa, 0.025 + aa, abs(fract(slat + 0.5) - 0.5));
	float edge = 1.0 - smoothstep(3.35, 3.96, x);
	float light = (0.54 + 0.46 * smoothstep(-1.75, 1.85, panel.y)) * (0.52 + 0.48 * edge);
	vec3 paint = vec3(0.28, 0.415, 0.403) * (0.55 + 0.45 * rib);
	float kick = 1.0 - smoothstep(-1.72, -1.68, panel.y);
	float bands = step(0.45, fract(x * 1.2 - panel.y));
	paint = mix(paint, mix(vec3(0.04),vec3(0.83, 0.50, 0.15), bands), kick);
	ALBEDO = paint;
	METALLIC = 0.21;
	ROUGHNESS = 0.61;
	EMISSION = paint * light * 0.30 + vec3(0.48, 0.19, 0.045) * (1.0 - edge) * 0.58;
}
