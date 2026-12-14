extends RefCounted
## Auswahl von Verbesserungen ("Perks") zwischen Abschnitten. Daten stehen in balance.json:
## "perks": [{"id": "dmg", "name": "Mehr Schaden", "text": "+25 %", "stat": "damage", "mul": 1.25}]
## ("add" statt "mul" addiert). Die Sim haelt ein Dictionary stats und liest daraus statt aus cfg.
## Perks.pick(pool, 3, rng)           -> 3 verschiedene Perks
## Perks.apply(stats, perk)           aendert stats
## Perks.show_menu(self, choices, func(p): ...)   Auswahlmenue (main.gd)

const Ui = preload("res://kit/ui.gd")


static func pick(pool: Array, count: int, rng: RandomNumberGenerator) -> Array:
	var rest := pool.duplicate()
	var out: Array = []
	while out.size() < count and not rest.is_empty():
		out.append(rest.pop_at(rng.randi() % rest.size()))
	return out


static func apply(stats: Dictionary, perk: Dictionary) -> void:
	var key: String = perk["stat"]
	if perk.has("mul"):
		stats[key] = float(stats[key]) * float(perk["mul"])
	if perk.has("add"):
		stats[key] = float(stats[key]) + float(perk["add"])


static func show_menu(parent: Node, choices: Array, on_pick: Callable, title := "Wähle eine Verbesserung") -> VBoxContainer:
	var column := Ui.screen(parent, title)
	for perk: Dictionary in choices:
		var b := Ui.menu_button(column, "%s: %s" % [perk["name"], perk["text"]], "blue")
		b.add_theme_font_size_override("font_size", 24)
		b.pressed.connect(func():
			column.get_meta("screen").queue_free()
			on_pick.call(perk))
	return column
