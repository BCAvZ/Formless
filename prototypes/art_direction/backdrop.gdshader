// Neutral dusk backdrop for the character mock-ups.
shader_type canvas_item;
void fragment() {
	vec2 uv = UV;
	vec3 top = vec3(0.11, 0.09, 0.19);
	vec3 bot = vec3(0.27, 0.22, 0.38);
	vec3 c = mix(top, bot, smoothstep(0.3, 0.505, uv.y));
	c = mix(c, vec3(0.14, 0.12, 0.2), smoothstep(0.505, 0.51, uv.y));
	c += (fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453) - 0.5) / 255.0; // dither: hides banding
	COLOR = vec4(pow(c, vec3(2.2)), 1.0);
}
