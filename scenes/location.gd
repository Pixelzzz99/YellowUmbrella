## База локации: фон (арт или заглушка) + Изнанка, Мира, камера, хотспоты, триггеры,
## обработка кликов, Срыв. Конкретные локации переопределяют _setup/_start и хуки.
class_name Location
extends Node2D

const SCREEN := Vector2(1920, 1080)

var location_id := ""
var dialogue_file := ""          # data/dialogues/<file>.json
var world_width := 1920.0
var walk_rect := Rect2(80, 880, 1760, 170)
var depth_range := Vector2(0.88, 1.06)   # масштаб персонажей в дальнем/ближнем краю пола
## Освещение локации для персонажей и предметов: спрайты подкрашиваются в тон фона.
var ambient := Color.WHITE
const UNDERSIDE_TINT := Color(0.62, 0.42, 0.46)   # на Изнанке персонажи темнеют и краснеют
var player: PlayerChar
var camera: Camera2D
var hotspots: Array[Hotspot] = []
var busy := false
var _walk_token := 0     # отменяет ожидание подхода к хотспоту (новая ходьба, Срыв)

var _bg: Texture2D
var _bg_under: Texture2D
var _bg_scale := 1.0
var _backdrop: Node2D

var npcs_present := false:
	set(v):
		npcs_present = v
		GameState.npcs_present = v


func _ready() -> void:
	GameState.current_location = self
	_bg = AssetLoader.texture("bg/%s.png" % location_id)
	_bg_under = AssetLoader.texture("bg/%s_underside.png" % location_id)
	if _bg:
		_bg_scale = SCREEN.y / _bg.get_height()
		world_width = _bg.get_width() * _bg_scale
	_backdrop = Node2D.new()
	_backdrop.z_index = -10
	_backdrop.draw.connect(_draw_backdrop)
	add_child(_backdrop)
	Overlay.set_gameplay(true)
	Overlay.post_fx.set_warp_scale(0.35 if _bg_under else 1.0)
	DialogueManager.event.connect(_on_dialogue_event)
	DialogueManager.ended.connect(_on_dialogue_ended)
	Meltdown.meltdown_triggered.connect(_on_meltdown)
	_setup()
	_setup_camera()
	_start.call_deferred()


func _exit_tree() -> void:
	if GameState.current_location == self:
		GameState.current_location = null


# ---------- хуки для наследников ----------
func _setup() -> void: pass
func _start() -> void: pass
func on_dialogue_event(_ev: Dictionary) -> void: pass
func on_dialogue_finished(_id: String) -> void: pass
func use_item_on_world(_item: String, _world_pos: Vector2) -> bool: return false

## Срыв по умолчанию: крик, «Чувство вины», возвращение Шкалы к 40.
func on_meltdown() -> void:
	DialogueManager.start("common/meltdown")


# ---------- построение ----------
## Перевод координат исходного арта фона (пиксели PNG) в мировые.
func img(x: float, y: float) -> Vector2:
	return Vector2(x, y) * _bg_scale


func img_rect(x0: float, y0: float, x1: float, y1: float) -> Rect2:
	return Rect2(img(x0, y0), img(x1 - x0, y1 - y0))


func spawn_player(pos: Vector2, face := 1) -> PlayerChar:
	player = PlayerChar.new()
	player.setup("mira", "Мира", Color("d9a441"), 540.0)
	player.position = pos
	player.facing = face
	player.z_index = 2
	add_child(player)
	GameState.player_pos = pos
	return player


func add_character(id: String, name_: String, col: Color, pos: Vector2, h := 560.0, seated := false) -> GameCharacter:
	var c := GameCharacter.new()
	c.setup(id, name_, col, h)
	c.position = pos
	c.seated = seated
	c.z_index = 1
	add_child(c)
	return c


func add_trigger(id: String, at: Node2D, offset: Vector2, intensity: float, radius: float, interval: Vector2) -> TriggerSource:
	var t := TriggerSource.new()
	t.setup(id, intensity, radius, interval)
	t.position = offset
	if at is GameCharacter:
		t.visual = at
	(at if at else self).add_child(t)
	return t


func add_prop(r: Rect2, col: Color, z := 0, shape := "rect", label := "") -> Prop:
	var p := Prop.new()
	p.setup(r, col, shape, label)
	p.z_index = z
	add_child(p)
	return p


func add_hotspot(id: String, title: String, r: Rect2, walk_to: Variant, cb: Callable) -> Hotspot:
	var h := Hotspot.new()
	h.id = id
	h.title = title
	h.rect = r
	h.walk_to = walk_to
	h.on_activate = cb
	add_child(h)
	hotspots.append(h)
	return h


func hotspot(id: String) -> Hotspot:
	for h in hotspots:
		if h.id == id:
			return h
	return null


## Описание из "looks" файла диалогов локации — короткий монолог.
func look(key: String) -> void:
	var t := DialogueManager.look_text(dialogue_file, key)
	if t != "":
		DialogueManager.monologue([t])


## Мини-игра крупным планом: добавить, дождаться результата.
func open_closeup(script: GDScript, setup := Callable()) -> bool:
	var mg = script.new()
	if setup.is_valid():
		setup.call(mg)
	add_child(mg)
	var ok: bool = await mg.finished
	return ok


## Предмет в руке, который хотспот не принимает: «Не подходит», предмет снимается.
func reject_item(item: String) -> bool:
	if item == "":
		return false
	GameState.select_item("")
	DialogueManager.monologue(["Не подходит."])
	return true


func _setup_camera() -> void:
	camera = Camera2D.new()
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(world_width)
	camera.limit_bottom = int(SCREEN.y)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 4.0
	add_child(camera)
	camera.make_current()
	if player:
		camera.position = Vector2(player.position.x, SCREEN.y / 2.0)
		camera.reset_smoothing()


func _process(_dt: float) -> void:
	if player and camera:
		camera.position = Vector2(player.position.x, SCREEN.y / 2.0)
	_backdrop.queue_redraw()
	var tint := ambient * Color.WHITE.lerp(UNDERSIDE_TINT, Meltdown.underside)
	for c in get_children():
		if c is GameCharacter or c is Prop or c.is_in_group("tinted"):
			c.modulate = tint


func depth_scale(y: float) -> float:
	var t := clampf((y - walk_rect.position.y) / maxf(walk_rect.size.y, 1.0), 0.0, 1.0)
	return lerpf(depth_range.x, depth_range.y, t)


func screen_to_world(p: Vector2) -> Vector2:
	return get_canvas_transform().affine_inverse() * p


# ---------- ввод ----------
func hotspot_at(world: Vector2) -> Hotspot:
	for i in range(hotspots.size() - 1, -1, -1):
		var h := hotspots[i]
		if h.enabled and h.rect.has_point(world):
			return h
	return null


func hovered_title() -> String:
	if GameState.modal:
		return ""
	var h := hotspot_at(screen_to_world(VCursor.pos))
	if h == null:
		return ""
	var item := GameState.selected_item
	if item != "":
		return "%s → %s" % [GameState.ITEMS.get(item, {}).get("name", item), h.title]
	return h.title


func handle_click(screen_pos: Vector2) -> void:
	if busy or DialogueManager.active or GameState.modal:
		return
	var world := screen_to_world(screen_pos)
	var item := GameState.selected_item
	# Предмет, который применяется «к месту» (зонт-ширма), важнее хотспота под курсором.
	if item != "" and use_item_on_world(item, world):
		return
	var h := hotspot_at(world)
	if h:
		if h.walk_to != null and player and not player.seated:
			busy = true
			_walk_token += 1
			var token := _walk_token
			player.walk_to(h.walk_to)
			await player.arrived
			if token != _walk_token:
				return  # ходьбу прервали — не активируем устаревшую цель
			busy = false
			player.facing = 1 if h.rect.get_center().x >= player.position.x else -1
		h.activate(item)
		return
	if item != "":
		GameState.select_item("")
		return
	if player and not player.seated:
		_walk_token += 1
		player.walk_to(clamp_to_floor(world))


func clamp_to_floor(p: Vector2) -> Vector2:
	return Vector2(clampf(p.x, walk_rect.position.x, walk_rect.end.x),
		clampf(p.y, walk_rect.position.y, walk_rect.end.y))


# ---------- события ----------
func _on_dialogue_event(ev: Dictionary) -> void:
	on_dialogue_event(ev)


func _on_dialogue_ended(id: String, aborted: bool) -> void:
	if aborted:
		return
	if id.ends_with("/meltdown"):
		Meltdown.recover(40.0)
	on_dialogue_finished(id)


func _on_meltdown() -> void:
	DialogueManager.abort()
	AudioDirector.set_cassette(false)
	GameState.meltdowns += 1
	if not GameState.guilt:
		GameState.guilt = true
		Meltdown.apply_guilt()
	if player:
		player.stop()
	_walk_token += 1
	busy = false
	on_meltdown()


# ---------- рисование ----------
func _draw_backdrop() -> void:
	if _bg:
		var r := Rect2(Vector2.ZERO, Vector2(world_width, SCREEN.y))
		_backdrop.draw_texture_rect(_bg, r, false)
		if _bg_under and Meltdown.underside > 0.01:
			_backdrop.draw_texture_rect(_bg_under, r, false, Color(1, 1, 1, Meltdown.underside))
	else:
		draw_placeholder(_backdrop)
	draw_decor(_backdrop)


## Поверх фона (арт или заглушка): блики, мелкие анимированные детали.
func draw_decor(_c: CanvasItem) -> void:
	pass


## Заглушка фона — наследники рисуют комнату примитивами.
func draw_placeholder(_c: CanvasItem) -> void:
	pass


## «Акварельный» прямоугольник: основа + полупрозрачные смещённые слои.
static func wc_rect(c: CanvasItem, r: Rect2, col: Color) -> void:
	c.draw_rect(r.grow(5), Color(col.darkened(0.3), 0.25))
	c.draw_rect(r, col)
	c.draw_rect(Rect2(r.position + Vector2(4, 3), r.size - Vector2(10, 8)), Color(col.lightened(0.12), 0.35))
	c.draw_rect(r, Color(col.darkened(0.4), 0.6), false, 2.0)
