## Комната Миры: отдых, батарейки, телефон → мини-игра «Голосовое», зонт, выход во двор.
## Без assets/bg/room.png рисуется заглушка (draw_placeholder).
extends Location

var sniff: TriggerSource
var umbrella_prop: Prop


func _init() -> void:
	location_id = "room"
	dialogue_file = "room"


func _setup() -> void:
	# Координаты — пиксели арта assets/bg/room.png (1672×941), см. img()/img_rect().
	ambient = Color(1.0, 0.88, 0.78)
	walk_rect = img_rect(60, 770, 1640, 925)
	AudioDirector.play_music("music_drone")
	AudioDirector.play_ambience("amb_room")

	# Шмыганье за стеной — слышно во всей комнате, Маска не помогает (людей рядом нет).
	var wall_anchor := Node2D.new()
	wall_anchor.position = img(30, 450)
	add_child(wall_anchor)
	sniff = add_trigger("sniff", wall_anchor, Vector2.ZERO, 5.0, 0.0, Vector2(5.0, 9.0))

	if not GameState.has_item("umbrella"):
		# Зонт висит на среднем крючке вешалки у двери.
		var tex := AssetLoader.texture("items/umbrella_closed.png")
		var h := img(0, 340).y
		var w := h * (tex.get_width() / float(tex.get_height()) if tex else 0.2)
		var top := img(1355, 200)
		umbrella_prop = add_prop(Rect2(top.x - w / 2.0, top.y, w, h), Color("e0b13a"), 1)
		umbrella_prop.texture = tex

	spawn_player(img(1560, 830), -1)

	add_hotspot("bed", "Кровать", img_rect(20, 445, 675, 775), img(420, 800), _on_bed)
	add_hotspot("window", "Окно", img_rect(690, 40, 1090, 440), null, func(_i): look("window"))
	add_hotspot("poster", "Плакат", img_rect(170, 190, 345, 445), null, func(_i): look("poster"))
	add_hotspot("wall", "Стена", img_rect(0, 60, 150, 440), img(170, 800), func(_i): look("wall"))
	add_hotspot("desk", "Стол", img_rect(680, 455, 1075, 545), img(880, 800), func(_i): look("desk"))
	add_hotspot("drawer", "Ящик стола", img_rect(1078, 550, 1232, 760), img(1150, 800), _on_drawer)
	add_hotspot("phone", "Телефон", img_rect(1070, 490, 1150, 540), img(1110, 800), _on_phone)
	if umbrella_prop:
		add_hotspot("umbrella", "Жёлтый зонт", umbrella_prop.rect.grow(10), img(1355, 800), _on_umbrella)
	add_hotspot("door", "Выйти во двор" if GameState.get_flag("voice_restored") else "Дверь в коридор", img_rect(1460, 70, 1665, 740), img(1560, 800), _on_door)


func _start() -> void:
	sniff.start()
	DialogueManager.start("room/enter")


func _on_bed(_item: String) -> void:
	if Meltdown.level < 5.0 and Meltdown.stamina >= Meltdown.max_stamina - 1.0:
		look("bed_rested")
		return
	SceneRouter.blink(Meltdown.rest)
	DialogueManager.start("room/rest")


func _on_drawer(_item: String) -> void:
	if GameState.get_flag("got_batteries"):
		look("drawer_empty")
		return
	GameState.set_flag("got_batteries")
	GameState.cassette_charge += 60.0
	look("batteries")


func _on_phone(_item: String) -> void:
	if GameState.get_flag("voice_restored"):
		look("phone_done")
	else:
		DialogueManager.start("room/phone")


func _on_umbrella(_item: String) -> void:
	GameState.add_item("umbrella")
	umbrella_prop.queue_free()
	hotspot("umbrella").enabled = false
	look("umbrella")


func _on_door(_item: String) -> void:
	if GameState.get_flag("voice_restored"):
		# Через коридор к входной двери — чтобы не казалось, что Мира идёт обратно на кухню.
		DialogueManager.start("room/to_yard")
	else:
		look("door_locked")


func on_dialogue_finished(id: String) -> void:
	if id == "room/phone":
		_open_minigame()
	elif id == "room/to_yard":
		SceneRouter.goto("yard")


func _open_minigame() -> void:
	sniff.interval = Vector2(2.0, 4.0)   # за стеной стало хуже
	var mg = preload("res://minigames/voice_message.gd").new()
	mg.message = DialogueManager.file("room").get("voice_message", "")
	add_child(mg)
	await mg.finished
	sniff.interval = Vector2(5.0, 9.0)
	GameState.set_flag("voice_restored")
	hotspot("door").title = "Выйти во двор"
	DialogueManager.start("room/after_voice")


func draw_placeholder(c: CanvasItem) -> void:
	c.draw_rect(Rect2(0, 0, 1920, 1080), Color("5e5870"))
	c.draw_rect(Rect2(0, 0, 1920, 560), Color("6e6884"))
	c.draw_rect(Rect2(0, 540, 1920, 40), Color("4f4a5e"))
	c.draw_rect(Rect2(0, 860, 1920, 220), Color("4a3f38"))
	wc_rect(c, Rect2(700, 180, 420, 330), Color("2f3a4f"))      # окно (вечер)
	c.draw_line(Vector2(910, 180), Vector2(910, 510), Color("6e6884"), 8)
	c.draw_line(Vector2(700, 345), Vector2(1120, 345), Color("6e6884"), 8)
	wc_rect(c, Rect2(240, 230, 220, 280), Color("8a5a6a"))      # плакат
	wc_rect(c, Rect2(90, 700, 470, 160), Color("7a6d8c"))       # кровать
	wc_rect(c, Rect2(90, 640, 130, 90), Color("d8d0c0"))        # подушка
	wc_rect(c, Rect2(1180, 650, 420, 30), Color("6a5444"))      # стол
	wc_rect(c, Rect2(1240, 680, 300, 180), Color("5e4a3c"))     # тумба с ящиком
	c.draw_line(Vector2(1260, 790), Vector2(1520, 790), Color("3a2d24"), 3)
	wc_rect(c, Rect2(1320, 610, 80, 40), Color("1d1d22"))       # телефон
	wc_rect(c, Rect2(1700, 300, 200, 560), Color("6b5a48"))     # дверь
	c.draw_circle(Vector2(1725, 600), 9, Color("c8b070"))
	c.draw_string(ThemeDB.fallback_font, Vector2(40, 1060), "[заглушка фона: assets/bg/room.png]", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 0.3))
