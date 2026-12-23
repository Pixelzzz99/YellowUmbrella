## Комната Миры — стартовая локация Главы 1 (docs/chapter-1-design.md §4.1).
## Координаты — пиксели арта assets/bg/room_ch1.png (1920×1072), см. img()/img_rect().
extends Location

## Сообщение Дани приходит не сразу: телефон на столе мигает, пока чат Дани не открыт.
const SMS_DELAY := 12.0
const PHONE_PX := Rect2(1235, 555, 77, 52)   # телефон на столе, px фона
const PHONE := preload("res://minigames/phone.gd")

var tick: TriggerSource
var alarm_magnet: MisokinesisSource
var _sms_t := SMS_DELAY
var _blink_t := 0.0
var _was_blinking := false


func _init() -> void:
	location_id = "room_ch1"
	dialogue_file = "room"


func _setup() -> void:
	ambient = Color(1.0, 0.88, 0.78)
	walk_rect = img_rect(60, 905, 1880, 1060)
	AudioDirector.play_music("music_drone")
	AudioDirector.play_ambience("amb_room")

	# Будильник тикает на всю комнату: +1,5%/с, пока не разобран; рядом — слабый Магнит.
	var clock_at := Node2D.new()
	clock_at.position = img(818, 545)
	add_child(clock_at)
	tick = add_trigger("tick", clock_at, Vector2.ZERO, 1.5, 0.0, Vector2(0.85, 1.0))
	tick.continuous = true
	tick.rings = false
	alarm_magnet = MisokinesisSource.new()
	alarm_magnet.radius = 260.0
	alarm_magnet.strength = 0.25
	alarm_magnet.swirl = 25.0
	alarm_magnet.draw_visual = false
	clock_at.add_child(alarm_magnet)
	_alarm_alive(alarm_ticking())

	var from_door := GameState.entry == "hallway"
	spawn_player(img(1780, 975) if from_door else img(1000, 975), -1)

	add_hotspot("bed", "Кровать", img_rect(35, 510, 780, 800), img(430, 975), _on_bed)
	add_hotspot("box", "Коробка под кроватью", img_rect(160, 800, 335, 915), img(250, 975), _on_box)
	add_hotspot("poster", "Плакат «Стервы»", img_rect(205, 205, 405, 500), null, _on_poster)
	add_hotspot("photo", "Фото с Алисой", img_rect(495, 320, 595, 485), null, _on_photo)
	add_hotspot("window", "Окно", img_rect(820, 60, 1240, 490), null, _on_window)
	add_hotspot("desk", "Стол", img_rect(860, 520, 1235, 610), img(1000, 975), func(i): _look_or_reject(i, "desk"))
	add_hotspot("alarm", "Будильник", img_rect(770, 490, 862, 602), img(820, 975), _on_alarm)
	add_hotspot("phone", "Телефон", img_rect(1235, 555, 1312, 607), img(1270, 975), _on_phone)
	add_hotspot("nightstand", "Тумбочка", img_rect(1240, 615, 1400, 880), img(1320, 975), _on_nightstand)
	add_hotspot("wardrobe", "Шкаф", img_rect(1355, 150, 1670, 880), img(1560, 975), _on_wardrobe)
	add_hotspot("umbrella", "Жёлтый зонтик", img_rect(1420, 275, 1485, 745), null, func(i): _look_or_reject(i, "umbrella"))
	add_hotspot("door", "В прихожую", img_rect(1695, 80, 1915, 850), img(1790, 975), _on_door)


func _start() -> void:
	if not GameState.get_flag("room_intro"):
		GameState.set_flag("room_intro")
		DialogueManager.start("room/enter")


func alarm_ticking() -> bool:
	return not GameState.get_flag("got_batteries") and not GameState.get_flag("alarm_smashed")


func _alarm_alive(on: bool) -> void:
	if on:
		tick.start()
	else:
		tick.stop()
	alarm_magnet.active = on


func _process(dt: float) -> void:
	super(dt)
	# Сообщение от Дани: через SMS_DELAY секунд игры в комнате (диалоги и мини-игры не считаются).
	if not GameState.get_flag("danya_sms") and not GameState.modal and not DialogueManager.active:
		_sms_t -= dt
		if _sms_t <= 0.0:
			_danya_sms()
	var blink := phone_blinking()
	if blink:
		_blink_t += dt
	if blink or _was_blinking:
		_backdrop.queue_redraw()
	if blink != _was_blinking:
		hotspot("phone").title = "Телефон — новое сообщение" if blink else "Телефон"
	_was_blinking = blink


func phone_blinking() -> bool:
	return GameState.get_flag("danya_sms") and not GameState.get_flag("danya_read")


func _danya_sms() -> void:
	GameState.set_flag("danya_sms")
	_blink_t = 0.0
	# В наушниках сигнала не слышно — только иконка.
	AudioDirector.toast.emit("Телефон мигнул: сообщение от Дани" if AudioDirector.cassette_on else "Бззз! Сообщение от Дани")


func _look_or_reject(item: String, key: String) -> void:
	if not reject_item(item):
		look(key)


func _on_bed(item: String) -> void:
	if reject_item(item):
		return
	if GameState.get_flag("bed_used"):
		look("bed_used")
		return
	GameState.set_flag("bed_used")
	SceneRouter.blink(func(): Meltdown.add_stamina(Chapter1Rules.BED_STAMINA))
	DialogueManager.start("room/bed")


func _on_box(item: String) -> void:
	if reject_item(item):
		return
	if GameState.get_flag("box_opened"):
		look("box_open")
		return
	if not GameState.get_flag("box_seen"):
		GameState.set_flag("box_seen")
		DialogueManager.start("room/box")
		await DialogueManager.ended
	if await open_closeup(preload("res://minigames/code_box.gd")):
		GameState.set_flag("box_opened")
		GameState.add_score("Branch2_AliceScore", 1)
		GameState.add_item("bracelet")
		GameState.add_item("note")
		DialogueManager.start("room/box_open")


func _on_poster(item: String) -> void:
	if reject_item(item):
		return
	if GameState.get_flag("poster_seen"):
		look("poster_done")
	else:
		GameState.set_flag("poster_seen")
		DialogueManager.start("room/poster")


func _on_photo(item: String) -> void:
	if reject_item(item):
		return
	GameState.set_flag("photo_seen")
	look("photo_fade" if Meltdown.level >= MeltdownModel.UI_BREAK else "photo")


func _on_window(item: String) -> void:
	if reject_item(item):
		return
	if AudioDirector.cassette_on:
		look("window_phones")
	elif GameState.get_flag("window_seen"):
		look("window_done")
	else:
		GameState.set_flag("window_seen")
		DialogueManager.start("room/window")


func _on_alarm(item: String) -> void:
	if reject_item(item):
		return
	if GameState.get_flag("alarm_smashed"):
		look("alarm_broken")
	elif GameState.get_flag("got_batteries"):
		look("alarm_done")
	elif Chapter1Rules.alarm_smash(Meltdown.level):
		GameState.set_flag("alarm_smashed")
		_alarm_alive(false)
		DialogueManager.start("room/alarm_smash")
	else:
		GameState.set_flag("got_batteries")
		_alarm_alive(false)
		GameState.add_item("batteries")
		look("batteries")


func _on_phone(item: String) -> void:
	if reject_item(item):
		return
	var ph := PHONE.new()
	add_child(ph)
	await ph.finished
	match ph.action:
		"voice":
			DialogueManager.start("room/phone_voice")
		"broken":
			DialogueManager.start("room/phone_broken")


func _on_nightstand(item: String) -> void:
	if reject_item(item):
		return
	if GameState.get_flag("got_flashlight"):
		look("nightstand_empty")
	else:
		GameState.set_flag("got_flashlight")
		GameState.add_item("flashlight")
		look("flashlight")


func _on_wardrobe(item: String) -> void:
	if reject_item(item):
		return
	if Chapter1Rules.wardrobe_extreme(Meltdown.level):
		DialogueManager.start("room/wardrobe_extreme")
		return
	await open_closeup(preload("res://minigames/breathing.gd"))


func _on_door(item: String) -> void:
	if reject_item(item):
		return
	SceneRouter.goto("hallway", "room")


func on_dialogue_event(ev: Dictionary) -> void:
	match ev.get("type", ""):
		"bad_ending":
			GameState.set_flag("bad_ending")


func on_dialogue_finished(id: String) -> void:
	if id == "room/phone_voice":
		_voice_minigame()
	elif id == "room/wardrobe_extreme" and GameState.get_flag("bad_ending"):
		SceneRouter.goto("ending")


func _voice_minigame() -> void:
	GameState.set_flag("voice_tried")
	var mg = preload("res://minigames/voice_message.gd").new()
	mg.message = DialogueManager.file("room").get("voice_message", "")
	add_child(mg)
	var ok: bool = await mg.finished
	if ok:
		GameState.set_flag("HeardMax")
		DialogueManager.start("room/voice_full")
	else:
		DialogueManager.start("room/voice_partial")


## Телефон на столе светится и «вибрирует», пока сообщение Дани не прочитано.
func draw_decor(c: CanvasItem) -> void:
	if not phone_blinking():
		return
	var pulse := 0.5 + 0.5 * sin(_blink_t * TAU * 1.2)
	var r := img_rect(PHONE_PX.position.x, PHONE_PX.position.y, PHONE_PX.end.x, PHONE_PX.end.y)
	if _blink_t < 1.5 or fmod(_blink_t, 6.0) < 0.6:   # бзз при приходе и потом раз в 6 с
		r.position += Vector2(randf_range(-2.0, 2.0), randf_range(-1.0, 1.0))
	var ctr := r.get_center()
	for i in 5:
		c.draw_circle(ctr, r.size.x * (0.5 + i * 0.3), Color(0.6, 0.85, 1.0, (0.22 - i * 0.04) * (0.3 + pulse)))
	c.draw_rect(r.grow(-r.size.y * 0.12), Color(0.8, 0.94, 1.0, 0.35 + 0.55 * pulse))
	c.draw_circle(r.position + Vector2(r.size.x - 2, 2), 9.0, Color(0.95, 0.3, 0.25, 0.7 + 0.3 * pulse))
