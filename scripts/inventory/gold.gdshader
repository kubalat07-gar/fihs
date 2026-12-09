shader_type canvas_item;

// Golden ryba: prebarvi ikonu podle jasu do zlata (tmave = bronz, svetle = svetle zluta)
uniform vec3 dark : source_color = vec3(0.45, 0.25, 0.05);
uniform vec3 mid : source_color = vec3(0.95, 0.72, 0.15);
uniform vec3 light : source_color = vec3(1.0, 0.92, 0.45);

void fragment() {
	vec4 c = COLOR; // textura uz vynasobena modulate
	float l = clamp(dot(c.rgb, vec3(0.299, 0.587, 0.114)) * 0.95, 0.0, 1.0);
	vec3 g = l < 0.5 ? mix(dark, mid, l * 2.0) : mix(mid, light, (l - 0.5) * 2.0);
	COLOR = vec4(g, c.a);
}
