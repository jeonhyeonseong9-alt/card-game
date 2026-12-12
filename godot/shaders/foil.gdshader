// 홀로그램: 희귀=은빛 줄무늬(그림 위), 영웅·전설=무지개 홀로(카드 전체)
shader_type canvas_item;
render_mode blend_add;
uniform int kind = 0;            // 0 희귀, 1 무지개, 2 반짝이(청록)
uniform float strength = 0.5;
uniform float mask_end = 0.55;   // 이 높이 아래로는 약해진다
uniform float mask_low = 0.0;    // 아래쪽에 남는 세기
uniform float phase = 0.0;       // 기울기에 따라 움직임

vec3 rainbow(float t) {
	return 0.5 + 0.5 * cos(6.28318 * (t + vec3(0.0, 0.33, 0.67)));
}

void fragment() {
	float m = mix(1.0, mask_low, smoothstep(mask_end - 0.03, mask_end + 0.03, UV.y));
	float s = UV.x * 0.8 + UV.y * 0.45;
	vec3 col;
	if (kind == 0) {
		float band = fract(s * 2.2 - TIME * 0.12 + phase);
		float b = smoothstep(0.0, 0.08, band) * (1.0 - smoothstep(0.1, 0.24, band));
		col = mix(vec3(0.6, 0.75, 1.0), vec3(0.6, 1.0, 0.9), band) * b;
	} else if (kind == 1) {
		col = rainbow(s * 2.5 - TIME * 0.08 + phase) * 0.8;
		col *= 0.55 + 0.45 * sin(s * 40.0 + TIME);
	} else {
		float band = fract(s * 3.0 - TIME * 0.2 + phase);
		col = vec3(0.37, 0.89, 0.94) * smoothstep(0.0, 0.1, band) * (1.0 - smoothstep(0.12, 0.3, band));
	}
	COLOR = vec4(col * strength * m, 1.0);
}
