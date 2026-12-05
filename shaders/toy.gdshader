// Lacquered toy paint for the characters: painted wood and enamel that catch the night.
// The scene has no reflection probes (too costly on the web), so the gloss reflects a cheap
// analytic environment instead: dark sky overhead, pale horizon, bright snow below. Fresnel
// keeps it to the edges on paint; metals (gold trim) reflect it everywhere, tinted.
shader_type spatial;
render_mode cull_back;

uniform vec3 albedo : source_color = vec3(1.0);
uniform float roughness : hint_range(0.0, 1.0) = 0.35;
uniform float metallic : hint_range(0.0, 1.0) = 0.0;
uniform float emission = 0.0;
uniform float lacquer = 1.0;
uniform vec3 sky_top : source_color = vec3(0.05, 0.07, 0.18);
uniform vec3 sky_horizon : source_color = vec3(0.42, 0.5, 0.78);
uniform vec3 snow_below : source_color = vec3(0.62, 0.68, 0.86);

void fragment() {
	ALBEDO = albedo;
	ROUGHNESS = roughness;
	METALLIC = metallic;
	SPECULAR = 0.6;
	RIM = 0.6;
	RIM_TINT = 0.3;

	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 r = reflect(-v, n);
	// rougher paint sees a blurrier world: pull the reflection toward the horizon tone
	float blur = roughness * roughness;
	vec3 env = r.y > 0.0
			? mix(sky_horizon, sky_top, smoothstep(0.0, mix(0.5, 1.6, blur), r.y))
			: mix(sky_horizon, snow_below, smoothstep(0.0, mix(0.2, 1.0, blur), -r.y));
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fresnel = 0.04 + 0.96 * pow(1.0 - ndv, 5.0);
	float gloss = (1.0 - roughness);
	vec3 refl = env * mix(vec3(fresnel), albedo, metallic) * gloss * gloss * lacquer;
	EMISSION = refl + albedo * emission;
}
