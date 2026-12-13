## Дымовой прогон демо целиком (headless): godot --headless --path . -s res://tests/smoke.gd
## Аргумент "-- meltdown" — прогон со Срывом за ужином.
extends SceneTree

var root_ok := true
var want_meltdown := false


func _initialize() -> void:
	want_meltdown = "meltdown" in OS.get_cmdline_user_args()
	_run()


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _frames(n: int) -> void:
	for i in n:
		await process_frame


## Проходит текущий диалог: реплики кликом/ожиданием, выбор — первый вариант.
func _play_dialogue(timeout := 120.0) -> void:
	var dm = root.get_node("DialogueManager")
	var box = root.get_node("Overlay").dialogue
	var t := 0.0
	while dm.active and t < timeout:
		if box.mode == "line":
			box.handle_click(Vector2.ZERO)
		elif box.mode == "choices":
			dm.choose(box._choices[0], false)
		await _wait(0.05)
		t += 0.05
	if dm.active:
		print("FAIL: диалог %s не закончился" % dm.current_id)
		root_ok = false


func _loc() -> Node:
	return root.get_node("GameState").current_location


func _run() -> void:
	await _frames(3)
	Engine.time_scale = 8.0
	var gs = root.get_node("GameState")
	var router = root.get_node("SceneRouter")
	# Баланс меряем в обычном режиме, независимо от того, что сохранено в настройках игрока.
	root.get_node("Settings").care_mode = false
	gs.reset()
	router.goto("kitchen")
	await _wait(2.0)
	print("scene: ", current_scene.name)
	await _play_dialogue()                     # интро
	var k = _loc()
	if want_meltdown:
		root.get_node("Meltdown").model.level = 95.0
	k._on_seat("")
	var peak := [0.0]
	var md = root.get_node("Meltdown")
	var tick := func(): peak[0] = maxf(peak[0], md.level)
	process_frame.connect(tick)
	await _play_dialogue(200.0)                # ужин (или срыв)
	process_frame.disconnect(tick)
	print("dinner peak level=", peak[0], " stamina=", md.stamina)
	await _wait(3.0)
	if current_scene.name == "Kitchen":
		await _play_dialogue()                 # after_dinner
		k._on_door("")
	await _wait(3.0)
	print("scene: ", current_scene.name, " meltdowns=", gs.meltdowns, " heard=", gs.get_flag("alisa_missing_heard"))
	await _play_dialogue()                     # room/enter
	var r = _loc()
	r._on_drawer("")
	await _play_dialogue()
	r._on_umbrella("")
	await _play_dialogue()
	r._on_phone("")
	await _play_dialogue()
	await _wait(1.0)
	var mg = null
	for c in r.get_children():
		if c.has_signal("finished"):
			mg = c
	if mg == null:
		print("FAIL: мини-игра не открылась")
		root_ok = false
	else:
		for i in mg._sliders.size():
			mg._sliders[i].value = mg._targets[i]
		await _wait(3.0)
		print("minigame clarity=", mg.clarity())
		mg._close_btn.pressed.emit()
	await _wait(1.0)
	await _play_dialogue()                     # after_voice
	r._on_door("")
	await _play_dialogue()                     # room/to_yard — коридор
	await _wait(3.0)
	print("scene: ", current_scene.name)
	await _play_dialogue()                     # yard/enter
	var y = _loc()
	y.use_item_on_world("umbrella", y.keychain.global_position)
	print("keychain blocked by umbrella: ", y.keychain.is_blocked())
	await _play_dialogue()
	y._on_danya("")
	await _play_dialogue()
	y._on_clue("")
	await _play_dialogue()
	await _wait(3.0)
	print("scene: ", current_scene.name, " flags=", gs.flags)
	if current_scene.name != "Ending":
		root_ok = false
		print("FAIL: не дошли до финала")
	print("SMOKE ", "OK" if root_ok else "FAILED")
	quit(0 if root_ok else 1)
