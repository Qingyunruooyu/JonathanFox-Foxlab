extends "res://dlcs/dlc_2/dlc_2_data.gd"

const FOXLAB_MUTATION_COPY_BLACKLIST_IDS = {
	"foxlab_all_or_nothing": true,
	"foxlab_apply_only": true,
	"foxlab_camp_bonus": true,
	"foxlab_destroy_weapons": true,
	"foxlab_entity_price": true,
	"foxlab_gain_stat_query": true,
	"foxlab_get_item": true,
	"foxlab_get_rand_character": true,
	"foxlab_get_rand_weapon": true,
	"foxlab_magician": true,
	"foxlab_multiply_stat": true,
	"foxlab_set_stat": true,
	"foxlab_stat_gain_mod": true,
	"foxlab_stat_query": true,
	"foxlab_stat_recover": true,
	"foxlab_stats_end_of_wave_after_wave": true,
	"foxlab_swap_stats": true,
	"foxlab_take_away": true,
	"foxlab_task": true,
	"foxlab_uv_lamp": true,
	"foxlab_weapon_class_price": true,
	"foxlab_weapon_gain_stat_for_every_stat": true,
	"foxlab_weapon_slow_on_hit": true,
	"foxlab_weapon_text": true,
	"linear_scaling_effect": true,
}

const FOXLAB_MUTATION_COPY_BLACKLIST_TEXT_KEYS = {
	"EFFECT_FOXLAB_ANVIL": true,
	"EFFECT_FOXLAB_CAT_SHOP_EFFECT": true,
	"EFFECT_FOXLAB_CRISIS": true,
	"EFFECT_FOXLAB_DANTE": true,
	"EFFECT_FOXLAB_EXTRA_ITEM_IN_CRATE_DUAL": true,
	"EFFECT_FOXLAB_FAST_ON_HIT": true,
	"EFFECT_FOXLAB_FOOD_PRICE": true,
	"EFFECT_FOXLAB_FUNNEL_SPAWN": true,
	"EFFECT_FOXLAB_IGNORE_NEARBY_ENEMY": true,
	"EFFECT_FOXLAB_MOM_LANDMINE_SPAWN": true,
	"EFFECT_FOXLAB_NO_BIG_COOLDOWN": true,
	"EFFECT_FOXLAB_SPACETIME_MACHINE": true,
	"EFFECT_FOXLAB_SPACETIME_MACHINE_YANG": true,
	"EFFECT_FOXLAB_SPACETIME_MACHINE_YIN": true,
	"EFFECT_FOXLAB_STAT_PERCENT_DEC_END_OF_WAVE": true,
	"EFFECT_FOXLAB_VAGABOND_FRUIT_NEG": true,
	"EFFECT_FOXLAB_VAGABOND_FRUIT_POS": true,
	"EFFECT_FOXLAB_WEAPON_STRUCT_BONUS": true,
	"EFFECT_FOXLAB_WORMHOLE_UPGRADE": true,
	"EFFECT_STAT_ON_EVERY_STEP_VALID_LOWEST_TWO": true,
}

var _foxlab_capped_keys = {
	Utils.foxlab_spawn_landmine_on_entering_birth_area_hash : Utils.FOXLAB_MOM_LANDMINE_MAX_PER_WAVE
	}

# TODO(jona): vanilla bug
var _foxlab_plural_marker_keys = {
	Keys.bounce_hash: "effect_bouncing_plural",
	Keys.piercing_hash: "effect_piercing_plural",
	Keys.free_rerolls_hash: "effect_free_shop_reroll_plural",
	Keys.gold_on_cursed_enemy_kill_hash: "effect_gold_on_cursed_enemy_kill_plural",
	Keys.burning_spread_hash: "effect_burning_spread_plural",
	Keys.trees_hash: "effect_trees_plural",
	Keys.hit_protection_hash: "effect_hit_protection_plural",
}

var _foxlab_mutation_rules_initialized = false
var _foxlab_mutation_context_player: int = -1


func _foxlab_init_mutation_rules() -> void:
	if _foxlab_mutation_rules_initialized:
		return

	mutation_copy_blacklist.append_array([
		Utils.foxlab_ball_lightning_hash,
		Utils.foxlab_bonus_item_on_bought_hash,
		Utils.foxlab_bonus_reroll_weapon_tier_hash,
		Utils.foxlab_charm_all_when_fully_heal_hash,
		Utils.foxlab_copy_weapon_on_summon_birth_hash,
		Utils.foxlab_effect_receive_item_at_wave_hash,
		Utils.foxlab_effect_receive_item_at_wave_end_hash,
		Utils.foxlab_force_remove_on_reroll_hash,
		Utils.foxlab_gain_scapegoat_no_hurt_hash,
		Utils.foxlab_increase_tier_on_rerolls_hash,
		Utils.foxlab_instant_poisoned_attracting_hash,
		Utils.foxlab_knockback_aura_hash,
		Utils.foxlab_mask_fail_refund_hash,
		Utils.foxlab_multiply_stats_half_wave_hash,
		Utils.foxlab_multiply_stats_end_of_wave_hash,
		Utils.foxlab_scapegoat_no_heal_hash,
		Utils.foxlab_spawn_enemy_via_gold_bag_hash,
		Utils.foxlab_stats_end_of_wave_after_wave_hash,
		Utils.foxlab_temp_stats_on_structure_crit_hash,
		Utils.foxlab_weapon_class_explode_hash,
	])
	mutation_boolean_keys.append_array([
		Utils.foxlab_add_xp_on_getting_gold_hash,
		Utils.foxlab_assemble_tracker_on_hurt_hash,
		Utils.foxlab_bounce_player_projectile_hash,
		Utils.foxlab_burning_proof_hash,
		Utils.foxlab_buy_item_increase_tier_hash,
		Utils.foxlab_curse_item_by_price_hash,
		Utils.foxlab_faceless_enable_upgrade_on_transform_hash,
		Utils.foxlab_gain_stat_on_mutate_hash,
		Utils.foxlab_instant_burn_hash,
		Utils.foxlab_item_upgrade_hash,
		Utils.foxlab_keep_random_weapon_hash,
		Utils.foxlab_lost_hp_on_losing_gold_hash,
		Utils.foxlab_material_ctrl_hash,
		Utils.foxlab_no_trees_hash,
		Utils.foxlab_piercing_is_bounce_hash,
		Utils.foxlab_remember_shop_items_hash,
		Utils.foxlab_turret_target_hash,
	])
	mutation_cumulative_explosion_keys.append(Utils.foxlab_explode_on_burn_hash)
	mutation_saturating_chance_keys.append_array([
		Utils.foxlab_upgrade_locked_item_on_reroll_hash,
		Utils.foxlab_mutate_alive_enemy,
		Keys.accuracy_hash,
	])
	mutation_saturating_chance_custom_keys.append(Utils.foxlab_landmines_on_death_chance_hash)
	mutation_scaled_value2_keys.append(Utils.foxlab_heal_when_kill_nearby_hash)
	var min_scale_entries = {
		Utils.foxlab_projectile_on_hit_hash: 0.7,
		Utils.foxlab_projectile_on_enemy_type_change_hash: 0.7,
		Utils.foxlab_different_enemy_hash: 0.7,
		Utils.foxlab_level_up_bonus_crate_hash: 0.5,
	}
	mutation_min_scale.merge(min_scale_entries)
	mutation_marker_plural_text_keys.merge(_foxlab_plural_marker_keys)
	_foxlab_mutation_rules_initialized = true


func _foxlab_has_character(char_hash: int, player_index: int) -> bool:
	return player_index >= 0 and RunData.get_nb_item(char_hash, player_index) > 0

func _foxlab_is_key_capped(effect, player_index):
	if player_index >= 0:
		return effect.key_hash in _foxlab_capped_keys and RunData.get_player_effect(effect.key_hash, player_index) >= _foxlab_capped_keys[effect.key_hash]
	return false


func _foxlab_is_same_plural_family(a, b) -> bool:
	var a_text: String = a.text_key.to_lower()
	var b_text: String = b.text_key.to_lower()
	return a_text == b_text or a_text + "_plural" == b_text or b_text + "_plural" == a_text


######## 扩展 ######

func mutant_item(item_data, player_index: int):
	_foxlab_mutation_context_player = player_index
	var result = .mutant_item(item_data, player_index)
	_foxlab_mutation_context_player = -1
	return result


func meca_item(item_data, player_index: int, do_not_add_effect: bool = false):
	var result = .meca_item(item_data, player_index, do_not_add_effect)
	if do_not_add_effect:
		return result
	var modifications: int = RunData.get_player_effect(Utils.foxlab_meca_upgrade_modifications_hash, player_index)
	if modifications == 0:
		return result
	for effect in result.effects:
		if effect is EffectOption:
			effect.value = int(effect.value * (1.0 + modifications / 100.0))
	return result


func _boost_evolved_structure_effect(effect, base_effect, power: int):
	var boosted = ._boost_evolved_structure_effect(effect, base_effect, power)
	if boosted != effect and boosted != base_effect and boosted is StructureEffect and not boosted.is_cursed:
		boosted.curse_factor = Utils.FOXLAB_MECA_STRUCTURE_CURSE_MARKER
	return boosted


func can_effect_be_copied_by_mutation(effect, player_index: int = -1) -> bool:
	_foxlab_init_mutation_rules()
	if FOXLAB_MUTATION_COPY_BLACKLIST_IDS.has(effect.get_id()):
		return false
	if FOXLAB_MUTATION_COPY_BLACKLIST_TEXT_KEYS.has(effect.text_key.to_upper()):
		return false
	if effect.custom_key_hash == Utils.foxlab_gain_stat_every_killed_enemies_hash and effect.value2 <= 0:
		return false
	if player_index >= 0 and effect.key_hash == Keys.consumable_heal_hash \
			and _foxlab_has_character(Utils.character_foxlab_alchemist_hash, player_index):
		return false
	if player_index >= 0 and _foxlab_has_character(Utils.character_foxlab_antimatter_hash, player_index) \
			and RunData.get_stat_gain(effect.key_hash, player_index) < 0.0:
		return false
	if player_index >= 0 and effect.key_hash == Utils.foxlab_recover_lost_item_hash:
		var chance: int = RunData.get_player_effect(Utils.foxlab_recover_lost_item_hash, player_index)
		if chance >= MAX_USEFUL_CHANCE:
			return false
	if _foxlab_is_key_capped(effect, player_index):
		return false
	return .can_effect_be_copied_by_mutation(effect, player_index)


func _scale_copied_effect(effect, player_index: int) -> void:
	if effect.key_hash == Utils.foxlab_projectile_on_hit_hash:
		effect.value = max(1, int(ceil(abs(effect.value) * pow(get_mutation_scale(player_index), 2.0))))
		return
	._scale_copied_effect(effect, player_index)
	if effect.custom_key_hash == Utils.foxlab_gain_stat_every_killed_enemies_hash and effect.value2 > 0:
		effect.value2 = int(ceil(effect.value2 / get_mutation_scale(player_index)))


func _can_merge_tumor_effects(a, b) -> bool:
	if a.custom_key_hash == Utils.foxlab_heal_when_kill_nearby_hash or b.custom_key_hash == Utils.foxlab_heal_when_kill_nearby_hash:
		return false
	if a.key_hash == b.key_hash and _foxlab_plural_marker_keys.has(a.key_hash) and _foxlab_is_same_plural_family(a, b):
		var a_text: String = a.text_key
		a.text_key = b.text_key
		var merged: bool = ._can_merge_tumor_effects(a, b)
		a.text_key = a_text
		return merged
	return ._can_merge_tumor_effects(a, b)


func _get_removable_negative_effect_indexes(item_data) -> Array:
	_foxlab_init_mutation_rules()
	var indexes = ._get_removable_negative_effect_indexes(item_data)
	var player_index: int = _foxlab_mutation_context_player
	if player_index < 0:
		return indexes
	var has_alchemist: bool = _foxlab_has_character(Utils.character_foxlab_alchemist_hash, player_index)
	var has_antimatter: bool = _foxlab_has_character(Utils.character_foxlab_antimatter_hash, player_index)
	if not has_alchemist and not has_antimatter:
		return indexes
	for i in range(indexes.size() - 1, -1, -1):
		var effect = item_data.effects[indexes[i]]
		if (has_alchemist and effect.key_hash == Keys.consumable_heal_hash) \
				or (has_antimatter and RunData.get_stat_gain(effect.key_hash, player_index) < 0.0):
			indexes.remove(i)
	return indexes
