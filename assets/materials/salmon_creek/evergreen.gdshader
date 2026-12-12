shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_opaque;
uniform sampler2D needles : source_color, filter_linear_mipmap, repeat_disable;
uniform float snow_line = 0.0;
varying float distance_to_camera;
void vertex() {
	distance_to_camera = length((MODEL_MATRIX*vec4(VERTEX,1.0)).xyz - CAMERA_POSITION_WORLD);
}
void fragment() {
	vec4 art = texture(needles,UV);
	float sky = pow(1.0 - UV.y, 1.85);
	float ice = smoothstep(0.22, 0.34, art.g - 0.026*UV.y);
	vec3 base = art.rgb * (0.44 + sky * 0.37 + 0.11*COLOR.b);
	base += vec3(0.21,0.215,0.19) * sky * COLOR.r * ice;
	base = mix(base, vec3(0.79,0.88,0.94), ice * snow_line);
	ALBEDO = mix(base, vec3(0.23,0.34,0.40), smoothstep(0.0,95.0,distance_to_camera)*0.75);
	ALPHA = art.a;
	ALPHA_SCISSOR_THRESHOLD = 0.42;
}
