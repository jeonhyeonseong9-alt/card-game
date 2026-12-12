// 회전 광선 (보상·팩 개봉 배경)
shader_type canvas_item;
uniform vec4 ray_color : source_color = vec4(0.6, 0.64, 0.71, 1.0);
uniform float alpha = 0.34;
uniform float speed = 0.21;   // 초당 회전(라디안)
uniform float count = 18.0;
void fragment() {
	vec2 p = UV - 0.5;
	float a = atan(p.y, p.x) + TIME * speed;
	float f = fract(a / 6.28318 * count);
	float ray = step(f, 0.4);
	float r = length(p) * 2.0;
	float mask = 1.0 - smoothstep(0.12, 0.62, r);
	COLOR = vec4(ray_color.rgb, ray * mask * alpha);
}
