## Двор: Даня прочищает горло (звук) и крутит брелок (мизокинезия). Улика у жёлтого гаража.
## Выбор: признаться Дане в своей особенности или нет — флаг для будущих веток.
extends Location

var danya: GameCharacter
var click: TriggerSource
var keychain: MisokinesisSource
var umbrella: ViewBlocker

## Где брелок на спрайте danya_idle (холст 440×680, от точки ног 220,670), смотрит вправо.
const KEYCHAIN_ON_SPRITE := Vector2(66, -528)   # кончик поднятого пальца
const UMBRELLA_SNAP := 240.0
const UMBRELLA_OVERLAP := 34.0   # на сколько купол заходит за брелок в сторону Дани
var _lighter_tex: Texture2D = AssetLoader.texture("items/lighter.png")
var clue_pos: Vector2:
	get: return img(1390, 700)


func _init() -> void:
	location_id = "yard"
	dialogue_file = "yard"


func _setup() -> void:
	# Координаты — пиксели арта assets/bg/yard.png (1857×847), см. img()/img_rect().
	ambient = Color(0.8, 0.74, 0.9)
	walk_rect = img_rect(40, 672, 1830, 835)
	AudioDirector.play_ambience("amb_yard")
	AudioDirector.play_music("music_drone")
	npcs_present = true

	# Даня стоит у края жёлтого гаража лицом к подъезду, брелок — на поднятом пальце.
	danya = add_character("danya", "Даня", Color("5c7ea8"), img(1180, 700), 620.0)
	danya.facing = -1
	var k := danya.height * danya.depth_scale() / GameCharacter.FIG_H
	click = add_trigger("throat_clear", danya, Vector2(-8, -560) * k, 13.0, 700.0, Vector2(0.9, 2.2))
	keychain = MisokinesisSource.new()
	keychain.position = Vector2(KEYCHAIN_ON_SPRITE.x * danya.facing, KEYCHAIN_ON_SPRITE.y) * k
	keychain.radius = 720.0
	keychain.strength = 1.1
	keychain.swirl = 140.0
	keychain.orbit = 26.0
	keychain.texture = AssetLoader.texture("items/keychain.png")
	danya.add_child(keychain)

	# Мира выходит из подъезда.
	spawn_player(img(215, 676), 1)

	add_hotspot("door", "Подъезд", img_rect(140, 380, 285, 615), img(220, 700), func(_i): look("door"))
	add_hotspot("bench", "Лавочка", img_rect(430, 535, 660, 655), img(545, 700), func(_i): look("bench"))
	add_hotspot("lamp", "Фонарь", img_rect(725, 75, 895, 625), null, func(_i): look("lamp"))
	add_hotspot("garage1", "Гараж", img_rect(790, 340, 1145, 625), null, func(_i): look("garage_grey"))
	add_hotspot("garage2", "Жёлтый гараж", img_rect(1145, 340, 1485, 625), img(1400, 700), func(_i): look("garage_yellow"))
	add_hotspot("garage3", "Гараж", img_rect(1485, 345, 1845, 625), null, func(_i): look("garage_grey"))
	var dh := danya.height * danya.depth_scale()
	add_hotspot("danya", "Даня", Rect2(danya.position + Vector2(-90, -dh), Vector2(180, dh)),
		danya.position + Vector2(-170, 20), _on_danya)
	# Улика — маленький блик у ворот жёлтого гаража, прямо в поле брелка.
	add_hotspot("clue", "Что-то блестит", Rect2(clue_pos - Vector2(22, 16), Vector2(44, 32)), clue_pos + Vector2(-70, 12), _on_clue)


func _start() -> void:
	click.start()
	DialogueManager.start("yard/enter")


func _on_danya(_item: String) -> void:
	DialogueManager.start("yard/danya_again" if GameState.get_flag("talked_danya") else "yard/danya")


func _on_clue(_item: String) -> void:
	if not GameState.get_flag("talked_danya"):
		look("need_danya")
		return
	GameState.add_item("lighter")
	GameState.set_flag("clue_found")
	hotspot("clue").enabled = false
	DialogueManager.start("yard/clue")


func use_item_on_world(item: String, world_pos: Vector2) -> bool:
	if item != "umbrella":
		return false
	GameState.remove_item("umbrella")
	umbrella = ViewBlocker.new()
	var tex := AssetLoader.texture("items/umbrella_open.png")
	var size := Vector2(230, 230 * tex.get_height() / float(tex.get_width())) if tex else Vector2(230, 200)
	# Курсор у брелка закручивает, точно попасть трудно — клик рядом ставит зонт прямо перед ним.
	# Зонт встаёт со стороны Миры: правый край купола чуть заходит за брелок, лицо Дани открыто.
	var key_pos := keychain.global_position
	var center := world_pos
	if world_pos.distance_to(key_pos) < UMBRELLA_SNAP:
		var side := float(danya.facing)   # Даня смотрит на Миру — купол ставим перед ним
		center = key_pos + Vector2(side * (size.x / 2.0 - UMBRELLA_OVERLAP), 0.12 * size.y)
	umbrella.setup(Rect2(center - size / 2.0, size), Color("e0b13a"))
	umbrella.texture = tex
	umbrella.z_index = 10   # выше брелка Дани (z 1+6)
	add_child(umbrella)
	add_hotspot("umbrella", "Жёлтый зонт", umbrella.rect, null, _pick_umbrella)
	look("umbrella_blocks" if keychain.is_blocked() else "umbrella_misses")
	return true


func _pick_umbrella(_item: String) -> void:
	umbrella.queue_free()
	var h := hotspot("umbrella")
	hotspots.erase(h)
	h.queue_free()
	GameState.add_item("umbrella")


func on_dialogue_event(ev: Dictionary) -> void:
	if ev.get("id", "") != "click":
		return
	match ev.type:
		"stop_trigger": click.stop()
		"start_trigger": click.start()
		"pause_trigger": click.pause_for(float(ev.get("seconds", 15)))


func on_dialogue_finished(id: String) -> void:
	if id == "yard/clue":
		GameState.set_flag("yard_done")
		SceneRouter.goto("ending")


func on_meltdown() -> void:
	click.pause_for(15.0)
	DialogueManager.start("yard/meltdown")


func draw_placeholder(c: CanvasItem) -> void:
	c.draw_rect(Rect2(0, 0, 2400, 1080), Color("4d5566"))
	for i in 6:
		c.draw_rect(Rect2(0, i * 60, 2400, 60), Color("5a6273").lerp(Color("4d5566"), i / 6.0))
	c.draw_rect(Rect2(0, 860, 2400, 220), Color("45443f"))
	wc_rect(c, Rect2(0, 100, 560, 770), Color("6b6660"))                 # дом
	for wy in [170, 330]:
		for wx in [60, 400]:
			wc_rect(c, Rect2(wx, wy, 110, 120), Color("c9b27a") if wx == 60 and wy == 170 else Color("2c3240"))
	wc_rect(c, Rect2(150, 380, 220, 480), Color("3d3430"))                # подъезд
	wc_rect(c, Rect2(640, 820, 320, 30), Color("6a5444"))                 # лавочка
	c.draw_line(Vector2(670, 850), Vector2(670, 900), Color("3a2d24"), 6)
	c.draw_line(Vector2(930, 850), Vector2(930, 900), Color("3a2d24"), 6)
	c.draw_line(Vector2(1110, 160), Vector2(1110, 870), Color("2a2a2a"), 10)   # фонарь
	c.draw_circle(Vector2(1110, 160), 26, Color("e8d9a0"))
	wc_rect(c, Rect2(1300, 430, 300, 440), Color("6c6f70"))               # гаражи
	wc_rect(c, Rect2(1650, 430, 320, 440), Color("c9a23a"))
	wc_rect(c, Rect2(2020, 430, 300, 440), Color("5f6566"))
	for gx in [1300, 1650, 2020]:
		c.draw_line(Vector2(gx + 20, 560), Vector2(gx + 280, 560), Color(0, 0, 0, 0.3), 3)
	c.draw_string(ThemeDB.fallback_font, Vector2(40, 1060), "[заглушка фона: assets/bg/yard.png]", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 0.3))


func draw_decor(c: CanvasItem) -> void:
	# блик улики
	if not GameState.get_flag("clue_found"):
		if _lighter_tex:
			var sz := _lighter_tex.get_size() * (46.0 / _lighter_tex.get_width())
			c.draw_texture_rect(_lighter_tex, Rect2(clue_pos - sz / 2.0, sz), false, Color(0.85, 0.85, 0.85))
		var tw := 0.6 + 0.4 * sin(Time.get_ticks_msec() / 180.0)
		var glint := clue_pos + Vector2(14, -6)
		c.draw_circle(glint, 14.0 * tw, Color(1, 0.95, 0.7, 0.25))
		c.draw_circle(glint, 5.0 * tw, Color(1, 0.97, 0.8, 0.95))
