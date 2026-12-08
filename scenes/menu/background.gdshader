shader_type canvas_item;

uniform vec4 base_color : source_color = vec4(0.02, 0.015, 0.02, 1.0);
uniform vec4 flame_dark : source_color = vec4(0.55, 0.1, 0.02, 1.0);
uniform vec4 flame_bright : source_color = vec4(1.0, 0.7, 0.3, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise(p);
		p *= 2.0;
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 uv = UV;
	float t = TIME;

	vec2 fire_pos = vec2(0.5, 1.05);
	vec2 d = (uv - fire_pos) * vec2(1.2, 1.0);
	float dist = length(d);
	float light = 1.0 / (1.0 + dist * dist * 6.0);

	float flame = fbm(vec2(uv.x * 4.0 + sin(t * 0.8) * 0.2, uv.y * 3.0 - t * 1.6));
	float tongues = smoothstep(0.35, 0.75, flame + (1.0 - uv.y) * 0.4);
	float intensity = clamp(light * (0.55 + 0.6 * tongues) * (0.9 + 0.1 * noise(vec2(t * 5.0, 0.0))), 0.0, 1.0);

	vec3 fire = mix(flame_dark.rgb, flame_bright.rgb, smoothstep(0.2, 0.9, intensity));
	vec3 col = mix(base_color.rgb, fire, intensity);

	float slot = floor(t / 6.0);
	float since = mod(t, 6.0) - hash(vec2(slot, 9.7)) * 5.0;
	float strike = step(0.5, hash(vec2(slot, 3.1))) * step(0.0, since);
	float flash = strike * (exp(-since * 8.0) + 0.5 * exp(-abs(since - 0.2) * 25.0));
	float bolt_x = 0.15 + 0.7 * hash(vec2(slot, 5.3));
	float jag = (fbm(vec2(uv.y * 12.0, slot)) - 0.5) * 0.12;
	float bolt = strike * exp(-since * 5.0) * exp(-abs(uv.x - bolt_x - jag) * 160.0) * step(uv.y, 0.85);
	col = mix(col, col * 0.75, min(flash, 1.0));
	col += flash * vec3(0.2, 0.35, 0.6) * 0.5;
	col += bolt * vec3(0.5, 0.65, 0.9) * 0.7;

	float vignette = smoothstep(0.95, 0.35, distance(uv, vec2(0.5)));
	COLOR = vec4(col * vignette, 1.0);
}
