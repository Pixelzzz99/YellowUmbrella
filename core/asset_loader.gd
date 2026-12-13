## Загрузка ассетов по соглашению об именах (docs/assets-spec.md) с фолбэком на заглушки.
class_name AssetLoader
extends RefCounted

const SOUND_DIRS := ["res://assets/sfx/", "res://assets/music/"]
const SOUND_EXT := ["ogg", "wav", "mp3"]

static var _sound_cache := {}
static var _tex_cache := {}


## Звук по id: файл из assets/sfx|music, иначе синтез-заглушка.
static func sound(id: String) -> AudioStream:
	var s := sound_or_null(id)
	if s:
		return s
	if not _sound_cache.has("synth:" + id):
		_sound_cache["synth:" + id] = Synth.make(id)
	return _sound_cache["synth:" + id]


static func sound_or_null(id: String) -> AudioStream:
	if _sound_cache.has(id):
		return _sound_cache[id]
	for dir in SOUND_DIRS:
		for ext in SOUND_EXT:
			var path: String = dir + id + "." + ext
			if ResourceLoader.exists(path):
				var s: AudioStream = load(path)
				_sound_cache[id] = s
				return s
	return null


## Текстура по относительному пути внутри res://assets/ (например "bg/kitchen.png") или null.
static func texture(rel: String) -> Texture2D:
	if _tex_cache.has(rel):
		return _tex_cache[rel]
	var path := "res://assets/" + rel
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path)
	_tex_cache[rel] = tex
	return tex


## Кадры анимации: prefix_0.png, prefix_1.png ... пока файлы существуют.
static func frames(prefix: String) -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	var i := 0
	while true:
		var t := texture("%s_%d.png" % [prefix, i])
		if t == null:
			break
		out.append(t)
		i += 1
	return out


static func load_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		push_error("Нет файла %s" % path)
		return null
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if data == null:
		push_error("Ошибка JSON в %s" % path)
	return data
