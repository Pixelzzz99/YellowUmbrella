// Полноэкранный пост-эффект «Тихого часа»:
//  - всегда: тусклые цвета и бумажное зерно (акварельная подача);
//  - meter (Шкала Срыва 0..1): мрачнее, темнее, красная виньетка;
//  - underside (Изнанка 0..1): волновая деформация, хроматический сдвиг, «болезненный» тон.
//  - cassette (Кассета 0..1): мир «за стеклом» — размыт, выцвел, по краям белёсая пелена и шум.
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float meter : hint_range(0.0, 1.0) = 0.0;
uniform float underside : hint_range(0.0, 1.0) = 0.0;
uniform float cassette : hint_range(0.0, 1.0) = 0.0;
uniform float warp_scale = 1.0; // ослабляется, если у локации есть нарисованная Изнанка

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
	           mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float t = TIME;
	float u = underside * warp_scale;

	vec2 w = vec2(noise(uv * 5.0 + t * 0.6), noise(uv * 5.0 - t * 0.5 + 7.0)) - 0.5;
	uv += w * 0.03 * u;
	uv.x += sin(uv.y * 38.0 + t * 5.0) * 0.003 * u;
	uv.y += sin(uv.x * 22.0 - t * 3.0) * 0.002 * u;

	float ca = 0.005 * u + 0.0015 * meter;
	vec3 col;
	col.r = texture(screen_tex, uv + vec2(ca, 0.0)).r;
	col.g = texture(screen_tex, uv).g;
	col.b = texture(screen_tex, uv - vec2(ca, 0.0)).b;
	// мягкое «растекание» акварели
	col = mix(col, textureLod(screen_tex, uv, 1.5).rgb, 0.18 + 0.25 * u);

	float g = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(col, vec3(g), 0.12 + 0.45 * meter);
	col *= 1.0 - 0.4 * meter;
	col = mix(col, col * vec3(0.85, 0.95, 0.78), u * 0.45);

	float paper = noise(SCREEN_UV * vec2(420.0, 236.0)) * 0.5 + noise(SCREEN_UV * vec2(48.0, 27.0)) * 0.5;
	col *= 0.94 + 0.09 * paper;

	// Кассета: Мира отрезана от мира — размытие, выцветание, холодная белёсая пелена с краёв
	if (cassette > 0.001) {
		vec3 blur = textureLod(screen_tex, uv, 3.0).rgb;
		col = mix(col, blur, 0.4 * cassette);
		float gc = dot(col, vec3(0.299, 0.587, 0.114));
		col = mix(col, vec3(gc) * vec3(0.92, 0.95, 1.0), 0.45 * cassette);
		float edge = smoothstep(0.3, 0.8, length((SCREEN_UV - 0.5) * vec2(1.0, 0.8)));
		float hiss = hash(floor(SCREEN_UV * vec2(480.0, 270.0)) + floor(t * 24.0));
		vec3 haze = vec3(0.78, 0.8, 0.84) * (0.85 + 0.15 * hiss);
		col = mix(col, haze, edge * 0.4 * cassette);
		col = mix(col, col * (0.9 + 0.2 * hiss), 0.35 * cassette);
	}

	vec2 c = SCREEN_UV - 0.5;
	float v = smoothstep(0.28, 0.85, length(c * vec2(1.0, 0.75)));
	col = mix(col, col * 0.55, v * 0.5);
	float red = smoothstep(0.35, 1.0, meter);
	float throb = 0.82 + 0.18 * sin(t * (2.5 + meter * 4.0));
	col = mix(col, vec3(0.5, 0.02, 0.04), v * red * throb);

	COLOR = vec4(col, 1.0);
}
