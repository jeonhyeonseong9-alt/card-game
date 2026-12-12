// 카드 3D 틸트: 평면 카드 그림을 원근 투영으로 기울여 그린다 + 빛 반사
shader_type canvas_item;
uniform float rx = 0.0;          // 위아래 기울기(도)
uniform float ry = 0.0;          // 좌우 기울기(도)
uniform float inset = 0.25;      // 그리는 사각형이 카드보다 사방으로 이만큼(비율) 크다
uniform float aspect = 1.4;      // 카드 세로/가로
uniform float dist = 2.8;        // 카메라 거리 (카드 너비 단위)
uniform float zoom = 1.0;
uniform vec2 glare_pos = vec2(0.5, 0.3);
uniform float glare_a = 0.0;

mat3 rot_x(float a) { float c = cos(a), s = sin(a); return mat3(vec3(1, 0, 0), vec3(0, c, s), vec3(0, -s, c)); }
mat3 rot_y(float a) { float c = cos(a), s = sin(a); return mat3(vec3(c, 0, -s), vec3(0, 1, 0), vec3(s, 0, c)); }

void fragment() {
	vec2 p = (UV - 0.5) * (1.0 + 2.0 * inset) * vec2(1.0, aspect);
	mat3 R = rot_y(radians(-ry)) * rot_x(radians(-rx));
	vec3 n = R * vec3(0.0, 0.0, 1.0);
	vec3 cam = vec3(0.0, 0.0, -dist);
	vec3 dir = vec3(p, dist);
	float t = dot(-cam, n) / dot(dir, n);
	vec3 hit = cam + t * dir;
	vec3 local = transpose(R) * hit;
	vec2 uv = local.xy / zoom / vec2(1.0, aspect) + 0.5;
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
		COLOR = vec4(0.0);
	} else {
		vec4 c = texture(TEXTURE, uv);
		float g = glare_a * (1.0 - smoothstep(0.0, 0.62, distance(uv * vec2(1.0, aspect), glare_pos * vec2(1.0, aspect))));
		g *= mix(1.0, 0.4, smoothstep(0.5, 0.58, uv.y));
		c.rgb = mix(c.rgb, vec3(1.0), g * 0.55);
		COLOR = c;
	}
}
