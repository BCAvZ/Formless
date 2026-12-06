// Full-screen finish: colour grade, soft vignette, gentle film grain and a
// touch of lens fringing at the edges. Small, cheap, and does a lot of mood.
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform vec3 lift = vec3(0.02, 0.0, 0.04);   // tint in the shadows
uniform vec3 gain = vec3(1.0, 0.98, 0.95);   // tint in the highlights
uniform float vignette = 0.35;
uniform float grain = 0.035;
uniform float fringe = 0.0015;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 dc = uv - 0.5;
	float r2 = dot(dc, dc);
	vec3 c;
	c.r = texture(screen, uv + dc * fringe * r2 * 8.0).r;
	c.g = texture(screen, uv).g;
	c.b = texture(screen, uv - dc * fringe * r2 * 8.0).b;
	c = c * gain + lift * (1.0 - c);
	c *= 1.0 - vignette * smoothstep(0.1, 0.55, r2 * 1.6);
	c += (hash(uv * 1000.0 + fract(TIME) * 37.0) - 0.5) * grain;
	COLOR = vec4(c, 1.0);
}
