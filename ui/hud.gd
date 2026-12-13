## HUD: Шкала Срыва, Выносливость, Маска, Кассета, инвентарь, подсказки наведения, тосты.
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


func toast(text: String, seconds := 2.6) -> void:
	_toast_text = text
	_toast_t = seconds


func _process(dt: float) -> void:
	_toast_t = maxf(0.0, _toast_t - dt)
	var lvl := Meltdown.level
	var amp := maxf(0.0, lvl - MeltdownModel.UI_BREAK) / 40.0 * 10.0
	_shake = Vector2(randf_range(-amp, amp), randf_range(-amp, amp))
	var loc = GameState.current_location
	hover_title = loc.hovered_title() if loc and loc.has_method("hovered_title") and not DialogueManager.active else ""
	_canvas.queue_redraw()


func _slot_rect(i: int) -> Rect2:
	var w := _canvas.size.x
	return Rect2(Vector2(w - 40.0 - SLOT * (i + 1) - 12.0 * i, 130.0), Vector2(SLOT, SLOT))


## Клик по инвентарю. true — клик обработан.
func handle_click(pos: Vector2) -> bool:
	for i in GameState.inventory.size():
		if _slot_rect(i).has_point(pos):
			var id: String = GameState.inventory[i]
			GameState.select_item("" if GameState.selected_item == id else id)
			return true
	return false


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
	var charge := GameState.cassette_charge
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
	_text(cas.position + Vector2(tx, 30), ("■ БЕЛЫЙ ШУМ" if on else "▶ Кассета  [Tab]"), 22,
		Color(1, 1, 1, 0.4) if blocked else INK)
	_text(cas.position + Vector2(tx, 58), "батарейки: %d:%02d" % [int(charge) / 60, int(charge) % 60], 18,
		Color("e06060") if charge < 10.0 else Color(1, 1, 1, 0.7))
	# --- Инвентарь
	for i in GameState.inventory.size():
		var id: String = GameState.inventory[i]
		var r := _slot_rect(i)
		var info: Dictionary = GameState.ITEMS.get(id, {})
		_canvas.draw_rect(r, Color(0.1, 0.08, 0.07, 0.78))
		var icon := _icon(id)
		if icon:
			var isz := icon.get_size() * minf((r.size.x - 12.0) / icon.get_width(), (r.size.y - 12.0) / icon.get_height())
			_canvas.draw_texture_rect(icon, Rect2(r.get_center() - isz / 2.0, isz), false)
		else:
			_canvas.draw_rect(r.grow(-14), info.get("color", Color.WHITE))
		var sel := GameState.selected_item == id
		_canvas.draw_rect(r, Color("e0b13a") if sel else Color(1, 1, 1, 0.3), false, 3.0 if sel else 1.5)
		if r.has_point(VCursor.pos):
			_text(Vector2(r.position.x - 120, r.end.y + 26), info.get("name", id), 20, INK, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x + 120)
	# --- Подсказка наведения
	if hover_title != "":
		_text(VCursor.pos + Vector2(30, -8), hover_title, 24)
	# --- Тост
	if _toast_t > 0.0:
		var a := clampf(_toast_t, 0.0, 1.0)
		_text(Vector2(0, 200), _toast_text, 28, Color(INK, a), HORIZONTAL_ALIGNMENT_CENTER, w)
