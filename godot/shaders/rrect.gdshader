// 둥근 사각형 + 그라데이션 + 외곽선 (카드 테두리, 팩, 광택 패널)
shader_type canvas_item;
uniform vec2 size = vec2(100.0, 140.0);
uniform float radius = 8.0;
uniform float border = 2.0;
uniform vec4 border_color : source_color = vec4(0.133, 0.149, 0.29, 1.0);
uniform vec4 c0 : source_color = vec4(1.0);
uniform vec4 c1 : source_color = vec4(0.9, 0.9, 0.9, 1.0);
uniform vec4 c2 : source_color = vec4(0.8, 0.8, 0.8, 1.0);
uniform float angle = 160.0;     // CSS linear-gradient 각도
uniform bool radial = false;     // true면 (0.5, 0.3) 중심의 방사형
uniform float shift_speed = 0.0; // 0보다 크면 그라데이션이 흐른다 (홀로 테두리)

float sd_rrect(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 p = (UV - 0.5) * size;
	float d = sd_rrect(p, size * 0.5, radius);
	float aa = max(fwidth(d), 0.001);
	float t;
	if (radial) {
		vec2 q = (UV - vec2(0.5, 0.32)) * vec2(1.0, size.y / size.x);
		t = clamp(length(q) * 1.25, 0.0, 1.0);
	} else {
		float a = radians(angle - 90.0);
		vec2 dir = vec2(cos(a), sin(a));
		t = dot(UV - 0.5, dir) / (abs(dir.x) * 0.5 + abs(dir.y) * 0.5) * 0.5 + 0.5;
		if (shift_speed > 0.0) t = fract(t * 0.75 + TIME * shift_speed);
		if (shift_speed > 0.0) t = 1.0 - abs(t * 2.0 - 1.0);
	}
	vec4 col = t < 0.5 ? mix(c0, c1, t * 2.0) : mix(c1, c2, t * 2.0 - 1.0);
	float inner = smoothstep(-border - aa, -border + aa, d);
	col = mix(col, border_color, border > 0.0 ? inner : 0.0);
	col.a *= 1.0 - smoothstep(-aa, aa, d);
	COLOR = col;
}
