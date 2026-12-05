// Winter night sky: deep blue overhead, a pale glow along the horizon, twinkling stars
// and a hazy moon. The moon direction is a uniform so each scene can frame it.
shader_type sky;

uniform vec3 top_color : source_color = vec3(0.012, 0.02, 0.07);
uniform vec3 horizon_color : source_color = vec3(0.16, 0.22, 0.42);
uniform vec3 ground_color : source_color = vec3(0.05, 0.07, 0.15);
uniform vec3 moon_dir = vec3(-0.45, 0.32, -0.83);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void sky() {
	vec3 d = EYEDIR;
	float y = d.y;
	vec3 c = mix(horizon_color, top_color, smoothstep(0.0, 0.55, y));
	c = mix(c, ground_color, smoothstep(0.0, -0.15, y));
	// stars on a lat-long grid, fading out toward the hazy horizon
	vec2 uv = vec2(atan(d.x, d.z), asin(clamp(y, -1.0, 1.0))) * 70.0;
	vec2 cell = floor(uv);
	float h = hash(cell);
	float star = step(0.986, h) * smoothstep(0.42, 0.0, length(fract(uv) - 0.5));
	star *= smoothstep(0.04, 0.35, y) * (0.55 + 0.45 * sin(TIME * (1.5 + h * 3.0) + h * 60.0));
	c += star * vec3(0.85, 0.9, 1.0) * 1.6;
	// moon: a bright disc inside a soft halo
	float m = dot(d, normalize(moon_dir));
	c += vec3(1.0, 0.97, 0.9) * smoothstep(0.9993, 0.9996, m) * 3.0;
	c += vec3(0.5, 0.6, 0.9) * pow(max(m, 0.0), 180.0) * 0.6;
	c += vec3(0.3, 0.4, 0.7) * pow(max(m, 0.0), 12.0) * 0.12;
	COLOR = c;
}
