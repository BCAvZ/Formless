// worlds/common/pixel_group.gdshader
// Put on any CanvasGroup (via a pixel_group_<world>.tres material). Everything inside the group is first
// drawn normally, then this shader re-draws it on the game's art-pixel grid:
//   1. every art pixel takes ONE colour (sampled at its centre) → crisp blocks
//   2. empty pixels touching a filled one become the outline colour
//   3. colours snap to a few steps per channel → flat pixel-art shading
// The grid is pinned to the world (not the screen), so pixels never "swim".
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_nearest;
// Set every frame by the PixelGrid autoload, shared by every pixel group.
global uniform float pixel_art_px;       // screen pixels per art pixel
global uniform vec2 pixel_grid_origin;   // screen position of world (0, 0)
uniform bool outline = true;
uniform vec4 outline_color : source_color = vec4(0.30, 0.14, 0.06, 1.0);
uniform float levels = 12.0;           // colour steps per channel; 0 = off

const float BAYER[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0,
                                   3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

vec4 cell(vec2 c, vec2 px) {
	vec2 centre = pixel_grid_origin + (c + 0.5) * pixel_art_px;
	vec4 col = textureLod(screen_tex, centre * px, 0.0);
	if (col.a > 0.0001) {
		col.rgb /= col.a;   // the group's buffer is premultiplied
	}
	return col;
}

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE;
	vec2 c = floor((FRAGCOORD.xy - pixel_grid_origin) / pixel_art_px);
	vec4 col = cell(c, px);
	// Pixel art has no half-transparent pixels. Solid things stay solid; soft
	// things (glows, fades) become a dither pattern: a fixed 4x4 grid decides
	// which pixels show, so 25% alpha = every 4th pixel. ("Screen-door".)
	float bayer = BAYER[int(mod(c.y, 4.0)) * 4 + int(mod(c.x, 4.0))];
	bool solid = col.a > 0.5;
	col.a = (col.a > 0.04 && col.a * 16.0 > bayer + 0.5) ? 1.0 : 0.0;
	if (outline && !solid && col.a == 0.0) {
		float n = max(max(cell(c + vec2(1, 0), px).a, cell(c - vec2(1, 0), px).a),
		              max(cell(c + vec2(0, 1), px).a, cell(c - vec2(0, 1), px).a));
		if (n > 0.5) {
			col = outline_color;
		}
	}
	if (levels > 0.0 && col.a > 0.0) {
		col.rgb = floor(col.rgb * levels + 0.5) / levels;
	}
	COLOR *= col;
}
