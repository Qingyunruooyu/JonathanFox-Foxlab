extends "res://items/global/effect.gd"

static func get_id() -> String:
	return "foxlab_recover_lost_item"

func get_text(player_index: int, colored: bool = true) -> String:
	var text = .get_text(player_index, colored)
	var names: Array = []
	for item_hash in Utils.foxlab_recover_item_blacklist:
		names.append("[color=#%s]%s[/color]" % [ProgressData.settings.color_negative, tr(Keys.hash_to_string[item_hash].to_upper())])
	if not names.empty():
		text += "\n" + Text.text(tr("FOXLAB_WONT_RECOVER"), [tr("EFFECT_FOXLAB_COMMA").join(names)])
	var recovered_items: Array = RunData.get_player_effects(player_index).get(Utils.foxlab_recovered_items_this_wave_hash, [])
	var total_chance: int = RunData.get_player_effect(Utils.foxlab_recover_lost_item_hash, player_index)
	var current_chance: float = stepify(total_chance / pow(2.0, recovered_items.size()), 0.01)
	return text + "\n[color=#" + Utils.SECONDARY_FONT_COLOR.to_html() + "]" + Text.text(tr("FOXLAB_RECOVER_CURRENT_CHANCE"), [str(current_chance) + "%"]) + "[/color]"
