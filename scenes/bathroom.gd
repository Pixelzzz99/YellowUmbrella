## Ванная (docs/chapter-1-design.md §4.3, §3.1): капающий кран — триггер и Магнит.
## Тряпка глушит его вдвое, гаечный ключ → «Поймай каплю» → FaucetFixed.
## Координаты — пиксели арта assets/bg/bathroom.png (1920×1072).
extends Location

var drip: TriggerSource
var faucet_magnet: MisokinesisSource
## Магнит крана: базовая сила и рывок на каждой капле (курсор дёргается в ритм).
const MAGNET_RADIUS := 520.0
const MAGNET_STRENGTH := 0.7
const DROP_KICK := 1.6
const KICK_DECAY := 0.4
var _kick := 0.0


func _init() -> void:
	location_id = "bathroom"
	dialogue_file = "bathroom"


func _setup() -> void:
	ambient = Color(0.96, 0.92, 0.86)
	walk_rect = img_rect(140, 1000, 1820, 1062)
	AudioDirector.play_music("music_drone")
	AudioDirector.play_ambience("amb_room")

	var tap := Node2D.new()
	tap.position = img(992, 600)
	add_child(tap)
	drip = add_trigger("drip", tap, Vector2.ZERO, 6.0, 0.0, Vector2(1.2, 2.0))
	faucet_magnet = MisokinesisSource.new()
	faucet_magnet.radius = MAGNET_RADIUS
	faucet_magnet.strength = MAGNET_STRENGTH
	faucet_magnet.swirl = 14.0
	faucet_magnet.draw_visual = false
	tap.add_child(faucet_magnet)
	_update_faucet()

	spawn_player(img(300, 1030), 1)

	add_hotspot("door", "В прихожую", img_rect(90, 35, 400, 990), img(260, 1030), _on_door)
	add_hotspot("rack", "Сушилка", img_rect(415, 225, 810, 590), img(610, 1030), _on_rack)
	add_hotspot("mirror", "Зеркало", img_rect(860, 155, 1110, 455), img(985, 1030), _on_mirror)
	add_hotspot("cabinet", "Шкафчик под раковиной", img_rect(820, 715, 1170, 1000), img(985, 1030), _on_cabinet)
	add_hotspot("faucet", "Кран", img_rect(830, 500, 1145, 715), img(985, 1030), _on_faucet)
	add_hotspot("bath", "Ванна", img_rect(1265, 60, 1890, 1030), img(1500, 1030), func(i): _look_or_reject(i, "bath"))


func _update_faucet() -> void:
	var fixed: bool = GameState.get_flag("FaucetFixed")
	if fixed:
		drip.stop()
	elif not drip.active:
		drip.start()
	drip.factor = 0.5 if GameState.get_flag("faucet_rag") else 1.0
	faucet_magnet.active = not fixed
	faucet_magnet.strength = MAGNET_STRENGTH * drip.factor


func _process(dt: float) -> void:
	super(dt)
	if drip.is_sounding():
		_kick = 1.0
	else:
		_kick = maxf(0.0, _kick - dt / KICK_DECAY)
	faucet_magnet.strength = MAGNET_STRENGTH * drip.factor * (1.0 + (DROP_KICK - 1.0) * _kick)


func _look_or_reject(item: String, key: String) -> void:
	if not reject_item(item):
		look(key)


func _on_door(item: String) -> void:
	if reject_item(item):
		return
	SceneRouter.goto("hallway", "bathroom")


func _on_rack(item: String) -> void:
	if reject_item(item):
		return
	if GameState.get_flag("rag_taken"):
		look("rack_empty")
	else:
		GameState.set_flag("rag_taken")
		GameState.add_item("rag")
		look("rack")


func _on_cabinet(item: String) -> void:
	if reject_item(item):
		return
	if GameState.get_flag("cabinet_taken"):
		look("cabinet_empty")
	else:
		GameState.set_flag("cabinet_taken")
		GameState.add_item("wrench")
		GameState.add_item("hairpin")
		DialogueManager.start("bathroom/cabinet")


func _on_faucet(item: String) -> void:
	if GameState.get_flag("FaucetFixed"):
		if not reject_item(item):
			look("faucet_fixed")
		return
	match item:
		"rag":
			GameState.select_item("")
			GameState.remove_item("rag")
			DialogueManager.start("bathroom/rag")
		"wrench":
			GameState.select_item("")
			if await open_closeup(preload("res://minigames/catch_drop.gd")):
				GameState.remove_item("wrench")
				DialogueManager.start("bathroom/fixed")
		"":
			if not GameState.get_flag("faucet_seen"):
				DialogueManager.start("bathroom/faucet_first")
			else:
				look("faucet_rag" if GameState.get_flag("faucet_rag") else "faucet")
		_:
			reject_item(item)


func _on_mirror(item: String) -> void:
	if reject_item(item):
		return
	if Meltdown.level >= MeltdownModel.UI_BREAK:
		look("mirror_bad")
	elif Meltdown.model.is_low_stamina():
		look("mirror_tired")
	else:
		look("mirror")


func on_dialogue_finished(id: String) -> void:
	if id in ["bathroom/rag", "bathroom/fixed"]:
		_update_faucet()
