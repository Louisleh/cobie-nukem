shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D waves : filter_linear_mipmap, repeat_enable;
uniform float coast = 0.0;
uniform float speed = 1.0;
varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}
void fragment() {
	vec2 q = place.xz;
	float t = TIME * 0.024 * speed;
	vec3 ray = normalize(place - CAMERA_POSITION_WORLD);
	float a = texture(waves,q*vec2(0.027,0.112)+vec2(t,0.2*t)).b;
	float b = texture(waves,q.yx*vec2(0.05,0.014)+vec2(-t,0.23*t)).b;
	float foam = smoothstep(0.74,0.91,0.72*a+0.28*b);
	vec3 deep = mix(vec3(0.032,0.164,0.221),vec3(0.035,0.376,0.412),coast);
	vec3 haze = mix(vec3(0.36,0.48,0.61),vec3(0.56,0.74,0.81),coast);
	float horizon = pow(1.0-abs(ray.y),8.0);
	float glint = pow(max(0.0,dot(ray,normalize(vec3(0.64,-0.105,-0.71)))),24.0);
	vec3 water = mix(deep,haze,clamp(0.26*horizon+0.87*(a+b-1.04),0.0,1.0));
	ALBEDO = water + vec3(0.28,0.38,0.38)*foam + vec3(0.95,0.67,0.33)*glint*foam;
}
