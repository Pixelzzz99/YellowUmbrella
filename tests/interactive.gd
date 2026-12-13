## Интерактивная проверка реальным вводом (окно обязательно, не headless):
##   godot --path . -s res://tests/interactive.gd -- <папка_для_скриншотов>
## Двигает настоящую мышь (warp) и шлёт клики/клавиши через Input — весь путь как у игрока.
extends SceneTree

var out := ""
var ok := true


func _initialize() -> void:
	out = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else ""
	_run()


func expect(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		ok = false


func _wait(s: float) -> void:
	await create_timer(s).timeout


func _shot(name: String) -> void:
	if out == "":
		return
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(out.path_join(name + ".png"))


## Позиция в координатах вьюпорта (1920×1080) → окно.
func _to_window(vp: Vector2) -> Vector2:
	return root.get_final_transform() * vp


func _move(vp: Vector2) -> void:
	root.warp_mouse(vp)
	var e := InputEventMouseMotion.new()
	e.position = _to_window(vp)
	e.global_position = e.position
	Input.parse_input_event(e)
	await process_frame
	await process_frame


func _click(vp: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	await _move(vp)
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = button
		e.pressed = pressed
		e.position = _to_window(vp)
		e.global_position = e.position
		Input.parse_input_event(e)
		await process_frame
	await process_frame


func _key(k: Key) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.keycode = k
		e.pressed = pressed
		Input.parse_input_event(e)
		await process_frame


func _world_to_screen(loc: Node2D, w: Vector2) -> Vector2:
	return loc.get_canvas_transform() * w


## Проходит текущий диалог кликами: реплики — клик в любом месте, выбор — клик по варианту index.
func _click_through(choice_index := 0, timeout := 60.0) -> void:
	var dm = root.get_node("DialogueManager")
	var box = root.get_node("Overlay").dialogue
	var t := 0.0
	while dm.active and t < timeout:
		if box.mode == "line":
			await _click(Vector2(960, 900))
		elif box.mode == "choices":
			var labels: Array = box._choice_labels
			var l: Label = labels[min(choice_index, labels.size() - 1)]
			await _click(l.get_global_rect().get_center())
		await _wait(0.08)
		t += 0.08


func _run() -> void:
	await process_frame
	await process_frame
	var gs = root.get_node("GameState")
	var vc = root.get_node("VCursor")
	var dm = root.get_node("DialogueManager")
	var router = root.get_node("SceneRouter")

	# --- координаты мыши: вьюпорт ↔ окно
	await _move(Vector2(960, 540))
	await _wait(0.2)
	var mp: Vector2 = root.get_mouse_position()
	expect(mp.distance_to(Vector2(960, 540)) < 3.0, "мышь во вьюпорте совпадает с warp (%s)" % mp)

	# --- двор: мизокинезия
	gs.reset()
	gs.add_item("umbrella")
	router.goto("yard")
	await _wait(2.5)
	await _click_through()
	var y = gs.current_location
	expect(y != null and y.name == "Yard", "загрузился двор")
	var clue_w: Vector2 = y.hotspot("clue").rect.get_center()
	# камера следует за Мирой — подходим ближе, чтобы гаражи были в кадре
	y.player.position = Vector2(1250, 950)
	await _wait(1.5)
	var clue_s := _world_to_screen(y, clue_w)
	var key_s: Vector2 = y.keychain.get_global_transform_with_canvas().origin
	await _move(clue_s)
	await _wait(1.5)
	var pull: Vector2 = vc.pull_offset
	print("     pull=%s len=%.0f, к брелку: %s" % [pull, pull.length(), (key_s - clue_s).normalized()])
	expect(pull.length() > 40.0, "брелок тянет курсор у улики (%.0f px)" % pull.length())
	expect(pull.normalized().dot((key_s - clue_s).normalized()) > 0.5, "тянет в сторону брелка")
	await _shot("i1_yard_pull")

	# --- клик ДО ширмы почти всегда промахивается мимо улики
	var hover_before: String = y.hovered_title()
	print("     под курсором при прицеле в улику: '%s'" % hover_before)

	# --- ставим зонт кликом на брелок (раньше клик съедал хотспот Дани)
	gs.select_item("umbrella")
	await _click(key_s)
	await _wait(0.3)
	expect(y.umbrella != null and is_instance_valid(y.umbrella), "зонт поставлен кликом на брелок")
	expect(y.keychain.is_blocked(), "зонт закрывает брелок")
	expect(not gs.has_item("umbrella"), "зонт ушёл из инвентаря")
	await _click_through()
	await _move(clue_s)
	await _wait(2.0)
	expect(vc.pull_offset.length() < 6.0, "под зонтом курсор не тянет (%.1f px)" % vc.pull_offset.length())
	expect(y.hovered_title() == "Что-то блестит", "курсор попадает в улику")
	await _shot("i2_yard_umbrella")

	# --- улика без разговора с Даней → подсказка; разговор с признанием; улика → финал
	await _click(clue_s)
	await _wait(2.5)
	expect(dm.active, "клик по улике до разговора даёт реплику")
	await _click_through()
	await _click(_world_to_screen(y, y.hotspot("danya").rect.get_center()))
	await _wait(2.5)
	expect(dm.active and dm.current_id == "yard/danya", "клик по Дане начинает диалог")
	await _click_through(0)
	expect(gs.get_flag("confessed_to_danya"), "выбор «признаться» сработал кликом")
	expect(not y.click.active, "Даня перестал прочищать горло после признания")

	# --- пауза
	await _key(KEY_ESCAPE)
	await _wait(0.3)
	expect(paused, "Esc ставит паузу")
	await _shot("i3_pause")
	var pm = root.get_node("Overlay").pause
	var resume_btn: Button = pm._root.get_child(0).get_child(1)
	expect(resume_btn.get_global_rect().intersects(Rect2(0, 0, 1920, 1080)), "кнопки паузы на экране (%s)" % resume_btn.get_global_rect())
	await _click(resume_btn.get_global_rect().get_center())
	await _wait(0.3)
	expect(not paused, "«Продолжить» снимает паузу кликом")

	# --- кассета Tab
	await _key(KEY_TAB)
	await _wait(0.2)
	expect(root.get_node("AudioDirector").cassette_on, "Tab включает кассету")
	await _key(KEY_TAB)

	await _click(_world_to_screen(y, clue_w))
	await _wait(3.0)
	await _click_through()
	await _wait(3.5)
	expect(current_scene.name == "Ending", "после улики — финальный экран")
	await _shot("i4_ending")

	print("INTERACTIVE ", "OK" if ok else "FAILED")
	quit(0 if ok else 1)
