## Подготовка ассетов: вырезание бумажного фона, нарезка листов, выравнивание кадров.
## Запуск: godot --headless --path . -s res://tools/prepare_assets.gd
## Описание операций — в res://tools/asset_manifest.json (формат — docs/assets-spec.md).
extends SceneTree

const KEY_TOL := 0.075   # расстояние до цвета бумаги, ниже которого пиксель — полностью фон
const KEY_SOFT := 0.06   # зона мягкого края (частичная прозрачность)
const HOLE_MIN := 120    # замкнутые «дыры» бумаги крупнее этого — тоже фон (просветы в волосах)
const SPECK_MAX := 250   # непрозрачные островки мельче этого — соринки, удаляем
const ALPHA_LO := 0.3    # PNG с готовой прозрачностью: полупрозрачный «ореол» ниже — убираем
const ALPHA_HI := 0.85


func _init() -> void:
	var text := FileAccess.get_file_as_string("res://tools/asset_manifest.json")
	var manifest = JSON.parse_string(text)
	if manifest == null:
		push_error("asset_manifest.json: не удалось разобрать JSON")
		quit(1)
		return
	for entry in manifest:
		var t0 := Time.get_ticks_msec()
		match entry.op:
			"copy": _op_copy(entry)
			"grid": _op_grid(entry)
			"strip": _op_strip(entry)
			"patch": _op_patch(entry)
			"item": _op_item(entry)
			_: push_error("Неизвестная операция: %s" % entry.op)
		print("[assets] %s %s — %d мс" % [entry.op, entry.src, Time.get_ticks_msec() - t0])
	quit(0)


func _load(path: String) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	if img == null or img.is_empty():
		push_error("Не удалось загрузить %s" % path)
		return null
	img.convert(Image.FORMAT_RGBA8)
	return img


func _save(img: Image, path: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var err := img.save_png(ProjectSettings.globalize_path(path))
	if err != OK:
		push_error("Не удалось сохранить %s (%d)" % [path, err])


func _op_copy(e: Dictionary) -> void:
	var img := _load(e.src)
	if img == null:
		return
	# "size": [w, h] — подогнать под размер парного кадра (Изнанка 1:1 с обычным фоном)
	if e.has("size"):
		img.resize(int(e.size[0]), int(e.size[1]), Image.INTERPOLATE_LANCZOS)
	_save(img, e.dst)


## Заплатка фона: прямоугольник "rect" [x, y, w, h] из отредактированной копии фона
## с мягкими краями "feather" px — кладётся поверх фона, когда вещь забрали.
func _op_patch(e: Dictionary) -> void:
	var img := _load(e.src)
	if img == null:
		return
	img.convert(Image.FORMAT_RGBA8)
	var r := Rect2i(int(e.rect[0]), int(e.rect[1]), int(e.rect[2]), int(e.rect[3]))
	var out := img.get_region(r)
	var f := float(e.get("feather", 12))
	for y in r.size.y:
		for x in r.size.x:
			var d := minf(minf(x, r.size.x - 1 - x), minf(y, r.size.y - 1 - y))
			var c := out.get_pixel(x, y)
			c.a = smoothstep(0.0, f, d)
			out.set_pixel(x, y, c)
	_save(out, e.dst)


## Отдельный предмет: прозрачность, обрезка по содержимому, ограничение размера.
func _op_item(e: Dictionary) -> void:
	var img := _load(e.src)
	if img == null:
		return
	img = key_paper(img)
	img = img.get_region(img.get_used_rect())
	var max_side := float(e.get("max_size", 512))
	var k := minf(1.0, max_side / maxf(img.get_width(), img.get_height()))
	if k < 1.0:
		img.resize(int(img.get_width() * k), int(img.get_height() * k), Image.INTERPOLATE_LANCZOS)
	_save(img, e.dst)


func _cells(img: Image, cols: int, rows: int) -> Array:
	var out := []
	var cw := img.get_width() / cols
	var ch := img.get_height() / rows
	for r in rows:
		for c in cols:
			out.append(img.get_region(Rect2i(c * cw, r * ch, cw, ch)))
	return out


func _op_grid(e: Dictionary) -> void:
	var img := _load(e.src)
	if img == null:
		return
	var cells := _cells(img, int(e.cols), int(e.rows))
	# "inset": отрезать столько px с каждого края ячейки (следы линий сетки)
	var inset := int(e.get("inset", 0))
	for i in min(cells.size(), e.names.size()):
		var src_cell: Image = cells[i]
		if inset > 0:
			src_cell = src_cell.get_region(Rect2i(inset, inset,
				src_cell.get_width() - inset * 2, src_cell.get_height() - inset * 2))
		var cell: Image = key_paper(src_cell)
		# "max_size": как у "item" — обрезка по содержимому и ограничение размера
		if e.has("max_size"):
			cell = cell.get_region(cell.get_used_rect())
			var k := minf(1.0, float(e.max_size) / maxf(cell.get_width(), cell.get_height()))
			if k < 1.0:
				cell.resize(int(cell.get_width() * k), int(cell.get_height() * k), Image.INTERPOLATE_LANCZOS)
		_save(cell, e.dst_dir + e.names[i] + ".png")


## Кадры персонажа: ключ, масштаб к единой высоте, выравнивание «ноги внизу, голова по центру».
func _op_strip(e: Dictionary) -> void:
	var img := _load(e.src)
	if img == null:
		return
	var cells := _cells(img, int(e.cols), int(e.rows))
	var canvas_size := Vector2i(int(e.canvas[0]), int(e.canvas[1]))
	var target_h := float(e.target_height)
	var picks: Array = e.pick
	# Единый масштаб для всего листа — по медианной высоте фигуры, чтобы шаг не «прыгал».
	var keyed := []
	var heights := []
	for idx in picks:
		var k: Image = key_paper(cells[int(idx)])
		var used := k.get_used_rect()
		keyed.append(k)
		heights.append(used.size.y)
	heights.sort()
	var scale := target_h / float(heights[heights.size() / 2])
	for n in keyed.size():
		var k: Image = keyed[n]
		var used := k.get_used_rect()
		var fig := k.get_region(used)
		var new_size := Vector2i(maxi(1, int(fig.get_width() * scale)), maxi(1, int(fig.get_height() * scale)))
		fig.resize(new_size.x, new_size.y, Image.INTERPOLATE_LANCZOS)
		var head_x := _head_center_x(fig)
		var canvas := Image.create_empty(canvas_size.x, canvas_size.y, false, Image.FORMAT_RGBA8)
		var dst := Vector2i(canvas_size.x / 2 - head_x, canvas_size.y - 10 - fig.get_height())
		canvas.blend_rect(fig, Rect2i(Vector2i.ZERO, fig.get_size()), dst)
		var path: String = e.dst_pattern
		if path.contains("%d"):
			path = path % n
		_save(canvas, path)


## Центр по X непрозрачных пикселей в верхних 25% фигуры (голова) — опорная точка кадра.
func _head_center_x(img: Image) -> int:
	var w := img.get_width()
	var h := int(img.get_height() * 0.25)
	var sum := 0.0
	var cnt := 0
	for y in h:
		for x in w:
			if img.get_pixel(x, y).a > 0.5:
				sum += x
				cnt += 1
	return int(sum / cnt) if cnt > 0 else w / 2


## Вырезает однотонный бумажный фон: заливка от краёв + крупные замкнутые области.
static func key_paper(src: Image) -> Image:
	var img := src.duplicate() as Image
	img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	var h := img.get_height()
	var data := img.get_data()
	var n := w * h
	if _has_alpha(data, n):
		return _clean_alpha(data, w, h)
	var bg := _estimate_bg(data, w, h)
	var dist := PackedFloat32Array()
	dist.resize(n)
	for i in n:
		var o := i * 4
		var dr := data[o] / 255.0 - bg.r
		var dg := data[o + 1] / 255.0 - bg.g
		var db := data[o + 2] / 255.0 - bg.b
		dist[i] = sqrt(dr * dr + dg * dg + db * db) / 1.732
	var limit := KEY_TOL + KEY_SOFT
	var mask := PackedByteArray()
	mask.resize(n)
	# 1. Заливка от границы кадра.
	var stack := PackedInt32Array()
	for x in w:
		stack.append(x)
		stack.append((h - 1) * w + x)
	for y in h:
		stack.append(y * w)
		stack.append(y * w + w - 1)
	_flood(stack, mask, dist, limit, w, h, 1)
	# 2. Крупные замкнутые «окна» бумаги (между рукой и телом и т.п.).
	var seen := mask.duplicate()
	for i in n:
		if seen[i] == 0 and dist[i] < KEY_TOL:
			var region := _collect(i, seen, dist, KEY_TOL, w, h)
			if region.size() >= HOLE_MIN:
				for j in region:
					mask[j] = 1
	# 3. Альфа и «разбавление» края от цвета бумаги.
	for i in n:
		if mask[i] == 0:
			continue
		var o := i * 4
		var a := clampf((dist[i] - KEY_TOL) / KEY_SOFT, 0.0, 1.0)
		if a <= 0.0:
			data[o + 3] = 0
			continue
		for c in 3:
			var bgc: float = [bg.r, bg.g, bg.b][c]
			var v := (data[o + c] / 255.0 - bgc * (1.0 - a)) / a
			data[o + c] = int(clampf(v, 0.0, 1.0) * 255.0)
		data[o + 3] = int(a * 255.0)
	_remove_specks(data, w, h)
	return Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, data)


## Фон уже прозрачный (генератор отдал PNG с альфой) — бумагу не вырезаем.
static func _has_alpha(data: PackedByteArray, n: int) -> bool:
	var clear := 0
	var total := 0
	for i in range(0, n, 7):
		total += 1
		if data[i * 4 + 3] < 128:
			clear += 1
	return clear > total / 20


## Готовая альфа: гасим полупрозрачное свечение вокруг фигуры, края оставляем мягкими.
static func _clean_alpha(data: PackedByteArray, w: int, h: int) -> Image:
	for i in w * h:
		var a := data[i * 4 + 3] / 255.0
		data[i * 4 + 3] = int(smoothstep(ALPHA_LO, ALPHA_HI, a) * 255.0)
	_remove_specks(data, w, h)
	return Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, data)


## Удаляет мелкие несвязанные непрозрачные островки (соринки на бумаге).
static func _remove_specks(data: PackedByteArray, w: int, h: int) -> void:
	var n := w * h
	var opaque := PackedFloat32Array()
	opaque.resize(n)
	for i in n:
		opaque[i] = 0.0 if data[i * 4 + 3] > 20 else 1.0
	var seen := PackedByteArray()
	seen.resize(n)
	for i in n:
		if seen[i] == 0 and opaque[i] < 0.5:
			var region := _collect(i, seen, opaque, 0.5, w, h)
			if region.size() < SPECK_MAX:
				for j in region:
					data[j * 4 + 3] = 0


static func _flood(stack: PackedInt32Array, mask: PackedByteArray, dist: PackedFloat32Array,
		limit: float, w: int, h: int, mark: int) -> void:
	while stack.size() > 0:
		var i := stack[stack.size() - 1]
		stack.resize(stack.size() - 1)
		if mask[i] != 0 or dist[i] >= limit:
			continue
		mask[i] = mark
		var x := i % w
		var y := i / w
		if x > 0: stack.append(i - 1)
		if x < w - 1: stack.append(i + 1)
		if y > 0: stack.append(i - w)
		if y < h - 1: stack.append(i + w)


static func _collect(start: int, seen: PackedByteArray, dist: PackedFloat32Array,
		limit: float, w: int, h: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	var stack := PackedInt32Array([start])
	while stack.size() > 0:
		var i := stack[stack.size() - 1]
		stack.resize(stack.size() - 1)
		if seen[i] != 0:
			continue
		seen[i] = 1
		if dist[i] >= limit:
			continue
		out.append(i)
		var x := i % w
		var y := i / w
		if x > 0: stack.append(i - 1)
		if x < w - 1: stack.append(i + 1)
		if y > 0: stack.append(i - w)
		if y < h - 1: stack.append(i + w)
	return out


## Цвет бумаги — среднее по четырём угловым квадратам 12×12.
static func _estimate_bg(data: PackedByteArray, w: int, h: int) -> Color:
	var r := 0.0
	var g := 0.0
	var b := 0.0
	var cnt := 0
	for corner: Vector2i in [Vector2i(0, 0), Vector2i(w - 12, 0), Vector2i(0, h - 12), Vector2i(w - 12, h - 12)]:
		for dy in 12:
			for dx in 12:
				var o := ((corner.y + dy) * w + corner.x + dx) * 4
				r += data[o]
				g += data[o + 1]
				b += data[o + 2]
				cnt += 1
	return Color(r / cnt / 255.0, g / cnt / 255.0, b / cnt / 255.0)
