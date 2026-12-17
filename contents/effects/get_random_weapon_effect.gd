extends "res://items/global/effect.gd"

const CHANCE_EQUIPPED_WEAPON: float = 0.10
const CHANCE_LEGENDARY_ITEM: float = 0.05
const CHANCE_BOOST_MELEE: float = 0.20
const CHANCE_CONST_WEAPON: float = 0.01
const MAX_BONUS_CHANCE: float = 0.25
const VALUE_BASE: int = 1
# item_axolotl, item_goldfish, item_mirror, item_anvil， weapon_captains_sword_3, weapon_stick_1
# item_foxlab_buddhas_hand, item_foxlab_mask, "item_hourglass"
var debug_item_name: Array = []

static func get_id() -> String:
	return "foxlab_get_rand_weapon"

func try_generate(player_index: int):
	var is_cursed:int = value != VALUE_BASE
	var meta = RunData.get_foxlab_buddhas_hand_meta(player_index)[is_cursed]
	if meta.weapon == null:
		meta.weapon = _get_rand_weapon(player_index)

func apply(player_index: int) -> void:
	var effects = RunData.get_player_effects(player_index)
	# [佛手堆栈数，正在佛手否]
	var stack_effect:Array = effects[Utils.foxlab_buddhas_hand_stack_hash]
	if stack_effect[1]:
		stack_effect[0] += 1
		return
	stack_effect[1] = true

	try_generate(player_index)
	var is_cursed:int = value != VALUE_BASE
	var meta = RunData.get_foxlab_buddhas_hand_meta(player_index)[is_cursed]
	Utils.foxlab_log("[BUDDHAS] apply p", player_index, " cursed=", is_cursed, " weapon=", meta.weapon.my_id, " weapon_id=", meta.weapon_id, " is_const=", meta.is_const_weapon, " item=", meta.item.my_id if meta.item != null else null, " extra_item_id=", meta.extra_item_id, " meca_choice=", meta.meca_choice)
	if meta.weapon.is_meca:
		var has_option = false
		for e in meta.weapon.effects:
			if e is EffectOption:
				has_option = true
				break
		if has_option:
			var meca_choice = meta.meca_choice
			if meca_choice < 0:
				meca_choice = Utils.get_rand_element([0, 1])
			meta.weapon = DLC2Data.change_effect_option_to_modular_effect(meta.weapon.duplicate(), meca_choice)
			meta.meca_choice = -1
	var new_weapon = RunData.add_weapon(meta.weapon, player_index)
	RunData.emit_signal("foxlab_weapon_added", new_weapon, player_index)
	if meta.is_const_weapon:
		RunData.add_tracked_value(player_index, Utils.item_foxlab_buddhas_hand_hash, 1)
	if meta.item != null:
		RunData.foxlab_add_item_triggering_stat_gain_effects(meta.item, player_index)
		RunData.emit_signal("foxlab_item_added", meta.item, 1, player_index)
		meta.item = null
		RunData.emit_signal("foxlab_item_gear_changed", player_index)
	meta.weapon = null

	_after_buddhas_hand(player_index, stack_effect)

func _after_buddhas_hand(player_index: int, stack_effect: Array) -> void:
	stack_effect[1] = false
	if stack_effect[0] > 0:
		stack_effect[0] -= 1
		apply(player_index)
	else:
		RunData.emit_signal("foxlab_weapon_gear_changed", player_index)

func unapply(_player_index: int) -> void:
	pass


func get_args(player_index: int) -> Array:
	if RunData.get_player_character(player_index) == null:
		return [tr("FOXLAB_RANDOM"), tr("FOXLAB_RANDOM"), Text.text(tr("EFFECT_FOXLAB_BUDDHAS_HAND_HINT"), [tr(key.to_upper())], [Sign.POSITIVE])]
	try_generate(player_index)
	var is_cursed:int = value != VALUE_BASE
	var meta = RunData.get_foxlab_buddhas_hand_meta(player_index)[is_cursed]
	return [
			meta.weapon_id, meta.extra_item_id,\
			tr("EFFECT_FOXLAB_BUDDHAS_HAND_CONST") if meta.is_const_weapon else tr("EFFECT_FOXLAB_BUDDHAS_HAND_BRICK")
			]

func _get_chance_success(base_chance: float, luck_chance: float)->bool:
	return Utils.get_chance_success(min(MAX_BONUS_CHANCE, base_chance * luck_chance))

func _get_rand_weapon(player_index: int) -> WeaponData:
	var luck_chance:float = 1.0 + Utils.get_stat(key_hash, player_index) / 100.0
	if RunData.current_wave > RunData.nb_of_waves:
		luck_chance /= (1.0 + RunData.get_endless_factor())
	var args = ItemService.GetRandItemForWaveArgs.new()
	args.increase_tier = value - 1
	args.owned_and_shop_items = []
	if RunData.get_nb_item(Keys.item_hourglass_hash, player_index) > 0:
		args.owned_and_shop_items.push_back(ItemService.get_element(ItemService.get_items(), Keys.item_hourglass_hash))

	var weapon = null
	# chance to get the same weapon equiped
	if _get_chance_success(CHANCE_EQUIPPED_WEAPON, luck_chance) and RunData.get_player_weapons_ref(player_index).size() > 0:
		var ref_weapon = Utils.get_rand_element(RunData.get_player_weapons_ref(player_index))
		if ref_weapon.can_be_looted:
			weapon = ItemService.get_element(ItemService.get_weapons(), ref_weapon.my_id_hash).duplicate()
	if weapon == null:
		weapon = ItemService._get_rand_item_for_wave(RunData.current_wave, player_index, ItemService.TierData.WEAPONS, args)
		# for debug
		while not weapon is WeaponData:
			weapon = ItemService._get_rand_item_for_wave(RunData.current_wave, player_index, ItemService.TierData.WEAPONS, args)
		weapon = weapon.duplicate()
	if weapon.type ==  WeaponData.Type.MELEE and _get_chance_success(CHANCE_BOOST_MELEE, luck_chance):
		var melee_stats = weapon.stats.duplicate()
		melee_stats.deal_dmg_on_return = true
		weapon.stats = melee_stats

	var item_for_effect = null

	if !debug_item_name.empty():
		var debug_item:String = Utils.get_rand_element(debug_item_name)
		var debug_item_hash = Keys.generate_hash(debug_item)
		if debug_item.begins_with("weapon_"):
			item_for_effect = ItemService.get_element(ItemService.get_weapons(), debug_item_hash)
		else:
			item_for_effect = ItemService.get_element(ItemService.get_items(), debug_item_hash)
	if item_for_effect == null:
		item_for_effect = Utils.get_rand_element(ItemService.get_weapons())
	if not Utils.foxlab_has_useful_weapon_effect(item_for_effect.effects, weapon):
		if _get_chance_success(CHANCE_LEGENDARY_ITEM, luck_chance):
			args.increase_tier = 3
			# items (except hourglass) can be get even if it may exceed the limited number
		item_for_effect = ItemService._get_rand_item_for_wave(RunData.current_wave, player_index, ItemService.TierData.ITEMS, args)
	else:
		item_for_effect = ItemService.apply_item_effect_modifications(item_for_effect, player_index)

	var is_cursed:int = value != VALUE_BASE
	var meta = RunData.get_foxlab_buddhas_hand_meta(player_index)[is_cursed]

	if not item_for_effect.get_category() == Category.WEAPON:
		if item_for_effect.replaced_by:
			meta.item = item_for_effect
		else:
			for effect in item_for_effect.effects:
				if effect.key_hash != item_for_effect.my_id_hash:
					continue
				if effect.custom_key_hash == Keys.duplicate_item_hash or effect.custom_key_hash == Keys.increase_tier_on_reroll_hash or effect.key_hash == Keys.item_hourglass_hash:
					meta.item = item_for_effect
					break

	var begin_effect = load("res://mods-unpacked/JonathanFox-FoxLab/contents/effects/weapon_text_effect.gd").new()
	var new_effects = [begin_effect]
	if meta.item == null:
		for effect in RunData.foxlab_duplicate_effects_for_copy(item_for_effect):
			if item_for_effect.get_category() == Category.WEAPON and Utils.foxlab_is_useless_weapon_effect(effect, weapon):
				continue
			new_effects.append(effect)
			if effect is SwapMaxMinStatEffect: # axolotl
				effect.has_been_applied = false
				effect.stats_swapped = effect._find_min_max_stat_keys(player_index)
			elif effect.get_id() == get_id():
				effect.debug_item_name = []
			else:
				RunData.foxlab_adjust_weapon_effect(effect, weapon)

	meta.weapon_id = Utils.foxlab_get_item_name_with_flavor(weapon)

	begin_effect.key = Utils.foxlab_get_item_name_with_flavor(item_for_effect)
	meta.extra_item_id = begin_effect.key
	begin_effect.text_key = "EFFECT_FOXLAB_WEAPON_TEXT"

	meta.is_const_weapon = 1
	if !_get_chance_success(CHANCE_CONST_WEAPON, luck_chance):
		var level_suffix = "" if weapon.tier == 0 else ("_%d" % [weapon.tier + 1])
		var break_effect = load("res://dlcs/dlc_1/weapons/melee/brick/%d/brick%s_effect_0.tres" % [weapon.tier + 1, level_suffix])
		new_effects.append(break_effect)
		meta.extra_item_id += tr("EFFECT_FOXLAB_LPAREN") + "[color=#%s]%s[/color]" % [ ProgressData.settings.color_negative, tr("EFFECT_FOXLAB_FRAGILE")] + tr("EFFECT_FOXLAB_RPAREN")
		begin_effect.key += tr("EFFECT_FOXLAB_LPAREN") + tr("EFFECT_FOXLAB_FRAGILE") + tr("EFFECT_FOXLAB_RPAREN")
		meta.is_const_weapon = 0
		weapon.effects.append_array(new_effects)
	elif meta.item == null:
		begin_effect.custom_key = "foxlab_const_effect_begin"
		begin_effect.custom_key_hash = Utils.foxlab_const_effect_begin_hash
		var end_effect = NullEffect.new()
		end_effect.text_key = "[EMPTY]"
		end_effect.custom_key = "foxlab_const_effect_end"
		end_effect.custom_key_hash = Utils.foxlab_const_effect_end_hash
		new_effects.append(end_effect)
		weapon.effects.append_array(new_effects)

	return weapon


