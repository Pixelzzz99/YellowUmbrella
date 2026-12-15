## Правила Главы 1 «Начало пути» без зависимостей от сцены (покрыты тестами).
## Источник — docs/chapter-1-design.md, §5.1, §2 (этап 4), §7.
class_name Chapter1Rules
extends RefCounted

const OUTCOME_A := "A"     # выдержала: ни одной красной реплики, без Срыва
const OUTCOME_B1 := "B1"   # не сняла наушники за 3 с
const OUTCOME_B2 := "B2"   # красная реплика или Срыв

const START_OVERLOAD := 10.0
const START_BATTERY := 25.0
const BATTERY_PACK := 65.0          # батарейки из будильника
const BATTERY_DRAIN := 0.6          # %/с, пока играет белый шум
const RED_REPLY_OVERLOAD := 28.0    # клик по красной реплике
const HEADPHONES_GRACE := 3.0       # сколько секунд Лера ждёт, пока Мира снимет наушники
const BED_STAMINA := 50.0
const WINDOW_RELIEF := 5.0
const POSTER_RELIEF := 15.0
const BOX_CODE := [1, 4, 7]

## Ключи и итоговые флаги §7. Значения по умолчанию — стартовые.
const EXIT_FLAGS := {
	"Branch1_FamilyScore": 0,
	"FaucetFixed": false,
	"Branch2_AliceScore": 0,
	"Branch3_DanyaScore": 0,
	"DanyaHasThermos": false,
	"HasHairpin": false,
	"HeardPark": false,
	"HeardPolice": false,
	"HeardMax": false,
}


## Исход ужина. Наушники проверяются первыми: ужин обрывается раньше, чем Мира успеет сорваться.
static func dinner_outcome(red_reply: bool, meltdown: bool, kept_headphones: bool) -> String:
	if kept_headphones:
		return OUTCOME_B1
	if red_reply or meltdown:
		return OUTCOME_B2
	return OUTCOME_A


static func branch1_delta(outcome: String) -> int:
	match outcome:
		OUTCOME_A: return 2
		OUTCOME_B1: return -1
		OUTCOME_B2: return -2
	return 0


## Олег сторожит вешалку после любого исхода, кроме А, пока не выбиты пробки.
static func uncle_guards(outcome: String, fuse_off: bool) -> bool:
	return outcome != "" and outcome != OUTCOME_A and not fuse_off


## Можно ли снять ключи с вешалки. "" — можно, иначе причина отказа.
static func keys_block(dinner_done: bool, outcome: String, fuse_off: bool) -> String:
	if not dinner_done:
		return "dinner"
	if uncle_guards(outcome, fuse_off):
		return "uncle"
	return ""


## Подсказка «Шкаф — плохой финал» доступна только на крайнем пороге.
static func wardrobe_extreme(level: float) -> bool:
	return level >= MeltdownModel.EXTREME


static func alarm_smash(level: float) -> bool:
	return level >= MeltdownModel.EXTREME


static func code_ok(digits: Array) -> bool:
	return digits == BOX_CODE


## Ответ Дане: изменения флагов (§3.2).
static func danya_reply(kind: String) -> Dictionary:
	match kind:
		"warm": return {"Branch3_DanyaScore": 1, "DanyaHasThermos": true}
		"dry": return {"Branch3_DanyaScore": -1, "DanyaHasThermos": false}
	return {"Branch3_DanyaScore": 0, "DanyaHasThermos": false}
