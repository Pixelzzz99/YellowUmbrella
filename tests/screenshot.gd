## Снимки экрана для визуальной проверки: godot --path . -s res://tests/screenshot.gd -- <out_dir>
extends SceneTree

func _initialize() -> void:
	_run()

func _shot(out: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("saved ", name)

func _wait(s: float) -> void:
	await create_timer(s).timeout

func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	await process_frame
	await process_frame
	change_scene_to_file("res://scenes/start_menu.tscn")
	await _wait(1.0)
	await _shot(out, "01_menu")
	root.get_node("GameState").reset()
	change_scene_to_file("res://scenes/kitchen.tscn")
	await _wait(1.5)
	await _shot(out, "02_kitchen_intro")
	var dm = root.get_node("DialogueManager")
	dm.abort()
	var k = root.get_node("GameState").current_location
	k._on_seat("")
	await _wait(0.5)
	dm.abort()
	dm.start("kitchen/dinner")
	var md = root.get_node("Meltdown")
	md.model.level = 30.0
	k.chew.start()
	await _wait(2.5)
	await _shot(out, "03_dinner_30")
	md.model.level = 78.0
	dm.abort(); dm.start_data({"start":"a","nodes":{"a":{"choices":[{"text":"Нормально.","next":"a"},{"text":"Можно я поем у себя?","distorted":"Можно вы будете жевать ПОТИШЕ?!","next":"a"}]}}}, "t")
	await _wait(1.2)
	await _shot(out, "04_dinner_78_underside")
	root.get_node("AudioDirector").set_cassette(true)
	dm.abort(); dm.start("kitchen/dinner"); 
	await _wait(0.1)
	dm.abort(); dm.start_data({"start":"a","nodes":{"a":{"speaker":"aunt","text":"Кстати. Звонила мать этой твоей Алисы."}}}, "t")
	await _wait(1.5)
	await _shot(out, "05_cassette")
	root.get_node("AudioDirector").set_cassette(false)
	dm.abort()
	md.model.level = 0.0
	change_scene_to_file("res://scenes/room.tscn")
	await _wait(1.5)
	await _shot(out, "06_room")
	dm.abort()
	root.get_node("GameState").add_item("umbrella")
	change_scene_to_file("res://scenes/yard.tscn")
	await _wait(1.5)
	dm.abort()
	await _wait(0.3)
	await _shot(out, "07_yard")
	quit()
