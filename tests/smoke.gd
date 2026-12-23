## Сквозной прогон Главы 1 (headless): godot --headless --path . -s res://tests/smoke.gd
## Аргументы после "--": "b2" — Срыв за ужином и путь Б через щиток; "b1" — наушники за ужином.
## Без аргумента — путь А со всеми побочными квестами.
extends SceneTree

var ok := true
var mode := "a"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	mode = args[0] if args.size() > 0 else "a"
	_run()


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func fail(msg: String) -> void:
	ok = false
	print("FAIL: ", msg)


func expect(cond: bool, msg: String) -> void:
	if not cond:
		fail(msg)


## Проходит текущий диалог. picks — по очереди для каждого выбора: подстрока нужного варианта.
func _play(picks: Array = [], timeout := 150.0) -> void:
	var dm = root.get_node("DialogueManager")
	var box = root.get_node("Overlay").dialogue
	var t := 0.0
	await _frames(2)
	while dm.active and t < timeout:
		if box.mode == "line":
			box.handle_click(Vector2.ZERO)
		elif box.mode == "choices":
			var choice: Dictionary = box._choices[0]
			if not picks.is_empty():
				var want: String = picks.pop_front()
				for c in box._choices:
					if want in c.get("text", ""):
						choice = c
			dm.choose(choice, false)
		await _wait(0.05)
		t += 0.05
	if dm.active:
		fail("диалог %s не закончился" % dm.current_id)


func _loc() -> Node:
	return root.get_node("GameState").current_location


func _closeup() -> Node:
	for c in _loc().get_children():
		if c.has_signal("finished"):
			return c
	return null


func _go(target: String) -> void:
	await _wait(3.0)
	expect(current_scene.name == target, "ожидалась сцена %s, а не %s" % [target, current_scene.name])
	await _play()


func _run() -> void:
	await _frames(3)
	Engine.time_scale = 8.0
	var gs = root.get_node("GameState")
	var md = root.get_node("Meltdown")
	root.get_node("Settings").care_mode = false
	gs.reset()
	md.reset(10.0)
	expect(gs.battery == 25.0 and md.level == 10.0, "старт: заряд 25%, Шкала 10%")
	root.get_node("SceneRouter").goto("room")
	await _go("Room")                                   # room/enter

	# --- Комната
	var r = _loc()
	r._on_alarm("")
	await _play()
	expect(gs.has_item("batteries") and not r.tick.active, "батарейки из будильника, тиканье стихло")
	root.get_node("Overlay").hud.inv_open = true
	root.get_node("Overlay").hud.handle_click(root.get_node("Overlay").hud._slot_rect(0).get_center())
	expect(absf(gs.battery - 90.0) < 1.0 and not gs.has_item("batteries"), "батарейки в плеере: 25% + 65%")
	r._on_nightstand("")
	await _play()
	r._on_photo("")
	await _play()
	r._on_window("")
	await _play()
	expect(not gs.get_flag("danya_sms"), "окно больше не ускоряет сообщение Дани")
	r._sms_t = 0.5
	await _wait(1.0)
	expect(gs.get_flag("danya_sms") and r.phone_blinking(), "сообщение Дани пришло, телефон мигает")

	r._on_phone("")
	await _wait(0.3)
	var ph = _closeup()
	expect(ph != null and ph.has_method("open_chat"), "телефон открылся крупным планом")
	ph.open_chat("alisa")
	ph.play_voice()
	await _wait(0.3)
	await _play()
	await _wait(0.5)
	var mg = _closeup()
	if mg == null:
		fail("«Голосовое» не открылось")
	else:
		for i in mg._sliders.size():
			mg._sliders[i].value = mg._targets[i]
		await _wait(3.0)
		mg._close_btn.pressed.emit()
	await _wait(0.5)
	await _play()
	expect(gs.get_flag("HeardMax"), "голосовое ≥80% → HeardMax")
	r._on_phone("")
	await _wait(0.3)
	ph = _closeup()
	ph.open_chat("danya")
	expect(not r.phone_blinking(), "чат Дани открыт — телефон больше не мигает")
	ph.reply("warm")
	ph.reply("dry")   # второй ответ не принимается
	await _wait(1.6)
	ph.close(false)
	await _wait(0.3)
	expect(gs.get_flag("Branch3_DanyaScore") == 1 and gs.get_flag("DanyaHasThermos"), "тёплый ответ Дане")
	expect(gs.get_flag("danya_reply") == "warm", "ответ Дане запомнен")

	r._on_box("")
	await _play()
	await _wait(0.5)
	mg = _closeup()
	if mg == null:
		fail("шкатулка не открылась")
	else:
		mg.digits = [1, 4, 6]
		mg._click(mg.pt(1085, 640), MOUSE_BUTTON_LEFT)
		await _wait(2.0)
	await _play()
	expect(gs.has_item("bracelet") and gs.get_flag("Branch2_AliceScore") == 1, "шкатулка 1-4-7: фенька, Branch2 +1")

	r._on_door("")
	await _go("Hallway")                                # hallway/call
	var h = _loc()
	h._on_rack("")
	await _play()
	expect(not gs.has_item("keys"), "до ужина ключи не взять")

	# --- Ванная (путь А — со всеми побочками)
	if mode == "a":
		h._go("", "bathroom")
		await _go("Bathroom")
		var b = _loc()
		b._on_faucet("")
		await _play()
		b._on_rack("")
		await _play()
		b._on_cabinet("")
		await _play()
		expect(gs.has_item("rag") and gs.has_item("wrench") and gs.get_flag("HasHairpin"), "тряпка, ключ, заколка")
		b._on_faucet("rag")
		await _play()
		expect(absf(b.drip.factor - 0.5) < 0.01, "тряпка глушит кран вдвое")
		b._on_faucet("wrench")
		await _wait(0.5)
		mg = _closeup()
		if mg == null:
			fail("«Поймай каплю» не открылась")
		else:
			mg.turns = 2
			mg._angle_acc = TAU - 0.001
			mg._holding = true
			mg._last_angle = (VCursorPos() - mg.pt(965, 140)).angle()
			mg.close(true)
		await _wait(0.5)
		await _play()
		expect(gs.get_flag("FaucetFixed") and not b.drip.active, "кран починен")
		b._on_door("")
		await _go("Hallway")
		h = _loc()

	# --- Кухня, ужин
	h._go("", "kitchen")
	await _go("Kitchen")                                # kitchen/intro
	var k = _loc()
	if mode == "b2":
		md.model.level = 95.0
	k._on_seat("")
	var peak := [0.0]
	var track := func(): peak[0] = maxf(peak[0], md.level)
	process_frame.connect(track)
	if mode == "b1":
		await _wait(1.0)
		root.get_node("AudioDirector").set_cassette(true)
		await _wait(4.0)
	await _play([], 200.0)
	process_frame.disconnect(track)
	print("dinner peak=%.1f stamina=%.1f outcome=%s" % [peak[0], md.stamina, gs.get_flag("dinner_outcome")])
	await _wait(1.0)
	await _play()                                       # after_* (или meltdown → after_*)
	await _play()
	var want: String = {"a": "A", "b1": "B1", "b2": "B2"}[mode]
	expect(gs.get_flag("dinner_outcome") == want, "исход ужина %s (получили %s)" % [want, gs.get_flag("dinner_outcome")])
	expect(gs.get_flag("Branch1_FamilyScore") == {"a": 2, "b1": -1, "b2": -2}[mode], "Branch1 по исходу")
	if mode == "a":
		expect(gs.get_flag("HeardPark") and gs.get_flag("HeardPolice"), "улики ужина услышаны")
	if mode == "b2":
		expect(gs.meltdowns == 1 and gs.guilt, "Срыв: MeltdownCount 1 и «Чувство вины»")

	k._on_door("")
	await _go("Hallway")
	h = _loc()
	if mode != "a":
		expect(h.uncle != null, "путь Б: Олег у вешалки")
		h._on_rack("")
		await _play()
		expect(not gs.has_item("keys"), "путь Б: ключи под охраной")
		h.player.position = h.img(200, 970)              # Мира подошла к кладовке
		h._on_fusebox("flashlight")
		expect(root.get_node("DialogueManager").active, "у кладовки Олег спрашивает, куда она лезет")
		await _play()                                   # «Тётя тряпку для пола просила»
		await _wait(0.5)
		mg = _closeup()
		if mg == null:
			fail("щиток не открылся")
		else:
			mg._click(mg.pt(1160, 612), MOUSE_BUTTON_LEFT)   # не тот
			expect(not gs.get_flag("fuse_off"), "чужой автомат не помогает")
			mg._click(mg.pt(1045, 612), MOUSE_BUTTON_LEFT)   # зал и коридор
			await _wait(1.5)
		await _play()
		await _wait(1.0)
		expect(gs.get_flag("fuse_off") and h.uncle == null, "щиток: Олег ушёл")
		expect(absf(h.player.position.x - h.img(h.RACK_SPOT.x, 0).x) < 30.0, "Мира отошла к вешалке, Олег прошёл за спиной")
	h._on_rack("")
	await _play()
	expect(gs.has_item("keys"), "ключи взяты")
	h._on_front("keys")
	await _play()
	await _wait(3.0)
	print("scene: ", current_scene.name, " exit=", gs.exit_flags())
	expect(current_scene.name == "Ending", "дошли до конца главы")
	print("SMOKE[%s] " % mode, "OK" if ok else "FAILED")
	quit(0 if ok else 1)


func VCursorPos() -> Vector2:
	return root.get_node("VCursor").pos
