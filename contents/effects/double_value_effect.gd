extends "res://effects/items/double_value_effect.gd"

# TODO(jona): vanilla bug
static func get_id() -> String:
	return "foxlab_double_value"

func apply(player_index: int) -> void:
	if key_hash == Keys.empty_hash: return

	var effects = RunData.get_player_effects(player_index)
	if storage_method == StorageMethod.KEY_VALUE:
		var effect_items: Array = effects[custom_key_hash]
		for existing_item in effect_items:
			if existing_item[0] == key_hash:
				existing_item[1] += value
				return
		effect_items.push_back([key_hash, value, value2])
	else:
		.apply(player_index)
	Utils.reset_stat_cache(player_index)


func unapply(player_index: int) -> void:
	if key_hash == Keys.empty_hash: return

	var effects = RunData.get_player_effects(player_index)
	if storage_method == StorageMethod.KEY_VALUE:
		var effect_items: Array = effects[custom_key_hash]
		for i in effect_items.size():
			var effect_item = effect_items[i]
			assert(effect_item[0] is int)
			if effect_item[0] == key_hash:
				effect_item[1] -= value
				if effect_item[1] == 0:
					effect_items.remove(i)
				return
	else:
		.apply(player_index)
	Utils.reset_stat_cache(player_index)
