// 흰 바탕 사선 줄무늬
shader_type canvas_item;
uniform vec4 a : source_color = vec4(1.0);
uniform vec4 b : source_color = vec4(0.957, 0.969, 0.988, 1.0);
uniform float width = 22.0;
void fragment() {
	vec2 px = FRAGCOORD.xy;
	float f = fract((px.x + px.y) / (width * 2.0));
	COLOR = f < 0.5 ? a : b;
}
