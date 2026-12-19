shader_type canvas_item;

uniform float fog_density : hint_range(0.0, 1.0) = 0.65;
uniform float wind_scroll = 0.0;
uniform vec4 haze_color : source_color = vec4(0.38, 0.46, 0.54, 1.0);
uniform float drowsiness : hint_range(0.0, 1.0) = 0.0;
uniform float dream_amount : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash(i + vec2(0.0, 0.0)), hash(i + vec2(1.0, 0.0)), u.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise(p);
		p *= 2.02;
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 mist_uv = UV * vec2(3.5, 1.8) + vec2(wind_scroll * 0.15, 0.0);
	float mist_pattern = fbm(mist_uv);
	
	float vertical_mask = smoothstep(0.15, 0.75, UV.y);
	float rolling_mist = mist_pattern * vertical_mask * fog_density * 0.18;
	
	vec2 centered = UV * 2.0 - 1.0;
	float edge_dist = max(abs(centered.x) * 0.92, abs(centered.y));
	float condensation = smoothstep(0.72, 1.02, edge_dist) * 0.45;
	
	float reflection = smoothstep(0.03, 0.0, abs((UV.x * 0.65 + UV.y * 0.35) - 0.52)) * 0.025;
	
	float lid_close = smoothstep(0.35, 1.0, abs(centered.y) * 1.15) * drowsiness * 0.82;
	vec3 final_rgb = mix(haze_color.rgb + vec3(reflection), vec3(0.02, 0.03, 0.05), lid_close);
	float final_alpha = clamp(rolling_mist + condensation + reflection + lid_close, 0.0, 0.88);
	float dream_edge =  smoothstep(0.25, 1.05, length(centered * vec2(0.75, 1.05))) * dream_amount;
	float dream_pulse = 0.92 + 0.08 * sin(TIME * 1.6);
	final_rgb = mix(final_rgb, vec3(0.10, 0.06, 0.22), dream_amount * 0.48 * dream_pulse);
	final_alpha = clamp(final_alpha + dream_edge * 0.30 + dream_amount * 0.14, 0.0, 0.88);
	
	COLOR = vec4(final_rgb, final_alpha);
}