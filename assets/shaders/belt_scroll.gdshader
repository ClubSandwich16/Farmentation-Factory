// Scrolls the chevron texture along each belt tile. Every tile is drawn
// once (rotated to its facing); only the `scroll` uniform changes per frame.
shader_type canvas_item;

// 0..1: how far the chevrons have moved, in chevron spacings.
uniform float scroll = 0.0;
// Chevrons per tile.
uniform float repeats = 2.0;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	// COLOR arrives already multiplied by the unscrolled texture, so start
	// again from the vertex colour.
	vec2 uv = UV;
	uv.x = fract(uv.x * repeats - scroll);
	COLOR = texture(TEXTURE, uv) * tint;
}
