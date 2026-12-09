shader_type canvas_item;

// Cerny obrys kolem postavy, ktera prave mluvi v dialogu
uniform vec4 outline_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform int width : hint_range(1, 8) = 2; // tloustka v pixelech textury

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	if (c.a < 0.1) {
		vec2 px = TEXTURE_PIXEL_SIZE;
		float a = 0.0;
		for (int x = -width; x <= width; x++) {
			for (int y = -width; y <= width; y++) {
				if (x * x + y * y > width * width) continue;
				vec2 uv = UV + vec2(float(x), float(y)) * px;
				if (uv.x >= 0.0 && uv.y >= 0.0 && uv.x <= 1.0 && uv.y <= 1.0) {
					a = max(a, texture(TEXTURE, uv).a);
				}
			}
		}
		if (a > 0.1) {
			c = outline_color;
		}
	}
	COLOR = c;
}
