## HUD: Шкала Срыва, Выносливость, Маска, Плеер, полоса инвентаря (Q), подсказки наведения, тосты.
## Рисуется вручную (_draw) — так проще дрожать и «ломаться» при >60%.
extends CanvasLayer

const SLOT := 84.0
const INK := Color(0.95, 0.91, 0.82)
const SHADOW := Color(0, 0, 0, 0.6)

var hover_title := ""
var _canvas: Control
var _toast_text := ""
var _toast_t := 0.0
var _shake := Vector2.ZERO
var _icons := {}            # id предмета → иконка (assets/items/icon_<id>.png) или null
var _player_tex: Texture2D = AssetLoader.texture("items/cassette_player.png")
var inv_open := false
var _inv_t := 0.0           # 0 — полоса спрятана над экраном, 1 — выехала


func _icon(id: String) -> Texture2D:
	if not _icons.has(id):
		_icons[id] = AssetLoader.texture("items/icon_%s.png" % id)
	return _icons[id]


func _ready() -> void:
	layer = 60
	_canvas = Control.new()
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas.draw.connect(_on_draw)
	add_child(_canvas)
	AudioDirector.toast.connect(toast)
	GameState.item_added.connect(func(id): toast("Получено: " + GameState.ITEMS.get(id, {}).get("name", id)))


func toggle_inventory(open := not inv_open) -> void:
	inv_open = open


func toast(text: String, seconds := 2.6) -> void:
	_toast_text = text
	_toast_t = seconds


func _process(dt: float) -> void:
	_toast_t = maxf(0.0, _toast_t - dt)
	_inv_t = move_toward(_inv_t, 1.0 if inv_open else 0.0, dt * 5.0)
	var lvl := Meltdown.level
	var amp := maxf(0.0, lvl - MeltdownModel.UI_BREAK) / 40.0 * 10.0
	_shake = Vector2(randf_range(-amp, amp), randf_range(-amp, amp))
	var loc = GameState.current_location
	hover_title = loc.hovered_title() if loc and loc.has_method("hovered_title") and not DialogueManager.active else ""
	_canvas.queue_redraw()


## Полоса инвентаря по центру сверху; выезжает вниз (референс — Sally Face).
func _bar_rect() -> Rect2:
	var n := maxi(GameState.inventory.size(), 4)
	var w := n * SLOT + (n - 1) * 12.0 + 48.0
	var h := SLOT + 64.0
	var y := lerpf(-h - 10.0, 0.0, ease(_inv_t, 0.4))
	return Rect2(Vector2((_canvas.size.x - w) / 2.0, y), Vector2(w, h))


func _slot_rect(i: int) -> Rect2:
	var bar := _bar_rect()
	return Rect2(bar.position + Vector2(24.0 + i * (SLOT + 12.0), 20.0), Vector2(SLOT, SLOT))


## Клик по инвентарю. true — клик обработан.
func handle_click(pos: Vector2) -> bool:
	if not inv_open:
		return false
	for i in GameState.inventory.size():
		if _slot_rect(i).has_point(pos):
			var id: String = GameState.inventory[i]
			toggle_inventory(false)
			if id == "batteries":   # батарейки сразу идут в плеер (§6)
				GameState.battery = minf(100.0, GameState.battery + Chapter1Rules.BATTERY_PACK)
				GameState.remove_item(id)
				toast("Батарейки в плеере: заряд %d%%" % int(GameState.battery))
				return true
			GameState.select_item("" if GameState.selected_item == id else id)
			return true
	if _bar_rect().has_point(pos):
		return true
	toggle_inventory(false)
	return true


func _text(pos: Vector2, s: String, size := 24, col := INK, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	var font := _canvas.get_theme_default_font()
	_canvas.draw_string(font, pos + Vector2(2, 2), s, align, width, size, SHADOW)
	_canvas.draw_string(font, pos, s, align, width, size, col)


func _on_draw() -> void:
	var o := _shake
	var lvl := Meltdown.level
	# --- Шкала Срыва
	var bar := Rect2(Vector2(40, 46) + o, Vector2(420, 22))
	_canvas.draw_rect(bar.grow(3), Color(0.08, 0.06, 0.06, 0.75))
	var fill_col := Color("c9a45c").lerp(Color("b0102a"), clampf(lvl / 100.0, 0.0, 1.0))
	_canvas.draw_rect(Rect2(bar.position, Vector2(bar.size.x * lvl / 100.0, bar.size.y)), fill_col)
	var mark_x := bar.position.x + bar.size.x * MeltdownModel.UI_BREAK / 100.0
	_canvas.draw_line(Vector2(mark_x, bar.position.y - 4), Vector2(mark_x, bar.end.y + 4), Color(1, 1, 1, 0.5), 2.0)
	_text(Vector2(40, 36) + o, "Шкала срыва  %d%%" % int(lvl), 22)
	# --- Выносливость
	var st := Rect2(Vector2(40, 102) + o, Vector2(420, 12))
	_canvas.draw_rect(st.grow(3), Color(0.08, 0.06, 0.06, 0.75))
	if Meltdown.max_stamina < 100.0:
		var lost_x := st.size.x * Meltdown.max_stamina / 100.0
		_canvas.draw_rect(Rect2(st.position + Vector2(lost_x, 0), Vector2(st.size.x - lost_x, st.size.y)), Color(0.25, 0.2, 0.2))
	var low := Meltdown.model.is_low_stamina()
	_canvas.draw_rect(Rect2(st.position, Vector2(st.size.x * Meltdown.stamina / 100.0, st.size.y)),
		Color("b33a3a") if low else Color("8fa98a"))
	var st_label := "Выносливость"
	if GameState.guilt:
		st_label += "  · «Чувство вины»: −25%"
	_text(Vector2(40, 94) + o, st_label, 20)
	if low:
		_text(Vector2(40, 142) + o, "Нет сил держаться — триггеры ×2", 20, Color("e06060"))
	# --- Маска
	if Meltdown.mask_held():
		var eff := Meltdown.mask_effective()
		_text(Vector2(480, 66) + o, "МАСКА" if eff else "маска — некого обманывать", 26 if eff else 20,
			Color("e8d9a8") if eff else Color(1, 1, 1, 0.5))
	# --- Кассета
	var w := _canvas.size.x
	var on := AudioDirector.cassette_on
	var charge := GameState.battery
	var cas := Rect2(Vector2(w - 400, 34) + o, Vector2(360, 70))
	_canvas.draw_rect(cas, Color(0.1, 0.08, 0.07, 0.78))
	_canvas.draw_rect(cas, Color("e0b13a") if on else Color(1, 1, 1, 0.25), false, 2.0)
	var blocked := AudioDirector.cassette_blocked != ""
	var tx := 14.0
	if _player_tex:
		var ph := cas.size.y - 12.0
		var pw := ph * _player_tex.get_width() / float(_player_tex.get_height())
		_canvas.draw_texture_rect(_player_tex, Rect2(cas.position + Vector2(8, 6), Vector2(pw, ph)), false,
			Color(1, 1, 1, 0.45) if blocked else Color.WHITE)
		tx = 16.0 + pw
	_text(cas.position + Vector2(tx, 30), ("■ БЕЛЫЙ ШУМ" if on else "▶ Плеер  [E]"), 22,
		Color(1, 1, 1, 0.4) if blocked else INK)
	_text(cas.position + Vector2(tx, 58), "заряд: %d%%" % int(ceilf(charge)), 18,
		Color("e06060") if charge < 10.0 else Color(1, 1, 1, 0.7))
	# --- Инвентарь (Q)
	if _inv_t > 0.01:
		var ibar := _bar_rect()
		_canvas.draw_rect(ibar, Color(0.08, 0.06, 0.06, 0.88))
		_canvas.draw_rect(ibar, Color(0.85, 0.75, 0.55, 0.35), false, 2.0)
		if GameState.inventory.is_empty():
			_text(ibar.position + Vector2(0, ibar.size.y / 2.0 + 8.0), "Пусто", 22, Color(1, 1, 1, 0.5), HORIZONTAL_ALIGNMENT_CENTER, ibar.size.x)
		for i in GameState.inventory.size():
			var id: String = GameState.inventory[i]
			var r := _slot_rect(i)
			var info: Dictionary = GameState.ITEMS.get(id, {})
			_canvas.draw_rect(r, Color(0.16, 0.13, 0.11, 0.9))
			var icon := _icon(id)
			if icon:
				var isz := icon.get_size() * minf((r.size.x - 12.0) / icon.get_width(), (r.size.y - 12.0) / icon.get_height())
				_canvas.draw_texture_rect(icon, Rect2(r.get_center() - isz / 2.0, isz), false)
			else:
				_canvas.draw_rect(r.grow(-14), info.get("color", Color.WHITE))
			var sel := GameState.selected_item == id
			_canvas.draw_rect(r, Color("e0b13a") if sel else Color(1, 1, 1, 0.3), false, 3.0 if sel else 1.5)
			if r.has_point(VCursor.pos):
				_text(Vector2(ibar.position.x, ibar.end.y + 30), info.get("name", id), 22, INK, HORIZONTAL_ALIGNMENT_CENTER, ibar.size.x)
	elif GameState.selected_item == "":
		_text(Vector2(0, 26), "[Q] инвентарь · [Tab] блокнот", 18, Color(1, 1, 1, 0.35), HORIZONTAL_ALIGNMENT_CENTER, w)
	# --- Подсказка наведения
	if hover_title != "":
		_text(VCursor.pos + Vector2(30, -8), hover_title, 24)
	# --- Тост
	if _toast_t > 0.0:
		var a := clampf(_toast_t, 0.0, 1.0)
		_text(Vector2(0, 200), _toast_text, 28, Color(INK, a), HORIZONTAL_ALIGNMENT_CENTER, w)
