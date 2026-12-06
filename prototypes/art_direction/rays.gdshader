// Soft god-rays fanning out from the sun (added on top, very faint).
shader_type canvas_item;
render_mode blend_add;
uniform vec2 sun_uv = vec2(0.72, 0.28);
uniform float aspect = 1.777;
uniform float strength = 0.18;
void fragment() {
	vec2 d = (UV - sun_uv) * vec2(aspect, 1.0);
	float ang = atan(d.y, d.x);
	float r = length(d);
	float rays = (0.5 + 0.5 * sin(ang * 13.0 + TIME * 0.08)) * (0.5 + 0.5 * sin(ang * 7.0 - TIME * 0.05));
	rays = pow(rays, 2.0);
	float fall = exp(-r * 1.6) * smoothstep(0.05, 0.2, r);
	COLOR = vec4(vec3(1.0, 0.82, 0.55) * rays * fall * strength, 1.0);
}
