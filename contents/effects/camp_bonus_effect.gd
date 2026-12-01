extends "res://items/global/effect.gd"

static func get_id() -> String:
	return "foxlab_camp_bonus"

func apply(player_index: int) -> void:
	var resolved = get_applied_value(player_index)
	RunData.get_player_effect(Utils.foxlab_camp_bonus_hash, player_index).push_back([key_hash, resolved])
	_foxlab_add(resolved, player_index)

func unapply(player_index: int) -> void:
	var applied = RunData.get_player_effect(Utils.foxlab_camp_bonus_hash, player_index)
	for i in applied.size():
		if applied[i][0] == key_hash:
			_foxlab_add(- applied[i][1], player_index)
			applied.remove(i)
			return

func get_applied_value(player_index: int):
	var magnitude = abs(value)
	if key_hash == Keys.stat_curse_hash:
		return magnitude if Utils.foxlab_is_dlc_stat_active(Keys.stat_curse_hash) else 0
	if not Utils.foxlab_is_dlc_stat_active(Keys.stat_evolution_hash):
		return 0
	var evolution = RunData.get_player_effect(Keys.stat_evolution_hash, player_index)
	if evolution > ItemService.EVOLUTION_CAMP_LOCK_THRESHOLD:
		return magnitude
	if evolution < - ItemService.EVOLUTION_CAMP_LOCK_THRESHOLD:
		return - magnitude
	return 0

func get_text(player_index: int, colored: bool = true) -> String:
	if get_applied_value(player_index) == 0:
		return ""
	return .get_text(player_index, colored)

func get_evolution_sign(player_index: int) -> int:
	if RunData.is_dual_evolution(player_index):
		return Sign.POSITIVE
	return Sign.EVOLUTION_MECA if get_applied_value(player_index) > 0 else Sign.EVOLUTION_MUTANT

func _foxlab_add(delta: int, player_index: int) -> void:
	if delta == 0:
		return
	RunData.get_player_effects(player_index)[key_hash] += delta
	Utils.reset_stat_cache(player_index)
