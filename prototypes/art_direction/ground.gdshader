// Walkable ground: soft warm body, a bright sunlit lip, sparkly pebbles,
// and grass tufts swaying along the top edge.
shader_type canvas_item;
uniform vec2 rect_px = vec2(2000.0, 300.0);
uniform vec3 top_col = vec3(1.0, 0.80, 0.42);
uniform vec3 body_col = vec3(0.86, 0.55, 0.22);
uniform vec3 deep_col = vec3(0.52, 0.27, 0.16);
uniform float lip_y = 14.0;   // px from the top of the rect to the walking surface

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

void fragment() {
	vec2 px = UV * rect_px;
	// grass blades poking up above the lip
	float sway = sin(TIME * 1.5 + px.x * 0.05) * 1.5;
	float blade = vnoise(vec2(px.x * 0.12 + sway * 0.1, 0.0)) * 0.6 + vnoise(vec2(px.x * 0.5, 3.0)) * 0.4;
	float grass_h = 1.5 + 6.0 * smoothstep(0.35, 0.95, blade);
	float top = lip_y - grass_h;
	float a = smoothstep(top - 0.8, top + 0.8, px.y);
	float depth = (px.y - lip_y) / (rect_px.y - lip_y);
	vec3 c = mix(body_col, deep_col, smoothstep(0.0, 0.8, depth));
	c = mix(top_col * 1.05, c, smoothstep(lip_y - 2.0, lip_y + 10.0, px.y));
	// grass above the lip: brighter at the tips
	c = mix(c, mix(vec3(0.98, 0.78, 0.35), vec3(1.15, 1.0, 0.7), smoothstep(lip_y, top, px.y)), step(px.y, lip_y));
	// pebbles
	vec2 cell = floor(px / 11.0);
	vec2 f = fract(px / 11.0) - 0.5;
	float h = hash(cell);
	float peb = (1.0 - smoothstep(0.12, 0.2, length(f + (vec2(hash(cell + 1.0), hash(cell + 2.0)) - 0.5) * 0.5))) * step(0.88, h) * step(lip_y + 6.0, px.y);
	c = mix(c, c * 1.25, peb * (1.0 - depth));
	// soft shadow under the lip
	c *= 1.0 - 0.25 * smoothstep(lip_y + 2.0, lip_y + 6.0, px.y) * smoothstep(lip_y + 30.0, lip_y + 6.0, px.y);
	COLOR = vec4(pow(c, vec3(2.2)), a);
}
