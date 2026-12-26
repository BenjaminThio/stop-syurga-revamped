shader_type canvas_item;
// Covers the screen while `progress` goes from 0 (open) to 1 (covered).

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec4 cover_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
// 0 = fade, 1 = curtain, 2 = diamonds, 3 = heart
uniform int style = 0;
uniform vec2 screen_size = vec2(1152.0, 648.0);
// Centre of the heart, in pixels.
uniform vec2 focus = vec2(576.0, 324.0);
uniform float diamond_size = 36.0;

float heart(vec2 p) {
	// Signed distance to a heart by Inigo Quilez, with its centre moved to the middle.
	p.y = 0.55 - p.y;
	p.x = abs(p.x);
	if (p.x + p.y > 1.0) {
		return length(p - vec2(0.25, 0.75)) - 0.35355;
	}
	vec2 a = p - vec2(0.0, 1.0);
	vec2 b = p - 0.5 * max(p.x + p.y, 0.0);
	return sqrt(min(dot(a, a), dot(b, b))) * sign(p.x - p.y);
}

void fragment() {
	vec2 pixel = UV * screen_size;
	float alpha = progress;
	if (style == 1) {
		alpha = step(abs(UV.x - 0.5) * 2.0, 1.0) * step(1.0 - progress, abs(UV.x - 0.5) * 2.0 + 0.0001);
	} else if (style == 2) {
		vec2 cell = abs(fract(pixel / diamond_size) - 0.5);
		alpha = step(cell.x + cell.y, progress * 2.4 - UV.x - UV.y * 0.4);
	} else if (style == 3) {
		// At first the heart is a bit larger than the screen.
		float size = 1.3 * length(screen_size) * (1.0 - progress);
		alpha = size < 1.0 ? 1.0 : step(0.0, heart((pixel - focus) / size));
	}
	COLOR = vec4(cover_color.rgb, cover_color.a * alpha);
}
