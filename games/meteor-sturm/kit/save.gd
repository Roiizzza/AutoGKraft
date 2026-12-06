extends RefCounted
## Dauerhaft speichern (auch im Browser). Aufruf: Save.store("highscore", 120), Save.read("highscore", 0)

const PATH := "user://save.cfg"


static func read(key: String, fallback: Variant) -> Variant:
	var file := ConfigFile.new()
	if file.load(PATH) != OK:
		return fallback
	return file.get_value("game", key, fallback)


static func store(key: String, value: Variant) -> void:
	var file := ConfigFile.new()
	file.load(PATH)
	file.set_value("game", key, value)
	file.save(PATH)
