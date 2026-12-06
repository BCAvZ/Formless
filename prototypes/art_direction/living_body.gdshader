// The "living body": the whole player drawn by one shader.
//
// Idea: the body is a handful of soft shapes (circles and capsules — a
// skeleton). Each pixel asks "how far am I from the nearest shape?" (a signed
// distance field, SDF). The shapes are melted together with a *smooth* min, so
// they flow into each other like goo. A big blend value = one formless blob;
// a small one = a body with joints that still feels soft.
shader_type canvas_item;

const int MAX_CAPS = 24;

uniform vec2 rect_size = vec2(220.0);
uniform vec2 rect_origin = vec2(-110.0, -150.0); // local pos of the rect's top-left
uniform int cap_count = 1;
uniform vec4 caps_ab[MAX_CAPS];   // capsule end points a.xy, b.xy (local px)
uniform vec2 caps_r[MAX_CAPS];    // radius at a, radius at b
uniform float blend_k = 12.0;     // how gooey the joints are
uniform float wobble = 2.0;       // px of "boiling" on the edge
uniform float wobble_speed = 0.6;

uniform vec3 col_core = vec3(0.97, 0.94, 1.0);
uniform vec3 col_mid  = vec3(0.82, 0.76, 0.98);
uniform vec3 col_rim  = vec3(0.56, 0.48, 0.86);
uniform vec3 rim_light = vec3(0.75, 0.9, 1.0);
uniform float emission = 0.95;    // >1 feeds the bloom (glow)
uniform float iridescence = 0.6;
uniform vec2 light_dir = vec2(-0.5, -0.8);

uniform vec2 heart_pos = vec2(0.0);
uniform float heart_strength = 0.6;
uniform vec3 heart_col = vec3(1.0, 0.85, 0.95);

uniform vec2 eye_l = vec2(-4.0, -40.0);
uniform vec2 eye_r = vec2(4.0, -40.0);
uniform vec2 eye_size = vec2(0.0);  // 0 = no eyes yet

uniform vec3 halo_col = vec3(0.8, 0.75, 1.0);
uniform float halo_strength = 0.1;
uniform float halo_radius = 7.0;

// ---------- small helpers ----------
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x),
	           mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) {
	float v = 0.0; float a = 0.5;
	for (int i = 0; i < 4; i++) { v += a * vnoise(p); p *= 2.03; a *= 0.5; }
	return v;
}
// Smooth minimum: like min(), but rounds the seam over a width of k.
float smin(float a, float b, float k) {
	float h = max(k - abs(a - b), 0.0) / k;
	return min(a, b) - h * h * k * 0.25;
}
// Tapered capsule distance (good enough for blending).
float capsule(vec2 p, vec2 a, vec2 b, vec2 r) {
	vec2 pa = p - a; vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-4), 0.0, 1.0);
	return length(pa - ba * h) - mix(r.x, r.y, h);
}

float body(vec2 p) {
	float d = 1e5;
	for (int i = 0; i < MAX_CAPS; i++) {
		if (i >= cap_count) break;
		d = smin(d, capsule(p, caps_ab[i].xy, caps_ab[i].zw, caps_r[i]), blend_k);
	}
	// "Boiling" edge: the surface never sits perfectly still.
	float t = TIME * wobble_speed;
	d += (fbm(p * 0.09 + vec2(t, -t * 0.7)) - 0.5) * wobble * 2.0;
	return d;
}

void fragment() {
	vec2 p = rect_origin + UV * rect_size;
	float d = body(p);
	float aa = max(fwidth(d), 0.5);
	float inside = 1.0 - smoothstep(-aa, aa, d);

	// Surface direction from the distance field (finite differences).
	vec2 e = vec2(0.75, 0.0);
	vec2 n = vec2(body(p + e.xy) - body(p - e.xy), body(p + e.yx) - body(p - e.yx));
	n = normalize(n + 1e-5);

	float depth = clamp(-d / 13.0, 0.0, 1.0); // 0 at the skin, 1 deep inside
	vec3 base = mix(col_rim, col_mid, smoothstep(0.0, 0.4, depth));
	base = mix(base, col_core, smoothstep(0.45, 1.0, depth));

	// Dream-stuff swirling inside: flowing noise tinted like a soap film.
	float t = TIME;
	float neb = fbm(p * 0.045 + vec2(t * 0.12, -t * 0.08));
	float neb2 = fbm(p * 0.1 - vec2(t * 0.05, t * 0.15) + neb * 2.5);
	vec3 film = 0.5 + 0.5 * cos(6.2831 * (vec3(0.0, 0.33, 0.67) + neb2 * 0.9 + depth * 0.6 + t * 0.03));
	base = mix(base, base * (0.65 + film * 0.7), iridescence * smoothstep(0.05, 0.7, depth));
	base += vec3(0.08, 0.05, 0.12) * smoothstep(0.55, 0.75, neb2);

	// Fake 3D: pretend the body is a soft dome and light it.
	vec3 N = normalize(vec3(n * (1.0 - depth), max(depth, 0.18)));
	vec3 L = normalize(vec3(light_dir, 0.9));
	float diff = clamp(dot(N, L), 0.0, 1.0);
	float spec = pow(clamp(dot(reflect(-L, N), vec3(0.0, 0.0, 1.0)), 0.0, 1.0), 28.0);
	float fres = pow(1.0 - N.z, 4.0);
	vec3 col = base * (0.6 + 0.55 * diff) + spec * 0.9 + fres * rim_light * 0.45;

	// The heart: the dream's core, glowing through the body.
	float hd = length(p - heart_pos);
	float pulse = 0.85 + 0.15 * sin(t * 2.2);
	col += heart_col * (exp(-hd / 3.5) * 2.2 + exp(-hd / 12.0) * 0.25) * heart_strength * pulse;
	col *= emission;

	// Eyes: two soft lights, blinking now and then.
	float blink = step(0.04, fract(t * 0.23 + 0.31)) * 0.92 + 0.08;
	vec2 es = max(eye_size * vec2(1.0, blink), vec2(1e-3));
	float el = length((p - eye_l) / es) - 1.0;
	float er = length((p - eye_r) / es) - 1.0;
	float eye = (1.0 - smoothstep(-0.25, 0.1, min(el, er))) * step(0.01, eye_size.x);
	col = mix(col, vec3(2.4, 2.3, 2.8), eye);

	// Translucent skin, more solid deeper in.
	float a = inside * mix(0.78, 0.97, smoothstep(0.0, 0.35, depth));
	// A faint halo outside the skin (the bloom does most of the glowing).
	float halo = exp(-max(d, 0.0) / halo_radius) * halo_strength * (1.0 - inside);
	vec3 outc = mix(halo_col, col, inside);
	// Colours above are picked by eye (sRGB); the HDR canvas works in linear light.
	COLOR = vec4(pow(max(outc, vec3(0.0)), vec3(2.2)), max(a, halo));
}
