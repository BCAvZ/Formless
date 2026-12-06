// One parallax layer of rolling hills with round dream-trees.
// Far layers fade toward the sky colour (aerial perspective = depth).
shader_type canvas_item;
uniform vec3 col = vec3(0.95, 0.70, 0.40);
uniform vec3 fog_col = vec3(1.0, 0.90, 0.76);
uniform float fog = 0.5;
uniform float height = 0.5;     // where the hill line sits (0 top, 1 bottom of rect)
uniform float amp = 0.12;
uniform float freq = 2.0;
uniform float seed = 1.0;
uniform float trees = 1.0;      // 0 = no trees
uniform float tree_scale = 1.0;
uniform float rim = 0.25;       // sunlit lip brightness
uniform vec2 rect_px = vec2(4000.0, 600.0);

float hash1(float x) { return fract(sin(x * 91.3458 + seed * 17.0) * 47453.5453); }
float n1(float x) { float i = floor(x); float f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(hash1(i), hash1(i + 1.0), f); }

float ground(float x) {
	return height - amp * (n1(x * freq) * 0.7 + n1(x * freq * 2.7) * 0.3);
}

void fragment() {
	vec2 uv = UV;
	vec2 px = uv * rect_px;
	float g = ground(uv.x);
	float aa = 1.5 / rect_px.y;
	float m = smoothstep(g - aa, g + aa, uv.y);
	float lip = smoothstep(g + 0.03, g, uv.y) * m;
	// Trees: a ball on a thin stem, repeating along x.
	float tm = 0.0;
	float shade = 0.0;
	if (trees > 0.0) {
		float cell = 70.0 * tree_scale;
		float id = floor(px.x / cell);
		float h = hash1(id * 3.1);
		if (h > 0.45) {
			float cx = (id + 0.3 + 0.4 * hash1(id + 7.0)) * cell;
			float base = ground(cx / rect_px.x) * rect_px.y;
			float th = (40.0 + 40.0 * hash1(id + 3.0)) * tree_scale;
			float rr = (14.0 + 12.0 * hash1(id + 5.0)) * tree_scale;
			vec2 q = px - vec2(cx, base - th);
			float ball = length(q * vec2(1.0, 1.1)) - rr;
			float stem = max(abs(px.x - cx) - 2.0 * tree_scale, max(px.y - base - 4.0, base - th - px.y));
			float t = min(ball, stem);
			tm = 1.0 - smoothstep(-1.0, 1.0, t);
			// light the canopy from the upper right, like the sun
			float inball = 1.0 - smoothstep(-1.0, 1.0, ball);
			float lit = clamp(dot(normalize(q + 1e-3), normalize(vec2(0.6, -0.8))), 0.0, 1.0) * smoothstep(-rr, 0.0, ball);
			lip = max(lip, inball * lit * 1.2);
			shade = inball * smoothstep(0.0, rr, q.y - q.x * 0.6) * 0.25;
		}
	}
	float a = max(m, tm);
	vec3 c = col * mix(0.85, 1.0, uv.y);
	c *= 1.0 - shade;
	c += vec3(1.0, 0.9, 0.7) * lip * rim;
	c = mix(c, fog_col, fog);
	COLOR = vec4(pow(c, vec3(2.2)), a);
}
