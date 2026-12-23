## Прихожая (docs/chapter-1-design.md §4.2): кладовка со щитком, вешалка с ключами, входная дверь — выход из главы.
## Путь Б: Олег сидит у вешалки, пока Мира не выключит фонариком автомат зала на щитке в кладовке;
## тогда он уходит в кладовку (налево, прочь от Миры и двери).
## Координаты — пиксели арта assets/bg/hallway.png (1920×1072).
extends Location

var uncle: GameCharacter
## Ключи нарисованы на фоне: когда Мира их взяла — поверх кладём заплатку с пустым крючком.
const KEYS_PATCH := Rect2(575, 280, 95, 170)   # px фона, как "rect" в asset_manifest.json
var _keys_patch: Texture2D = AssetLoader.texture("bg/hallway_nokeys_patch.png")
var _keys_patch_under: Texture2D = AssetLoader.texture("bg/hallway_underside_nokeys_patch.png")
## Дверь кладовки на месте старого открытого щитка: заплатка поверх фона, всегда.
const PANTRY_PATCH := Rect2(0, 40, 335, 840)   # px фона, как "rect" в asset_manifest.json
const PANTRY_DOOR := Vector2(185, 985)         # куда уходит дядя
const RACK_SPOT := Vector2(520, 1035)          # куда отходит Мира после щитка: ближе к камере, чем путь Олега
var _pantry_patch: Texture2D = AssetLoader.texture("bg/hallway_pantry_patch.png")
var _pantry_patch_under: Texture2D = AssetLoader.texture("bg/hallway_underside_pantry_patch.png")


func _init() -> void:
	location_id = "hallway"
	dialogue_file = "hallway"


func _setup() -> void:
	ambient = Color(0.62, 0.6, 0.68) if GameState.get_flag("fuse_off") else Color(1.0, 0.9, 0.8)
	walk_rect = img_rect(40, 905, 1700, 1050)
	AudioDirector.play_music("music_drone")
	AudioDirector.play_ambience("amb_room")

	var spots := {"room": img(1535, 970), "bathroom": img(1285, 970), "kitchen": img(1650, 975)}
	spawn_player(spots.get(GameState.entry, img(1535, 970)), -1 if GameState.entry != "bathroom" else 1)

	if _uncle_guards():
		uncle = add_character("uncle", "Дядя Олег", Color("7a6150"), img(560, 985), 640.0)
		uncle.facing = 1

	add_hotspot("fusebox", "Кладовка (щиток)", img_rect(50, 190, 330, 850), img(200, 970), _on_fusebox)
	add_hotspot("rack", "Вешалка с ключами", img_rect(340, 240, 668, 700), img(470, 970), _on_rack)
	add_hotspot("shoes", "Обувная полка", img_rect(370, 725, 660, 885), img(520, 970), func(i): _look_or_reject(i, "shoes"))
	add_hotspot("front", "Входная дверь", img_rect(680, 190, 1032, 850), img(860, 970), _on_front)
	add_hotspot("mirror", "Зеркало", img_rect(1050, 275, 1175, 470), img(1110, 970), _on_mirror)
	add_hotspot("rotary", "Телефон", img_rect(1050, 490, 1180, 615), img(1110, 970), func(i): _look_or_reject(i, "rotary"))
	add_hotspot("bathroom", "В ванную", img_rect(1185, 75, 1388, 850), img(1285, 970), func(i): _go(i, "bathroom"))
	add_hotspot("room", "В мою комнату", img_rect(1418, 185, 1652, 850), img(1535, 970), func(i): _go(i, "room"))
	add_hotspot("kitchen", "На кухню", img_rect(1700, 100, 1900, 900), img(1650, 975), func(i): _go(i, "kitchen"))
	if uncle:
		add_hotspot("uncle", "Дядя Олег", Rect2(uncle.position - Vector2(130, 600), Vector2(260, 600)), null,
			func(i): _look_or_reject(i, "uncle_guard"))


func _start() -> void:
	if not GameState.get_flag("dinner_done") and not GameState.get_flag("dinner_called"):
		GameState.set_flag("dinner_called")
		DialogueManager.start("hallway/call")
	elif uncle and not GameState.get_flag("uncle_guard_seen"):
		GameState.set_flag("uncle_guard_seen")
		DialogueManager.start("hallway/uncle_guard")
	elif GameState.get_flag("fuse_off") and not GameState.has_item("keys"):
		look("fuse_done")   # Олег всё ещё в кладовке: мир помнит, куда он ушёл


func _uncle_guards() -> bool:
	return GameState.get_flag("dinner_done") and Chapter1Rules.uncle_guards(
		str(GameState.get_flag("dinner_outcome")), GameState.get_flag("fuse_off"))


func _look_or_reject(item: String, key: String) -> void:
	if not reject_item(item):
		look(key)


func _go(item: String, to: String) -> void:
	if reject_item(item):
		return
	SceneRouter.goto(to, "hallway")


func _on_fusebox(item: String) -> void:
	if item != "" and item != "flashlight":
		reject_item(item)
		return
	if GameState.get_flag("fuse_off"):
		look("fuse_done")
		return
	if not uncle:
		look("fusebox")   # свет есть, Олег не мешает — нечего тут трогать
		return
	if not GameState.has_item("flashlight"):
		look("fuse_dark")
		return
	if item != "flashlight":
		look("fuse_need_light")
		return
	GameState.select_item("")
	# Олег сидит в трёх шагах: Мира лезет в кладовку под предлогом, иначе он бы её заподозрил.
	if not GameState.get_flag("pantry_excuse"):
		GameState.set_flag("pantry_excuse")
		DialogueManager.start("hallway/pantry_excuse")
		await DialogueManager.ended
	if await open_closeup(preload("res://minigames/fusebox.gd")):
		_fuse_off()


func _fuse_off() -> void:
	GameState.set_flag("fuse_off")
	ambient = Color(0.62, 0.6, 0.68)
	# Мира в темноте отходит к вешалке — Олег пройдёт в кладовку у неё за спиной.
	player.walk_to(img(RACK_SPOT.x, RACK_SPOT.y))
	DialogueManager.start("hallway/fuse_off")


func _on_rack(item: String) -> void:
	if reject_item(item):
		return
	if GameState.has_item("keys"):
		look("keys_after")
		return
	var why := Chapter1Rules.keys_block(GameState.get_flag("dinner_done"),
		str(GameState.get_flag("dinner_outcome")), GameState.get_flag("fuse_off"))
	match why:
		"dinner":
			DialogueManager.start("hallway/keys_block")
		"uncle":
			DialogueManager.start("hallway/uncle_guard")
		_:
			GameState.add_item("keys")
			GameState.set_flag("keys_taken")
			DialogueManager.start("hallway/keys")


func _on_front(item: String) -> void:
	if item != "" and item != "keys":
		reject_item(item)
		return
	if not GameState.has_item("keys"):
		look("front_locked")
		return
	GameState.select_item("")
	DialogueManager.start("hallway/exit")


func _on_mirror(item: String) -> void:
	if reject_item(item):
		return
	look("mirror_bad" if Meltdown.level >= MeltdownModel.UI_BREAK else "mirror")


func on_dialogue_finished(id: String) -> void:
	match id:
		"hallway/fuse_off":
			if uncle:
				hotspot("uncle").enabled = false
				var u := uncle
				uncle = null
				# В кладовку, к щитку: налево, прочь от входной двери.
				u.walking = true
				u.facing = -1
				var to := img(PANTRY_DOOR.x, PANTRY_DOOR.y)
				var tw := create_tween()
				tw.tween_property(u, "position", to, absf(u.position.x - to.x) / 260.0)
				tw.tween_callback(func(): u.walking = false)
				tw.tween_property(u, "self_modulate:a", 0.0, 0.4)   # modulate занят тонировкой
				tw.tween_callback(u.queue_free)
		"hallway/exit":
			GameState.set_flag("chapter1_done")
			SceneRouter.goto("ending")


func draw_decor(c: CanvasItem) -> void:
	_patch(c, PANTRY_PATCH, _pantry_patch, _pantry_patch_under)
	if GameState.has_item("keys") or GameState.get_flag("keys_taken"):
		_patch(c, KEYS_PATCH, _keys_patch, _keys_patch_under)


func _patch(c: CanvasItem, px: Rect2, tex: Texture2D, under: Texture2D) -> void:
	var r := img_rect(px.position.x, px.position.y, px.end.x, px.end.y)
	if tex:
		c.draw_texture_rect(tex, r, false)
	if under and Meltdown.underside > 0.01:
		c.draw_texture_rect(under, r, false, Color(1, 1, 1, Meltdown.underside))
