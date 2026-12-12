shader_type spatial;
render_mode unshaded, fog_disabled;
uniform sampler2D world : source_color, repeat_enable, filter_linear_mipmap;
varying vec3 globe;

void vertex() {
	globe = normalize(VERTEX);
}

vec2 map(vec3 normal) {
	vec3 p = normalize(normal);
	// Pacific Northwest facing the landing field. The cloud layer is
	// projected from a second radius to give it parallax at the terminator.
	p.xz = mat2(vec2(.907,-.421),vec2(.421,.907))*p.xz;
	p.yz = mat2(vec2(.648,-.762),vec2(.762,.648))*p.yz;
	return vec2(atan(p.x+.000001,p.z)/TAU+.426, .5-asin(clamp(p.y,-1.,1.))/PI);
}

void fragment() {
	vec3 p = normalize(globe);
	vec3 sun = normalize(vec3(-.91,.43,.138));
	float facing = clamp(dot(VIEW, NORMAL),0.,1.);
	float altitude = dot(sun,p);
	float light = smoothstep(-.14,.48,altitude);
	float terminator = smoothstep(-.25,.08,altitude);
	vec4 earth = texture(world,map(p));
	vec2 uv = map(p - vec3(-.37,-.31,.85)*.024);
	float weather = texture(world,uv).a;
	float shadow = texture(world,uv + vec2(-.0018,-.0023)).a;
	float clouds = smoothstep(.04,.94,weather);
	vec3 ocean = earth.rgb * (1.0 - shadow*.48);
	vec3 cumulus = mix(vec3(.37,.60,.82),vec3(1.,.99,.95),clouds);
	vec3 surface = mix(ocean,cumulus,clouds*.95);
	float rim = pow(1.-facing,2.7);
	float haze = (.10+.89*terminator)*pow(1.005-facing,1.47);
	vec3 air = vec3(.083,.29,.84) * (.21+light*.83) + vec3(.13,.59,.97)*haze;
	vec3 color = surface * (.065 + 1.005*light) + air*(.36+.38*light);
	color += vec3(.39,.69,.96)*rim*(.22+terminator*1.35);
	color += vec3(.90,.50,.27)*(.14*exp(-abs(altitude)*13.))*clouds;
	ALBEDO = color;
}
