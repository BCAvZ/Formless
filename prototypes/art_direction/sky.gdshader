// Joy sky: warm gradient, a soft sun that feeds the bloom, slow wispy clouds.
shader_type canvas_item;
uniform vec3 top_col = vec3(0.96, 0.66, 0.50);
uniform vec3 mid_col = vec3(1.0, 0.80, 0.58);
uniform vec3 horizon_col = vec3(1.0, 0.90, 0.70);
uniform vec2 sun_uv = vec2(0.72, 0.28);
uniform float aspect = 1.777;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) { float v = 0.0, a = 0.5; for (int i = 0; i < 5; i++) { v += a * vnoise(p); p *= 2.0; a *= 0.5; } return v; }

void fragment() {
	vec2 uv = UV;
	vec3 c = mix(top_col, mid_col, smoothstep(0.0, 0.5, uv.y));
	c = mix(c, horizon_col, smoothstep(0.45, 0.8, uv.y));
	vec2 d = (uv - sun_uv) * vec2(aspect, 1.0);
	float r = length(d);
	c += vec3(1.0, 0.85, 0.6) * (exp(-r * 4.0) * 0.5);
	c = mix(c, vec3(1.6, 1.45, 1.2), smoothstep(0.065, 0.055, r)); // HDR sun disc
	float cl = fbm(vec2(uv.x * 3.0 + TIME * 0.01, uv.y * 9.0));
	cl = smoothstep(0.55, 0.8, cl) * smoothstep(0.65, 0.15, uv.y);
	c = mix(c, vec3(1.0, 0.97, 0.92), cl * 0.55);
	c += (hash(FRAGCOORD.xy) - 0.5) / 255.0;
	COLOR = vec4(pow(c, vec3(2.2)), 1.0);
}
