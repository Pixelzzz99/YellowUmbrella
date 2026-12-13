## Состояние прохождения: флаги, отношения, инвентарь, заряд кассеты, счётчики.
extends Node

signal inventory_changed
signal selected_item_changed
signal flags_changed

const ITEMS := {
	"umbrella": {"name": "Жёлтый зонт", "color": Color("e0b13a")},
	"lighter": {"name": "Зажигалка «М.»", "color": Color("9a9a9a")},
}

var flags := {}
var rel := {}
var inventory: Array[String] = []
var selected_item := ""
var cassette_charge := 40.0      # секунды белого шума
var meltdowns := 0
var guilt := false               # дебафф после Срыва: −25% максимальной Выносливости
var npcs_present := false        # рядом люди — Маска работает
var modal := false               # открыта мини-игра/модальное окно
var player_pos := Vector2.ZERO   # мировая позиция Миры
var current_location: Node = null


func _ready() -> void:
	reset()


func reset() -> void:
	flags = {}
	rel = {"aunt": 0, "uncle": 0, "danya": 0}
	inventory = []
	selected_item = ""
	cassette_charge = 40.0
	meltdowns = 0
	guilt = false
	npcs_present = false
	modal = false


func get_flag(key: String) -> Variant:
	return flags.get(key, false)


func set_flag(key: String, value: Variant = true) -> void:
	flags[key] = value
	flags_changed.emit()


func change_rel(who: String, delta: int) -> void:
	rel[who] = int(rel.get(who, 0)) + delta


func add_item(id: String) -> void:
	if id not in inventory:
		inventory.append(id)
		inventory_changed.emit()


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


## Изменения из JSON: {"flag": значение, "rel": {"aunt": -1}}.
func apply_set(d: Dictionary) -> void:
	for key in d:
		if key == "rel":
			for who in d["rel"]:
				change_rel(who, int(d["rel"][who]))
		else:
			set_flag(key, d[key])
