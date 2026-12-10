extends "res://items/global/effect.gd"

static func get_id() -> String:
	return "foxlab_destroy_weapons"

func apply(player_index: int) -> void:
	var weapons_ref = RunData.get_player_weapons_ref(player_index)
	if weapons_ref.empty():
		return

	Utils.foxlab_log("[MECA] destroy_weapons_effect, meca parts num: ", RunData.get_player_meca_parts(player_index), " p" , player_index)

	var remained_weapon: WeaponData = Utils.get_rand_element(weapons_ref)
	var new_cursed_weapon_min_factor = 0.0
	var effects = []
	var curse_new_weapon = false
	var has_meca_weapon = false
	var meca_weapons = []
	for weapon in weapons_ref:
		if weapon.is_cursed:
			curse_new_weapon = true
			for effect in weapon.effects:
				new_cursed_weapon_min_factor = max(new_cursed_weapon_min_factor, effect.curse_factor)
		if weapon.is_meca:
			has_meca_weapon = true
			meca_weapons.append(weapon)

	var dlc_meca = null
	if has_meca_weapon:
		dlc_meca = Utils.foxlab_get_dlc("primal_dread")
	var meca_synthesis = has_meca_weapon and not curse_new_weapon

	var meca_debug_weapons = []
	for weapon in weapons_ref:
		meca_debug_weapons.append(weapon.my_id + "(meca:" + str(weapon.is_meca) + ",curse:" + str(weapon.is_cursed) + ",parts:" + str(ItemService.get_meca_parts(weapon)) + ")")
	Utils.foxlab_log("[MECA] destroy_weapons p", player_index, " synthesis=", meca_synthesis, " remained=", remained_weapon.my_id, " weapons=[", "\n".join(meca_debug_weapons), "]")

	var remained_modular = []
	if meca_synthesis and remained_weapon.is_meca and remained_weapon.tier < Tier.LEGENDARY:
		for effect in remained_weapon.effects:
			if effect is ModularEffect:
				remained_modular.append(effect.duplicate())

	var useless_weapon_num = 0
	for weapon in weapons_ref:
		if weapon != remained_weapon:
			var is_useless = true
			for effect in RunData.foxlab_duplicate_effects_for_copy(weapon):
				if Utils.foxlab_is_useless_weapon_effect(effect, remained_weapon):
					continue
				if meca_synthesis and weapon.is_meca and effect.key_hash == Keys.stat_evolution_hash:
					continue
				if not meca_synthesis and effect is ModularEffect:
					effect = foxlab_modular_to_plain(effect)
				is_useless = false
				effects.append(effect)
			if is_useless:
				useless_weapon_num += 1

	if not meca_synthesis:
		for weapon in meca_weapons:
			Utils.foxlab_log("[MECA] destroy refund ", weapon.my_id, " +", ItemService.get_meca_parts(weapon), " p", player_index)
			RunData.add_meca_parts(ItemService.get_meca_parts(weapon), player_index)
	RunData.remove_all_weapons(player_index)
	if useless_weapon_num > 0:
		RunData.add_stat(Keys.trees_hash, useless_weapon_num, player_index)

	# 升满
	while remained_weapon.upgrades_into != null:
		remained_weapon = remained_weapon.upgrades_into
	# 村好剑等特殊升级武器，直接检索
	if remained_weapon.tier < Tier.LEGENDARY:
		for weapon in ItemService.get_weapons():
			if weapon.weapon_id_hash == remained_weapon.weapon_id_hash and weapon.tier == Tier.LEGENDARY:
				remained_weapon = weapon
				break

	# 选中的武器是诅咒版，需要在下面重新诅咒
	if remained_weapon.is_cursed and remained_weapon.tier == Tier.LEGENDARY:
		remained_weapon = ItemService.get_element(ItemService.get_weapons(), remained_weapon.my_id_hash)

	remained_weapon = remained_weapon.duplicate()
	var adjusted_effects = remained_weapon.effects.duplicate()
	if meca_synthesis:
		if remained_weapon.is_meca:
			var fresh_effects = []
			for effect in remained_weapon.effects:
				fresh_effects.append(effect.duplicate())
			remained_weapon.effects = fresh_effects
		else:
			remained_weapon = dlc_meca.meca_item(remained_weapon, player_index, true)
		var total_parts: int = 0
		var total_power: int = 0
		var max_rank: int = 0
		for weapon in meca_weapons:
			total_parts += ItemService.get_meca_parts(weapon)
			total_power += dlc_meca.get_meca_power(weapon)
			max_rank = max(max_rank, weapon.meca_rank)
		dlc_meca.set_meca_parts(remained_weapon, total_parts)
		remained_weapon.meca_rank = max_rank
		dlc_meca.apply_meca_power(remained_weapon, total_power)
		Utils.foxlab_log("[MECA] destroy synth ", remained_weapon.my_id, " parts=", total_parts, " power=", total_power, " rank=", max_rank, " p", player_index)
		adjusted_effects = remained_weapon.effects.duplicate()
		for effect in remained_modular:
			adjusted_effects.append(effect)
	elif curse_new_weapon and remained_weapon.is_meca:
		Utils.foxlab_log("[MECA] destroy strip ", remained_weapon.my_id, " parts dropped ", ItemService.get_meca_parts(remained_weapon), " p", player_index)
		dlc_meca.apply_meca_power(remained_weapon, 0)
		remained_weapon.meca_rank = 0
		var stripped_effects = []
		for effect in remained_weapon.effects:
			if effect.key_hash == Keys.empty_hash and effect.text_key == ItemService.MECA_PARTS_TEXT_KEY:
				continue
			if effect is ModularEffect:
				effect = foxlab_modular_to_plain(effect)
			stripped_effects.append(effect)
		remained_weapon.effects = stripped_effects
		remained_weapon.is_meca = false
		adjusted_effects = stripped_effects.duplicate()
	for effect in effects:
		RunData.foxlab_adjust_weapon_effect(effect, remained_weapon)
		adjusted_effects.append(effect)

	remained_weapon.effects = adjusted_effects
	if meca_synthesis:
		foxlab_merge_modular_effects(remained_weapon)
	if curse_new_weapon:
		var dlc = Utils.foxlab_get_dlc("abyssal_terrors")
		if dlc != null:
			remained_weapon = dlc.curse_item(remained_weapon, player_index, false, new_cursed_weapon_min_factor)
	RunData.add_weapon(remained_weapon, player_index)
	RunData.emit_signal("foxlab_item_added", remained_weapon, 1, player_index)
	SoundManager.play(preload("res://resources/sounds/metal_small_movement_03.wav"))
	Utils.foxlab_log("[MECA] destroy_weapons_effect done, meca parts num: ", RunData.get_player_meca_parts(player_index), " p", player_index)

func foxlab_modular_to_plain(effect):
	var plain = Effect.new()
	plain.key = effect.key
	plain.key_hash = effect.key_hash
	plain.value = effect.value
	plain.effect_sign = effect.effect_sign
	return plain

func foxlab_merge_modular_effects(weapon: WeaponData) -> void:
	var modulars = []
	for effect in weapon.effects:
		if effect is ModularEffect:
			modulars.append(effect)
	if modulars.size() <= 1:
		return
	var merged = ItemService._merge_modular_effects(modulars)
	var cleaned = []
	for effect in weapon.effects:
		if effect is ModularEffect:
			continue
		cleaned.append(effect)
	cleaned.append_array(merged)
	weapon.effects = cleaned

func unapply(_player_index: int) -> void:
	pass
