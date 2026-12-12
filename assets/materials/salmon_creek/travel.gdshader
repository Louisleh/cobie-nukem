shader_type sky;
render_mode disable_fog;

uniform sampler2D mountains : source_color, filter_linear_mipmap, repeat_disable;
uniform int region = 0;

void sky() {
	float alt = asin(clamp(EYEDIR.y,-1.0,1.0));
	vec2 v = normalize(EYEDIR.xz+vec2(0.00001));
	float yaw = region == 1 ? 0.135 : (region == 2 ? -0.12 : 0.0);
	float east = dot(v,vec2(cos(yaw),-sin(yaw)));
	float south = dot(v,vec2(sin(yaw),cos(yaw)));
	float u = 0.5 + asin(clamp(east,-0.998,0.998)) * 0.3183;
	float y = clamp((region == 1 ? 0.965 : 0.99) - alt * 0.925,0.002,0.998);
	vec2 place = vec2(u,y);
	vec3 sky_color = textureLod(mountains, place,0.0).rgb;
	// The far side is a different stretch of sky, without a duplicate sun,
	// moon or central summit. Retain the same tone across both joins.
	float back = smoothstep(0.0,0.68,south);
	if (south>0.0) {
		vec2 reverse = vec2(0.87-u*0.15,clamp(y*0.89+0.105,0.002,0.998));
		sky_color = mix(sky_color,textureLod(mountains,reverse,0.0).rgb * vec3(0.69,0.82,1.0),back);
	}
	vec3 zenith = region == 0 ? vec3(.012,.027,.071) : (region == 1 ? vec3(.012,.166,.465) : vec3(.021,.355,.525));
	vec3 fog = region == 0 ? vec3(.065,.111,.188) : (region == 1 ? vec3(.58,.715,.814) : vec3(.935,.489,.452));
	COLOR = mix(sky_color,zenith,smoothstep(.84,1.35,alt));
	COLOR = mix(fog,COLOR,smoothstep(-.051,.011,alt));
	if (AT_CUBEMAP_PASS) {
		vec3 diffuse = region == 0 ? vec3(.27,.39,.55) : (region == 1 ? vec3(.527,.654,.84) : vec3(.49,.47,.52));
		COLOR = mix(diffuse,COLOR,0.26+0.30*smoothstep(.08,.7,alt));
	}
}
