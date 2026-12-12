shader_type sky;
render_mode disable_fog;

uniform sampler2D galaxy : source_color, filter_linear_mipmap, repeat_disable;
void sky() {
	vec3 p = EYEDIR * 128.;
	vec3 cell = floor(p);
	vec3 q = fract(cell * vec3(.1031, .11369, .13787));
	q += dot(q, q.yzx + 19.19);
	float star = fract((q.x + q.y) * q.z);
	float footprint = length(fract(p) - vec3(.5));
	float point = smoothstep(.952,1.,star) * (1. - smoothstep(.066,.21,footprint));
	float az = atan(EYEDIR.x+0.000001,-EYEDIR.z);
	float y = asin(clamp(EYEDIR.y,-1.,1.));
	vec2 uv = vec2(0.427+az*0.312,0.925-y*0.959);
	float bounds = smoothstep(0.0,0.17,uv.x) * (1.0 - smoothstep(0.88,1.0,uv.x));
	bounds *= smoothstep(0.,.26,uv.y) * (1.0 - smoothstep(.82,1.0,uv.y));
	vec3 ink = textureLod(galaxy,uv,0.).rgb;
	vec3 base = mix(vec3(.048,.067,.104), vec3(.006,.009,.025), smoothstep(-.04,.38,y));
	float limb = max(0.0,dot(EYEDIR,normalize(vec3(0.431,0.441,-1.0))));
	vec3 halo = vec3(.09,.42,1.) * pow(limb,63.0);
	COLOR = base + ink*bounds*.94 + point*vec3(.72,.86,.98) + halo;
}
