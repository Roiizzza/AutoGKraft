extends RefCounted
## Soundeffekte aus assets/sounds. Aufruf: Sfx.play(self, "click")
## Namen: click, confirm, error, drop, hit, break, powerup, lose, back, pluck

static var muted := false


static func play(parent: Node, sound: String, volume_db := 0.0) -> void:
	if muted or not parent.is_inside_tree():
		return
	var path := "res://assets/sounds/%s.ogg" % sound
	if not ResourceLoader.exists(path):
		return
	var player := AudioStreamPlayer.new()
	player.stream = load(path)
	player.volume_db = volume_db
	parent.add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
