// Плавно растворяет края картинки в фон (портреты «в обрез» на стартовом экране и в финале).
// fade — ширина растворения по краям в долях картинки: x — слева, y — сверху, z — справа, w — снизу.
shader_type canvas_item;

uniform vec4 fade = vec4(0.12, 0.06, 0.12, 0.22);

void fragment() {
	// COLOR уже содержит цвет текстуры × modulate — только гасим альфу у краёв
	float a = smoothstep(0.0, max(fade.x, 0.0001), UV.x)
		* smoothstep(0.0, max(fade.y, 0.0001), UV.y)
		* smoothstep(0.0, max(fade.z, 0.0001), 1.0 - UV.x)
		* smoothstep(0.0, max(fade.w, 0.0001), 1.0 - UV.y);
	COLOR.a *= a;
}
