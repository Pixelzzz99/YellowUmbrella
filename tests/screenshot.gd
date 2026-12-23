## Снимки экрана Главы 1 для визуальной проверки:
## godot --path . -s res://tests/screenshot.gd -- <out_dir>
extends SceneTree

var out := ""


func _initialize() -> void:
	_run()


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("saved ", name)


func _wait(s: float) -> void:
	await create_timer(s).timeout


func _scene(path: String, entry := "") -> Node:
	root.get_node("DialogueManager").abort()
	root.get_node("GameState").entry = entry
	change_scene_to_file(path)
	await _wait(1.5)
	root.get_node("DialogueManager").abort()
	await _wait(0.2)
	return root.get_node("GameState").current_location


func _run() -> void:
	out = OS.get_cmdline_user_args()[0]
	await process_frame
	await process_frame
	var gs = root.get_node("GameState")
	var md = root.get_node("Meltdown")
	var dm = root.get_node("DialogueManager")
	var ov = root.get_node("Overlay")
	gs.reset()
	md.reset(10.0)
	ov.set_gameplay(true)

	var r = await _scene("res://scenes/room.tscn")
	r.player.position = r.img(900, 975)
	await _shot("c1_room")
	dm.start("room/enter")
	await _wait(1.0)
	await _shot("c1_room_intro")
	dm.abort()
	r._danya_sms()
	await _wait(0.5)
	await _shot("c1e_room_phone_blink")
	r._on_phone("")
	await _wait(0.4)
	var ph = r.get_children().filter(func(c): return c.has_method("open_chat"))[0]
	await _shot("c1b_phone_list")
	ph.open_chat("danya")
	await _wait(0.3)
	await _shot("c1c_phone_danya")
	ph.reply("warm")
	await _wait(0.4)
	await _shot("c1c2_phone_danya_typing")
	await _wait(1.4)
	await _shot("c1c3_phone_danya_answered")
	ph.back()
	ph.open_chat("alisa")
	await _wait(0.3)
	await _shot("c1d_phone_alisa")
	gs.set_flag("dinner_done")
	ph.play_voice()
	await _wait(0.4)
	await _shot("c1d2_phone_alisa_broken")
	await _wait(1.6)
	dm.abort()
	gs.set_flag("dinner_done", false)
	for f in ["danya_sms", "danya_read", "danya_answered", "danya_reply", "DanyaHasThermos", "Branch3_DanyaScore"]:
		gs.set_flag(f, false)
	for id in ["batteries", "flashlight", "rag", "wrench", "hairpin", "bracelet", "note", "keys"]:
		gs.add_item(id)
	ov.hud.toggle_inventory(true)
	await _wait(0.8)
	await _shot("c2_inventory")
	ov.hud.toggle_inventory(false)
	gs.set_flag("photo_seen")
	gs.set_flag("faucet_seen")
	gs.set_flag("danya_sms")
	gs.set_flag("HeardPark")
	ov.notebook.open()
	await _wait(0.3)
	await _shot("c3_notebook")
	ov.notebook.close()

	r._on_box("")
	await _wait(0.3)
	dm.abort()
	await _wait(0.8)
	await _shot("c4_code_box")
	for c in r.get_children():
		if c.has_method("close") and c.has_signal("finished") and not c.is_queued_for_deletion():
			c.close(false)
	r._on_wardrobe("")
	await _wait(1.6)
	await _shot("c5_breathing")
	for c in r.get_children():
		if c.has_method("close") and c.has_signal("finished") and not c.is_queued_for_deletion():
			c.close(false)

	var h = await _scene("res://scenes/hallway.tscn", "room")
	await _shot("c6_hallway")
	gs.set_flag("dinner_done")
	gs.set_flag("dinner_outcome", "B2")
	h = await _scene("res://scenes/hallway.tscn", "kitchen")
	await _shot("c7_hallway_uncle")
	h.uncle.walking = true
	gs.set_flag("keys_taken")
	await _wait(0.35)
	await _shot("c7b_uncle_walk_keys_taken")
	h.uncle.walking = false
	gs.set_flag("keys_taken", false)
	h.player.position = h.img(200, 970)
	h._on_fusebox("flashlight")
	await _wait(0.3)
	await _shot("c7e_pantry_excuse")
	dm.abort()
	await _wait(0.6)
	root.get_node("VCursor").set_process(false)
	root.get_node("VCursor").pos = Vector2(1045, 560)
	await _wait(0.3)
	await _shot("c8_fusebox")
	root.get_node("VCursor").set_process(true)
	for c in h.get_children():
		if c.has_method("close") and c.has_signal("finished") and not c.is_queued_for_deletion():
			c.close(false)
	await _wait(0.3)
	h._fuse_off()
	dm.abort()
	await _wait(1.2)
	h.on_dialogue_finished("hallway/fuse_off")
	await _wait(0.9)
	await _shot("c7d_uncle_to_pantry")

	var b = await _scene("res://scenes/bathroom.tscn", "hallway")
	await _shot("c9_bathroom")
	b._on_faucet("wrench")
	await _wait(1.5)
	await _shot("c10_catch_drop")

	gs.set_flag("dinner_done", false)
	gs.set_flag("dinner_outcome", false)
	var k = await _scene("res://scenes/kitchen.tscn", "hallway")
	k._on_seat("")
	await _wait(0.3)
	dm.abort()
	md.model.level = 5.0
	await _wait(0.6)
	await _shot("c10b_dinner_calm")
	k.chew.start()
	md.model.level = 72.0
	dm.start("kitchen/dinner")
	await _wait(0.2)
	dm.abort()
	dm.start_data({"start": "a", "nodes": {"a": {"choices": [
		{"text": "Извини, тёть Лер. Я просто переживаю за Алису.", "distorted": "ЗАТКНИСЬ И ПЕРЕСТАНЬ ХЛЮПАТЬ!", "next": "a"},
		{"text": "(Промолчать)", "next": "a"}]}}}, "t")
	await _wait(2.4)
	await _shot("c11_dinner_72")
	dm.abort()
	root.get_node("AudioDirector").set_cassette(true)
	await _wait(0.5)
	await _shot("c12_dinner_headphones")
	root.get_node("AudioDirector").set_cassette(false)
	quit()
