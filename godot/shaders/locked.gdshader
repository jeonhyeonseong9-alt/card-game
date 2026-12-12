// 미보유 카드 그림: 흑백 + 흐리게
shader_type canvas_item;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float g = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	COLOR = vec4(mix(vec3(g), vec3(1.0), 0.45) * 0.92, c.a);
}
