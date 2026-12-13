## Кухня, ужин. Механики: Маска, Кассета, Изнанка (нарисованная), Срыв, слуховая улика.
extends Location

const SEAT_Y := 434.0           # высота сидений табуретов на арте (px исходника)
const MIRA_SEAT_Y := 450.0      # табурет Миры стоит ближе к зрителю — сиденье ниже
var aunt: GameCharacter
var uncle: GameCharacter
var chew: TriggerSource
var slurp: TriggerSource
var at_dinner := false


func _init() -> void:
	location_id = "kitchen"
	dialogue_file = "kitchen"


func _setup() -> void:
	ambient = Color(1.0, 0.93, 0.82)
	walk_rect = Rect2(img(150, 600), img(1950, 110))
	AudioDirector.play_music("music_drone")
	AudioDirector.play_ambience("amb_kitchen")

	aunt = add_character("aunt", "Тётя Лера", Color("8d7a96"), img(842, SEAT_Y), 620.0, true)
	aunt.facing = 1
	uncle = add_character("uncle", "Дядя Олег", Color("7a6150"), img(1420, SEAT_Y), 660.0, true)
	uncle.facing = -1
	uncle.sit_anchor = Vector2(90, 530)
	# Кольца звука — у рта: точки на холсте сидячего спрайта относительно сиденья.
	# Громкость зависит от расстояния до Миры; у рта ближе, чем раньше, — интенсивность
	# снижена (15→11, 11→9), чтобы пассивный ужин по-прежнему доходил ~до 80%, а не до Срыва.
	chew = add_trigger("chew", uncle, _mouth(uncle, Vector2(280, 295), Vector2(0, -255)), 11.0, 1600.0, Vector2(1.3, 2.4))
	slurp = add_trigger("slurp", aunt, _mouth(aunt, Vector2(265, 270), Vector2(0, -235)), 9.0, 1600.0, Vector2(4.0, 7.0))

	spawn_player(img(300, 650), 1)

	add_hotspot("door", "Дверь в коридор", img_rect(24, 17, 195, 640), img(230, 650), _on_door)
	add_hotspot("sink", "Раковина", img_rect(277, 358, 478, 570), img(380, 640), func(_i): DialogueManager.monologue(["Гора посуды. Звон тарелок — ещё один звук, который я ненавижу."]))
	add_hotspot("stove", "Плита", img_rect(570, 250, 744, 570), img(660, 640), func(_i): look("stove"))
	add_hotspot("window", "Окно", img_rect(923, 0, 1336, 300), null, func(_i): look("window"))
	add_hotspot("clock", "Часы", img_rect(1471, 22, 1591, 217), null, func(_i): look("clock"))
	add_hotspot("fridge", "Холодильник", img_rect(1613, 163, 1868, 575), img(1700, 640), func(_i): look("fridge"))
	add_hotspot("tv", "Телевизор", img_rect(1971, 11, 2150, 141), null, func(_i): look("tv"))
	add_hotspot("aunt", "Тётя Лера", img_rect(790, 215, 990, 560), img(820, 620), _on_aunt)
	add_hotspot("uncle", "Дядя Олег", img_rect(1215, 215, 1465, 560), img(1480, 620), _on_uncle)
	add_hotspot("seat", "Мой табурет", img_rect(1059, 420, 1184, 575), img(1121, 625), _on_seat)


## Точка рта для колец звука: по сидячему спрайту, если он есть, иначе запасное смещение.
func _mouth(c: GameCharacter, canvas_pt: Vector2, fallback: Vector2) -> Vector2:
	if not c.has_sit_sprite():
		return fallback
	var d := (canvas_pt - c.sit_anchor) * c.frame_scale()
	return Vector2(d.x * c.facing, d.y)


func _start() -> void:
	DialogueManager.start("kitchen/intro")


func _on_door(_item: String) -> void:
	if GameState.get_flag("dinner_done"):
		SceneRouter.goto("room")
	else:
		look("door_locked")


func _on_aunt(_item: String) -> void:
	if not at_dinner:
		look("aunt_pre")


func _on_uncle(_item: String) -> void:
	if not at_dinner:
		look("uncle_pre")


func _on_seat(_item: String) -> void:
	if GameState.get_flag("dinner_done"):
		DialogueManager.monologue(["Ужин закончился. Слава богу."])
		return
	at_dinner = true
	npcs_present = true
	player.seated = true
	player.facing = 1
	player.sit_scale = 1.1
	player.position = img(1123, MIRA_SEAT_Y)
	for id in ["seat", "aunt", "uncle", "door"]:
		hotspot(id).enabled = false
	DialogueManager.start("kitchen/dinner")


func on_dialogue_event(ev: Dictionary) -> void:
	var t: TriggerSource = {"chew": chew, "slurp": slurp}.get(ev.get("id", ""))
	if t == null:
		return
	match ev.type:
		"start_trigger": t.start()
		"stop_trigger": t.stop()


func on_dialogue_finished(id: String) -> void:
	match id:
		"kitchen/dinner":
			_leave_table()
			DialogueManager.start("kitchen/after_dinner")
		"kitchen/meltdown":
			GameState.set_flag("dinner_done")
			SceneRouter.goto("room")


func _leave_table() -> void:
	at_dinner = false
	npcs_present = false
	chew.stop()
	slurp.stop()
	player.seated = false
	player.position = img(1121, 640)
	GameState.set_flag("dinner_done")
	for h in hotspots:
		h.enabled = true


func on_meltdown() -> void:
	if not at_dinner:
		super()
		return
	chew.stop()
	slurp.stop()
	GameState.set_flag("meltdown_at_dinner")
	GameState.change_rel("aunt", -2)
	GameState.change_rel("uncle", -2)
	player.seated = false
	player.position = img(1121, 640)
	at_dinner = false
	npcs_present = false
	DialogueManager.start("kitchen/meltdown")
