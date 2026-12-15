## Состояние прохождения: флаги, отношения, инвентарь, заряд кассеты, счётчики.
extends Node

signal inventory_changed
signal selected_item_changed
signal flags_changed
signal item_added(id: String)

const ITEMS := {
	"umbrella": {"name": "Жёлтый зонт", "color": Color("e0b13a")},
	"lighter": {"name": "Зажигалка «М.»", "color": Color("9a9a9a")},
	"batteries": {"name": "Батарейки", "color": Color("c9a45c")},
	"flashlight": {"name": "Фонарик", "color": Color("8a8f99")},
	"rag": {"name": "Тряпка", "color": Color("b5746a")},
	"wrench": {"name": "Гаечный ключ", "color": Color("7d8288")},
	"hairpin": {"name": "Заколка-невидимка", "color": Color("3b3b40")},
	"bracelet": {"name": "Фенька Алисы", "color": Color("d98aa0")},
	"note": {"name": "Записка Алисы", "color": Color("e8e0c8")},
	"keys": {"name": "Ключи от квартиры", "color": Color("c8b070")},
}

var flags := {}
var rel := {}
var inventory: Array[String] = []
var selected_item := ""
var battery := Chapter1Rules.START_BATTERY   # заряд плеера, %
var meltdowns := 0
var guilt := false               # дебафф после Срыва: −25% максимальной Выносливости
var npcs_present := false        # рядом люди — Маска работает
var modal := false               # открыта мини-игра/модальное окно
var player_pos := Vector2.ZERO   # мировая позиция Миры
var current_location: Node = null
var entry := ""                  # из какой локации пришли (SceneRouter.goto)


func _ready() -> void:
	reset()


func reset() -> void:
	flags = Chapter1Rules.EXIT_FLAGS.duplicate()
	rel = {"aunt": 0, "uncle": 0, "danya": 0}
	inventory = []
	selected_item = ""
	battery = Chapter1Rules.START_BATTERY
	meltdowns = 0
	guilt = false
	npcs_present = false
	modal = false


func get_flag(key: String) -> Variant:
	return flags.get(key, false)


func set_flag(key: String, value: Variant = true) -> void:
	if value is float and value == roundf(value):
		value = int(value)   # числа из JSON приходят float — счётчики веток храним целыми
	flags[key] = value
	flags_changed.emit()


## Счётчик-флаг (Branch1_FamilyScore и т.п.).
func add_score(key: String, delta: int) -> void:
	set_flag(key, int(flags.get(key, 0)) + delta)


## Итоговые флаги главы (§7) — для финального экрана и Главы 2.
func exit_flags() -> Dictionary:
	var out := {}
	for k in Chapter1Rules.EXIT_FLAGS:
		out[k] = flags.get(k, Chapter1Rules.EXIT_FLAGS[k])
	out["MeltdownCount"] = meltdowns
	out["Guilt"] = guilt
	return out


func change_rel(who: String, delta: int) -> void:
	rel[who] = int(rel.get(who, 0)) + delta


func add_item(id: String) -> void:
	if id not in inventory:
		inventory.append(id)
		inventory_changed.emit()
		item_added.emit(id)


func remove_item(id: String) -> void:
	inventory.erase(id)
	if selected_item == id:
		select_item("")
	inventory_changed.emit()


func has_item(id: String) -> bool:
	return id in inventory


func select_item(id: String) -> void:
	selected_item = id
	selected_item_changed.emit()


## Условие из JSON-диалога. Ключи: имя флага, "$cassette", "$has" (id предмета), "$meter>=".
func check(cond: Dictionary) -> bool:
	for key in cond:
		var v = cond[key]
		match key:
			"$cassette":
				if AudioDirector.cassette_on != v:
					return false
			"$has":
				if not has_item(v):
					return false
			"$meter>=":
				if Meltdown.level < float(v):
					return false
			_:
				if get_flag(key) != v:
					return false
	return true


## Изменения из JSON: {"flag": значение, "rel": {"aunt": -1}, "add": {"Branch1_FamilyScore": -1}}.
func apply_set(d: Dictionary) -> void:
	for key in d:
		if key == "rel":
			for who in d["rel"]:
				change_rel(who, int(d["rel"][who]))
		elif key == "add":
			for k in d["add"]:
				add_score(k, int(d["add"][k]))
		else:
			set_flag(key, d[key])
