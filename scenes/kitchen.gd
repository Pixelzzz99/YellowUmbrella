## Кухня и мини-игра «Ужин за стеклом» (docs/chapter-1-design.md §5.1).
## Олег каждые 1,5–2,2 с — вспышка ЧАВК/СЁРБ/ДЗИНЬ/ХЛЮП и тряска камеры; Лера цокает;
## через стену капает кран, если его не починили. Вокруг тарелки Олега — Магнит.
## Исходы: А (выдержала), Б1 (не сняла наушники за 3 с), Б2 (красная реплика или Срыв).
extends Location

# Фон кухни пустой: стол и табуреты — отдельные слои, ставятся кодом (_layout).
const FLOOR_Y := 585.0          # пол под столом и табуретами Леры/Олега (px фона)
const MIRA_FLOOR_Y := 605.0     # табурет Миры ближе к зрителю
const TABLE_CX := 1130.0        # центр стола — под окном (px фона)
const HAND_Y := 405.0           # предплечья на сидячих спрайтах (холст 640×680)
const KNEE_X := {"aunt": 450.0, "uncle": 395.0}   # колени на холсте (лицом вправо)
const KNEES_UNDER := 60.0       # насколько колени уходят под клеёнку (мир)
# Разметка спрайтов-пропов (px текстуры)
const TABLE_EDGE := 300.0       # передний край столешницы
const TABLE_FLOOR := 790.0      # низ ножек
const STOOL_SEAT := 60.0        # середина сиденья табурета
const STOOL_FLOOR := 600.0
const STOOL_FRONT := 145.0      # низ переднего края сиденья: выше — сиденье, ниже — ножки
const WORDS := {"chew": ["ЧАВК!", "ХЛЮП!"], "slurp": ["СЁРБ!", "ХЛЮП!"], "clink": ["ДЗИНЬ!"]}

var aunt: GameCharacter
var mira_seat := Vector2.ZERO   # куда сажать Миру (мир)
var table_rect := Rect2()       # клеёнка стола (мир)
var _mira_stool_legs: Sprite2D  # ножки табурета Миры: поверх её голеней, пока она сидит
var uncle: GameCharacter
var chew: TriggerSource
var tsk: TriggerSource
var wall_drip: TriggerSource
var plate_magnet: MisokinesisSource
var at_dinner := false
var _demand_t := -1.0           # Лера требует снять наушники: секунды с начала требования
var _shake := 0.0
var _fx: CanvasLayer
var _flash: Label
var _demand: Label


func _init() -> void:
	location_id = "kitchen"
	dialogue_file = "kitchen"


func _setup() -> void:
	ambient = Color(1.0, 0.93, 0.82)
	walk_rect = Rect2(img(150, 600), img(1950, 110))
	AudioDirector.play_music("music_drone")
	AudioDirector.play_ambience("amb_kitchen")
	var done: bool = GameState.get_flag("dinner_done")

	aunt = add_character("aunt", "Тётя Лера", Color("8d7a96"), img(0, FLOOR_Y), 620.0, true)
	aunt.facing = 1
	if not done:
		uncle = add_character("uncle", "Дядя Олег", Color("7a6150"), img(0, FLOOR_Y), 660.0, true)
		uncle.facing = -1
	_layout()
	if uncle:
		# Кольца звука — у рта. Звук каждый раз свой: чавк, сёрб, ложкой о тарелку.
		chew = add_trigger("chew", uncle, _mouth(uncle, Vector2(372, 288), Vector2(0, -255)), 16.0, 1600.0, Vector2(1.5, 2.2))
		chew.sound_pool = ["chew", "chew", "slurp", "clink"]
		plate_magnet = MisokinesisSource.new()
		plate_magnet.position = uncle.position + Vector2(-(KNEE_X.uncle - uncle.sit_anchor.x) * uncle.frame_scale() - 60, -(uncle.sit_anchor.y - HAND_Y) * uncle.frame_scale())
		plate_magnet.radius = 460.0
		plate_magnet.strength = 0.45
		plate_magnet.swirl = 40.0
		plate_magnet.draw_visual = false
		plate_magnet.in_dialogue = true
		plate_magnet.active = false
		add_child(plate_magnet)
	tsk = add_trigger("tsk", aunt, _mouth(aunt, Vector2(368, 282), Vector2(0, -235)), 4.0, 1600.0, Vector2(4.0, 7.0))
	# Кран из ванной слышно через стену (слабый фоновый триггер), тряпка — вдвое тише.
	var wall := Node2D.new()
	wall.position = img(20, 300)
	add_child(wall)
	wall_drip = add_trigger("wall_drip", wall, Vector2.ZERO, 3.0, 0.0, Vector2(1.6, 2.6))
	wall_drip.sound_id = "drip"
	wall_drip.rings = false
	wall_drip.volume_db = -14.0   # глухо, через стену
	wall_drip.factor = 0.5 if GameState.get_flag("faucet_rag") else 1.0

	spawn_player(img(300, 650), 1)

	add_hotspot("door", "В прихожую", img_rect(24, 17, 195, 640), img(230, 650), _on_door)
	add_hotspot("sink", "Буфет и раковина", img_rect(277, 358, 478, 570), img(380, 640), func(i): _look_or_reject(i, "sink"))
	add_hotspot("stove", "Плита", img_rect(570, 250, 744, 570), img(660, 640), func(i): _look_or_reject(i, "stove"))
	add_hotspot("window", "Окно", img_rect(923, 0, 1336, 300), null, func(i): _look_or_reject(i, "window"))
	add_hotspot("clock", "Часы", img_rect(1471, 22, 1591, 217), null, func(i): _look_or_reject(i, "clock"))
	add_hotspot("fridge", "Холодильник", img_rect(1613, 163, 1868, 575), img(1700, 640), func(i): _look_or_reject(i, "fridge"))
	add_hotspot("tv", "Телевизор", img_rect(1971, 11, 2150, 141), null, func(i): _look_or_reject(i, "tv"))
	add_hotspot("aunt", "Тётя Лера", _body_rect(aunt), Vector2(aunt.position.x - 120, img(0, 640).y), _on_aunt)
	if uncle:
		add_hotspot("uncle", "Дядя Олег", _body_rect(uncle), Vector2(uncle.position.x + 120, img(0, 640).y), _on_uncle)
	add_hotspot("seat", "Мой табурет", Rect2(mira_seat + Vector2(-80, -20), Vector2(160, img(0, MIRA_FLOOR_Y).y - mira_seat.y + 20)),
		Vector2(mira_seat.x, img(0, 640).y), _on_seat)
	_build_fx()


func _build_fx() -> void:
	_fx = CanvasLayer.new()
	_fx.layer = 55
	add_child(_fx)
	_flash = Label.new()
	_flash.add_theme_font_size_override("font_size", 86)
	_flash.add_theme_color_override("font_color", Color("e8d9b0"))
	_flash.add_theme_color_override("font_outline_color", Color(0.25, 0.05, 0.05))
	_flash.add_theme_constant_override("outline_size", 14)
	_flash.modulate.a = 0.0
	_fx.add_child(_flash)
	_demand = Label.new()
	_demand.position = Vector2(360, 150)
	_demand.size = Vector2(1200, 120)
	_demand.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_demand.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_demand.add_theme_font_size_override("font_size", 34)
	_demand.add_theme_color_override("font_color", Color("f0c0b0"))
	_demand.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_demand.add_theme_constant_override("outline_size", 10)
	_demand.visible = false
	_fx.add_child(_demand)
	AudioDirector.trigger_fired.connect(_on_trigger_fired)


## Стол и табуреты: ступни на полу, колени Леры и Олега под клеёнкой, руки на столешнице.
## Слои: верх стола → табуреты → Лера/Олег → свес клеёнки с ножками → табурет Миры → Мира.
func _layout() -> void:
	var floor_y := img(0, FLOOR_Y).y
	for c in [aunt, uncle]:
		if c:
			c.position.y = floor_y - (c.sit_feet.y - c.sit_anchor.y) * c.frame_scale()
	var ka := aunt.frame_scale()
	var edge_y := aunt.position.y - (aunt.sit_anchor.y - HAND_Y) * ka
	var tex := AssetLoader.texture("props/kitchen_table.png")
	var ts := (floor_y - edge_y) / (TABLE_FLOOR - TABLE_EDGE)
	var tsize := tex.get_size() * ts
	var top_left := Vector2(img(TABLE_CX, 0).x - tsize.x / 2.0, floor_y - tsize.y)
	table_rect = Rect2(top_left, tsize)
	_table_part(tex, ts, top_left, Rect2(0, 0, tex.get_width(), TABLE_EDGE), 0)
	aunt.position.x = top_left.x + KNEES_UNDER - (KNEE_X.aunt - aunt.sit_anchor.x) * ka
	if uncle:
		uncle.position.x = top_left.x + tsize.x - KNEES_UNDER + (KNEE_X.uncle - uncle.sit_anchor.x) * uncle.frame_scale()
	for c in [aunt, uncle]:
		if c:
			_stool(c.position + Vector2(-12 * c.facing, 0), floor_y, 0)
	_table_part(tex, ts, top_left + Vector2(0, TABLE_EDGE * ts), Rect2(0, TABLE_EDGE, tex.get_width(), tex.get_height() - TABLE_EDGE), 1)
	# Мира садится спиной к зрителю перед столом; её табурет — поверх свеса клеёнки.
	var mira_floor := img(0, MIRA_FLOOR_Y).y
	var km := 540.0 * depth_scale(mira_floor - 120.0) / GameCharacter.FIG_H * 1.1   # рост Миры из spawn_player
	var mira_feet: Vector2 = GameCharacter.SIT_FEET.mira
	var mira_anchor: Vector2 = GameCharacter.SIT_ANCHORS.mira
	mira_seat = Vector2(img(TABLE_CX, 0).x - 55 * km, mira_floor - (mira_feet.y - mira_anchor.y) * km)
	var parts := _stool(mira_seat + Vector2(25 * km, 0), mira_floor, 1, true)
	_mira_stool_legs = parts[1]


## Мира сидит спиной к зрителю: табурет между ней и камерой — ножки закрывают её голени.
func _mira_stool_front(on: bool) -> void:
	if _mira_stool_legs:
		_mira_stool_legs.z_index = 3 if on else 1


func _table_part(tex: Texture2D, k: float, at: Vector2, region: Rect2, z: int) -> void:
	var sp := Sprite2D.new()
	sp.texture = tex
	sp.centered = false
	sp.region_enabled = true
	sp.region_rect = region
	sp.scale = Vector2(k, k)
	sp.position = at
	sp.z_index = z
	sp.add_to_group("tinted")
	add_child(sp)


## Табурет сиденьем в точку seat, ножками на пол. split — сиденье и ножки отдельными спрайтами.
func _stool(seat: Vector2, floor_y: float, z: int, split := false) -> Array:
	var tex := AssetLoader.texture("props/kitchen_stool.png")
	var k := (floor_y - seat.y) / (STOOL_FLOOR - STOOL_SEAT)
	var top_left := Vector2(seat.x - tex.get_width() * k / 2.0, seat.y - STOOL_SEAT * k)
	var regions := [Rect2(0, 0, tex.get_width(), STOOL_FRONT), Rect2(0, STOOL_FRONT, tex.get_width(), tex.get_height() - STOOL_FRONT)] \
		if split else [Rect2(Vector2.ZERO, tex.get_size())]
	var out := []
	for r: Rect2 in regions:
		var sp := Sprite2D.new()
		sp.texture = tex
		sp.centered = false
		sp.region_enabled = true
		sp.region_rect = r
		sp.scale = Vector2(k, k)
		sp.position = top_left + Vector2(0, r.position.y * k)
		sp.z_index = z
		sp.add_to_group("tinted")
		add_child(sp)
		out.append(sp)
	return out


func _body_rect(c: GameCharacter) -> Rect2:
	var k := c.frame_scale()
	var top := c.position.y - (c.sit_anchor.y - 200) * k
	return Rect2(c.position.x - 110, top, 220, c.position.y - top + 60)


## Точка рта для колец звука: по сидячему спрайту, если он есть, иначе запасное смещение.
func _mouth(c: GameCharacter, canvas_pt: Vector2, fallback: Vector2) -> Vector2:
	if not c.has_sit_sprite():
		return fallback
	var d := (canvas_pt - c.sit_anchor) * c.frame_scale()
	return Vector2(d.x * c.facing, d.y)


func _start() -> void:
	if not GameState.get_flag("dinner_done") and not GameState.get_flag("kitchen_intro"):
		GameState.set_flag("kitchen_intro")
		DialogueManager.start("kitchen/intro")


func _look_or_reject(item: String, key: String) -> void:
	if not reject_item(item):
		look(key)


func _on_door(item: String) -> void:
	if reject_item(item):
		return
	SceneRouter.goto("hallway", "kitchen")


func _on_aunt(item: String) -> void:
	if reject_item(item) or at_dinner:
		return
	if not GameState.get_flag("dinner_done"):
		look("aunt_pre")
	else:
		look("aunt_A" if GameState.get_flag("dinner_outcome") == Chapter1Rules.OUTCOME_A else "aunt_B")


func _on_uncle(item: String) -> void:
	if not reject_item(item) and not at_dinner:
		look("uncle_pre")


func _on_seat(item: String) -> void:
	if reject_item(item):
		return
	if GameState.get_flag("dinner_done"):
		look("after")
		return
	at_dinner = true
	npcs_present = true
	player.seated = true
	player.facing = 1
	player.sit_scale = 1.1
	player.position = mira_seat
	_mira_stool_front(true)
	plate_magnet.active = true
	# Кран из ванной слышно через стену — только за столом, когда в кухне стихло (§5.1).
	if not GameState.get_flag("FaucetFixed"):
		wall_drip.start()
	for h in hotspots:
		h.enabled = false
	DialogueManager.start("kitchen/dinner")


# ---------- ужин: вспышки, тряска, наушники ----------
func _on_trigger_fired(src: Node) -> void:
	if not at_dinner or src != chew:
		return
	var words: Array = WORDS.get(chew.last_sound, ["ЧАВК!"])
	_flash.text = words.pick_random()
	var at := chew.get_global_transform_with_canvas().origin
	_flash.position = at + Vector2(randf_range(-120, 40), randf_range(-170, -110))
	_flash.rotation = randf_range(-0.15, 0.15)
	_flash.modulate.a = 1.0 if not AudioDirector.cassette_on else 0.35
	_shake = 1.0 if not AudioDirector.cassette_on else 0.3


func _process(dt: float) -> void:
	super(dt)
	_flash.modulate.a = maxf(0.0, _flash.modulate.a - dt * 1.6)
	_shake = maxf(0.0, _shake - dt * 3.0)
	if camera:
		camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 14.0 * _shake
	if at_dinner:
		_headphones_check(dt)


## §5.1: в наушниках Лера требует снять их; 3 секунды — иначе ужин обрывается (Б1).
func _headphones_check(dt: float) -> void:
	if AudioDirector.cassette_on:
		if _demand_t < 0.0:
			_demand_t = 0.0
		_demand_t += dt
		var left := Chapter1Rules.HEADPHONES_GRACE - _demand_t
		_demand.visible = true
		_demand.text = "Тётя Лера: «Ты что, в наушниках за столом?! Сними сейчас же!»  [E] %.0f" % ceilf(maxf(left, 0.0))
		if left <= 0.0:
			_demand.visible = false
			_demand_t = -1.0
			AudioDirector.set_cassette(false)
			GameState.set_flag("kept_headphones")
			DialogueManager.abort()
			_end_dinner(false)
	else:
		_demand_t = -1.0
		_demand.visible = false


func on_dialogue_event(ev: Dictionary) -> void:
	var t: TriggerSource = {"chew": chew, "tsk": tsk}.get(ev.get("id", ""))
	if t == null:
		return
	match ev.type:
		"start_trigger": t.start()
		"stop_trigger": t.stop()


func on_dialogue_finished(id: String) -> void:
	match id:
		"kitchen/dinner":
			_end_dinner(false)
		"kitchen/meltdown":
			_after_dinner()


## Встать из-за стола и посчитать исход ужина.
func _end_dinner(meltdown: bool) -> void:
	if not at_dinner:
		return
	at_dinner = false
	npcs_present = false
	_demand.visible = false
	chew.stop()
	tsk.stop()
	wall_drip.stop()
	plate_magnet.active = false
	player.seated = false
	_mira_stool_front(false)
	player.position = Vector2(mira_seat.x, img(0, 640).y)
	var outcome := Chapter1Rules.dinner_outcome(GameState.get_flag("red_reply"), meltdown,
		GameState.get_flag("kept_headphones"))
	GameState.set_flag("dinner_outcome", outcome)
	GameState.add_score("Branch1_FamilyScore", Chapter1Rules.branch1_delta(outcome))
	GameState.set_flag("dinner_done")
	if not meltdown:
		_after_dinner()


func _after_dinner() -> void:
	for h in hotspots:
		h.enabled = true
	DialogueManager.start("kitchen/after_" + str(GameState.get_flag("dinner_outcome")))
	# Олег уходит: в зал (путь А) или сторожить вешалку в прихожей (путь Б).
	if uncle:
		hotspot("uncle").enabled = false
		var u := uncle
		uncle = null
		get_tree().create_timer(2.0).timeout.connect(u.queue_free)


## Срыв за ужином: Мира вскакивает и проливает суп (Б2). Вне ужина — обычный Срыв.
func on_meltdown() -> void:
	if not at_dinner:
		super()
		return
	_end_dinner(true)
	DialogueManager.start("kitchen/meltdown")
