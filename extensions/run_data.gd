extends "res://singletons/run_data.gd"

#孟婆相关
var foxlab_remembered_items = [ [], [], [], [] ]
var foxlab_remembered_weapons = [ [], [], [], [] ]
var foxlab_broken_remembered_weapons = [ [], [], [], [] ]
var foxlab_shop_items = [ [], [], [], [] ]
var _foxlab_forgetting = false
var _foxlab_pending_memory_markers = []

#鬼差相关
var foxlab_is_midnight = [false, false, false, false]

#替罪羊相关
var foxlab_scapegoat_no_hurt = [[], [], [], []]
var foxlab_nb_died_scapegoat = [0, 0, 0, 0]

#面具相关，面具成功触发时发出信号
signal foxlab_sec_char_changed(new_characters, player_index)
#佛手相关，敌袭过程中增加佛手，会同步增加武器到对局
signal foxlab_weapon_added(new_weapon, player_index)
signal foxlab_item_added(new_item, item_num, player_index)
#刷新商店的道具/武器仓库界面
signal foxlab_item_gear_changed(player_index)
signal foxlab_weapon_gear_changed(player_index)
signal foxlab_gear_recovered(item_data, player_index)

# 当前存活的构筑物（包括宠物类构筑物）
var foxlab_current_living_structures= 0
#当前存活的敌人的种类数
var foxlab_current_different_enemies= 0

#紫外线灯相关，enemy_id_hash -> 当前被照射（暴露）的该类敌人实例数
var foxlab_exposed_enemies = {}

#紫外线灯相关，缓存各玩家的紫外印记道具（effects 为该玩家背包内全部 CharacterData（含主角）
#过滤后的 effects 扁平数组），dirty 时在 get_foxlab_backpack_char_effects 中惰性重建新印记；
#紫外灯照射区按玩家进入次数以印记为单位整组 apply/unapply（多灯叠加，灯持有进入时的印记引用保证 unapply 配对）
var foxlab_backpack_char_effects = [null, null, null, null]
var _foxlab_backpack_char_effects_dirty = [true, true, true, true]

var foxlab_current_picking_player = -1

var foxlab_killed_by_textures = [null, null, null, null]

var foxlab_extra_enemy_groups = []
# null: 未生成， false: 额外敌人不够多, true：额外敌人够多，Main的_is_horde_wave置为true
var foxlab_is_horde_wave = null

# 次要角色的限制/偏好列表
# {角色my_id_hash: {count: 引用计数, wanted_tags: [...], banned_items: [...], banned_item_groups: [...], banned_upgrades: [...], banned_meca_stats: [...]}}
# 主角（current_character）不登记；数组为登记时的静态快照；供ItemService生成道具时，合并到主角
var foxlab_extra_char_restrictions = [{}, {}, {}, {}]


const FOXLAB_AURA_UNSAFE_EFFECT_IDS = {
	"foxlab_alter_append": true,
	"foxlab_apply_only": true,
	"foxlab_destroy_weapons": true,
	"foxlab_food_price": true,
	"foxlab_get_item": true,
	"foxlab_get_rand_character": true,
	"foxlab_get_rand_weapon": true,
	"foxlab_set_stat": true,
	"foxlab_stat_recover": true,
	"foxlab_stats_end_of_wave_after_wave": true,
	"foxlab_swap_stats": true,
	"foxlab_take_away": true,
	"foxlab_convert_remainder": true,
}

var FOXLAB_AURA_BLACKLIST_EFFECT = {
	Keys.map_size_hash:  true,
	Keys.hp_start_wave_hash: true,
	Keys.extra_item_in_crate_hash: true,
	Keys.item_box_recycling_gains_hash: true,
	Keys.dig_sites_hash: true,
	Keys.level_upgrades_modifications_hash: true,
	Keys.knockback_aura_hash: true,
	Keys.extra_loot_aliens_hash: true,
	Keys.starting_item_hash: true,
	Keys.starting_weapon_hash: true,
	Keys.cursed_starting_item_hash: true,
	Keys.cursed_starting_weapon_hash: true,
	Keys.next_level_xp_needed_hash: true,
	Keys.guaranteed_shop_items_hash: true,
	Keys.weapon_slot_upgrades_hash: true,
	Keys.specific_items_price_hash: true,
	Keys.effect_mutate_end_of_wave_hash: true,
	Keys.effect_no_weapon_in_shop_hash: true,
	Keys.upgrade_random_weapon_hash: true,
	Keys.extra_starting_weapon_choices_hash: true,
	Keys.effect_mixing_up_wave_hash: true,
	Keys.burn_weapon_hash: true,
}

func foxlab_add_item_triggering_stat_gain_effects(item_data, player_index: int) -> void :
	var triggers_before: bool = _triggers_stat_gain_effects
	if item_data is ItemData and not item_data is UpgradeData and not item_data is CharacterData and not item_data is ConsumableData:
		_triggers_stat_gain_effects = true
	else:
		_triggers_stat_gain_effects = false
	add_item(item_data, player_index)
	_triggers_stat_gain_effects = triggers_before

func foxlab_remember_item(item, player_index: int):
	var previous_remembered:Array = get_player_effect(Utils.foxlab_previous_remembered_hash, player_index)
	# Utils.foxlab_log("item: %s, cursed: %s" % [tr(item.name), item.is_cursed])
	if item.my_id_hash in previous_remembered:
		# Utils.foxlab_log("already remembered")
		return

	if item.get_category() == Category.WEAPON:
		var weapon = item as WeaponData
		for effect in weapon.effects:
			if not Utils.foxlab_is_weapon_bound_effect(effect):
				foxlab_remembered_weapons[player_index].push_back(weapon)
				break
	else:
		foxlab_add_item_triggering_stat_gain_effects(item, player_index)
		if item.my_id_hash == Keys.item_hungry_hungry_dinosaur_hash:
			var added_items = players_data[player_index].items
			for i in range(added_items.size() - 1, -1, -1):
				if added_items[i].my_id_hash == item.my_id_hash:
					item = added_items[i]
					break
		foxlab_remembered_items[player_index].push_back(item as ItemData)

func foxlab_modify_weapon(player_index: int):
	if foxlab_remembered_weapons[player_index].empty():
		return
	var begin_effect = NullEffect.new()
	begin_effect.key = "foxlab_remember_shop_items"
	begin_effect.key_hash = Utils.foxlab_remember_shop_items_hash
	begin_effect.custom_key = "foxlab_remembered_effect_begin"
	begin_effect.custom_key_hash = Utils.foxlab_remembered_effect_begin_hash
	begin_effect.text_key = "foxlab_effect_remembered_weapon"
	begin_effect.value = current_wave
	var end_effect = NullEffect.new()
	end_effect.text_key = "[EMPTY]"
	end_effect.custom_key = "foxlab_remembered_effect_end"
	end_effect.custom_key_hash = Utils.foxlab_remembered_effect_end_hash
	var useless: Array = []
	for _i in foxlab_remembered_weapons[player_index].size():
		useless.append(true)
	for weapon in get_player_weapons_ref(player_index):
		if weapon == players_data[player_index].selected_weapon:
			players_data[player_index].selected_weapon = players_data[player_index].selected_weapon.duplicate()
		var marker_appended: bool = false
		for i in foxlab_remembered_weapons[player_index].size():
			var new_effects:Array = foxlab_get_effects_from_another_weapon(weapon, foxlab_remembered_weapons[player_index][i], false)
			if new_effects.empty():
				continue
			Utils.reset_stat_cache(player_index)
			for effect in new_effects:
				effect.apply(player_index)
			if not marker_appended:
				weapon.effects.append(begin_effect)
				marker_appended = true
			weapon.effects.append_array(new_effects)
			useless[i] = false
		if marker_appended:
			weapon.effects.append(end_effect)
	if false in useless:
		_foxlab_pending_memory_markers.append(begin_effect)
	for i in range(useless.size() - 1, -1, -1):
		if useless[i]:
			foxlab_remembered_weapons[player_index].remove(i)
	LinkedStats.reset_player(player_index)

func foxlab_update_remembered_item(player_index: int):
	var previous_remembered:Array = get_player_effect(Utils.foxlab_previous_remembered_hash, player_index)
	previous_remembered.clear()
	var previous_remembered_names:Array = get_player_effect(Utils.foxlab_previous_remembered_names_hash, player_index)
	previous_remembered_names.clear()
	for item in foxlab_remembered_items[player_index]:
		previous_remembered.append(item.my_id_hash)
		previous_remembered_names.append(Utils.foxlab_get_item_name_with_flavor(item))
	for weapon in foxlab_remembered_weapons[player_index]:
		previous_remembered.append(weapon.my_id_hash)
		previous_remembered_names.append(Utils.foxlab_get_item_name_with_flavor(weapon))
	RunData.add_tracked_value(player_index, Utils.character_foxlab_mnemosyne_hash, previous_remembered.size())

# 大部分时候没用，非主角位置的孟婆，记忆了商店的面具道具将孟婆换掉之后
# 由于已经没有孟婆了，敌袭结束记忆保留，如果之后面具再次随机出孟婆，如果前一次孟婆的记忆还在，会重复添加
func foxlab_forget_item_entry(player_index:int):
	foxlab_remembered_weapons[player_index].clear()
	foxlab_remembered_items[player_index].clear()
	foxlab_broken_remembered_weapons[player_index].clear()

func foxlab_pop_remembered_segment(weapon) -> Array:
	var popped = []
	var effects: Array = weapon.effects
	var segments = []
	var begin_index = -1
	for i in effects.size():
		var effect = effects[i]
		if effect.custom_key_hash == Utils.foxlab_remembered_effect_begin_hash:
			begin_index = i if effect.value == current_wave else -1
		elif effect.custom_key_hash == Utils.foxlab_remembered_effect_end_hash and begin_index != -1:
			segments.append([begin_index, i])
			begin_index = -1
	for s in range(segments.size() - 1, -1, -1):
		for j in range(segments[s][1], segments[s][0] - 1, -1):
			popped.append(effects.pop_at(j))
	return popped

func foxlab_forget_a_weapon(weapon, player_index):
	Utils.reset_stat_cache(player_index)
	for effect in foxlab_pop_remembered_segment(weapon):
		effect.unapply(player_index)

var FOXLAB_FORGET_PRESERVED_NEXT_WAVE_KEYS = {
	Keys.extra_loot_aliens_next_wave_hash: true,
	Keys.hp_start_next_wave_hash: true,
	Keys.stats_next_wave_hash: true,
	Keys.extra_enemies_next_wave_hash: true,
	Keys.generate_hash("fantasy_extra_elites_next_wave"): true,
}

func foxlab_forget_item(player_index: int):
	var effects = RunData.get_player_effects(player_index)
	var preserved: Dictionary = {}
	for key_hash in FOXLAB_FORGET_PRESERVED_NEXT_WAVE_KEYS:
		if effects.has(key_hash):
			var value = effects[key_hash]
			preserved[key_hash] = value.duplicate(true) if value is Array else value
	if not foxlab_remembered_items[player_index].empty():
		for item in foxlab_remembered_items[player_index]:
			if item in players_data[player_index].items:
				# Utils.foxlab_log("item num: %d/%d" % [ get_nb_item(item.my_id_hash, player_index), players_data[player_index].items.size() ])
				foxlab_remove_item_from_end(item, player_index, false)
				# Utils.foxlab_log("remove %s, curse: %s, item num: %d/%d" % [ item.my_id, str(item.is_cursed), get_nb_item(item.my_id_hash, player_index), players_data[player_index].items.size() ])
		#被临时道具顶掉了角色外观，恢复回来
		if not ProgressData.settings.no_item_appearance:
			add_item_displayed(players_data[player_index].current_character, player_index)
		foxlab_remembered_items[player_index].clear()

	if not foxlab_remembered_weapons[player_index].empty():
		for weapon in get_player_weapons_ref(player_index):
			foxlab_forget_a_weapon(weapon, player_index)
		foxlab_remembered_weapons[player_index].clear()
		LinkedStats.reset_player(player_index)

	if not foxlab_broken_remembered_weapons[player_index].empty():
		for weapon in foxlab_broken_remembered_weapons[player_index]:
			foxlab_pop_remembered_segment(weapon)
		foxlab_broken_remembered_weapons[player_index].clear()

	for key_hash in preserved:
		effects[key_hash] = preserved[key_hash]

func foxlab_adjust_weapon_effect(effect, weapon):
	if effect is WeaponStackEffect: # stick
		effect.weapon_stacked_name = weapon.name
		effect.weapon_stacked_id = weapon.weapon_id
		effect.weapon_stacked_id_hash = weapon.weapon_id_hash
	elif effect is PercentDamageEffect: # lute etc
		effect.source_id = weapon.weapon_id
		effect.source_id_hash = weapon.weapon_id_hash
	elif effect.custom_key == "yztato_destory_weapons":
		effect.key = weapon.weapon_id #保留的是武器大名，不是带等级的my_id
		effect.key_hash = weapon.weapon_id_hash #保留的是武器大名，不是带等级的my_id

# 复制某武器/道具的效果到另一把武器时的统一清洗（孟婆记忆、无面附魔、佛手附加共用）：
# 机械化来源未购买时带两个未选择的EffectOption，随机保留一个并降级为普通Effect
# （EffectOption在描述界面不渲染），跳过另一个和机械零件计数条目；返回duplicate后的效果数组
func foxlab_duplicate_effects_for_copy(item_data) -> Array:
	var option_indexes: Array = []
	for i in item_data.effects.size():
		if item_data.effects[i] is EffectOption:
			option_indexes.append(i)
	var skip_index: int = -1
	if option_indexes.size() >= 2:
		var meca_choice: int = item_data.get_meta("foxlab_meca_choice", -1)
		if meca_choice == 0 or meca_choice == 1:
			skip_index = option_indexes[1 - meca_choice]
		else:
			skip_index = Utils.get_rand_element(option_indexes)
	var duplicated: Array = []
	for i in item_data.effects.size():
		var effect = item_data.effects[i]
		if i == skip_index:
			continue
		if effect.key_hash == Keys.empty_hash and effect.text_key == ItemService.MECA_PARTS_TEXT_KEY:
			continue
		effect = effect.duplicate()
		if effect is EffectOption:
			var chosen = Effect.new()
			chosen.key = effect.key
			chosen.key_hash = effect.key_hash
			chosen.value = effect.value
			chosen.effect_sign = effect.effect_sign
			effect = chosen
		duplicated.append(effect)
	return duplicated

func foxlab_get_effects_from_another_weapon(weapon, weapon_for_effect, is_const_effect: bool) -> Array:
	var begin_effect = load("res://mods-unpacked/JonathanFox-FoxLab/contents/effects/weapon_text_effect.gd").new()
	begin_effect.key = Utils.foxlab_get_item_name_with_flavor(weapon_for_effect)
	begin_effect.text_key = "EFFECT_FOXLAB_WEAPON_TEXT"
	if is_const_effect:
		begin_effect.custom_key = "foxlab_const_effect_begin"
		begin_effect.custom_key_hash = Utils.foxlab_const_effect_begin_hash
	var new_effects = []
	for effect in foxlab_duplicate_effects_for_copy(weapon_for_effect):
		if Utils.foxlab_is_useless_weapon_effect(effect, weapon):
			continue
		new_effects.append(effect)
		foxlab_adjust_weapon_effect(effect, weapon)
	if new_effects.empty():
		return new_effects
	new_effects.push_front(begin_effect)
	if is_const_effect:
		var end_effect = NullEffect.new()
		end_effect.text_key = "[EMPTY]"
		end_effect.custom_key = "foxlab_const_effect_end"
		end_effect.custom_key_hash = Utils.foxlab_const_effect_end_hash
		new_effects.append(end_effect)
	return new_effects

func get_foxlab_buddhas_hand_meta(player_index: int):
	return players_data[player_index].foxlab_buddhas_hand_meta

func get_foxlab_mask_meta(player_index: int):
	return players_data[player_index].foxlab_mask_meta

func foxlab_process_gold(value: int, player_index: int):
	if value > 0:
		if RunData.get_player_effect_bool(Utils.foxlab_add_xp_on_getting_gold_hash, player_index):
			if wave_in_progress:
				add_xp(value, player_index)
			else:
				RunData.get_player_effects(player_index)[Utils.foxlab_pending_xp_hash] += value
	elif value < 0:
		if RunData.get_player_effect_bool(Utils.foxlab_lost_hp_on_losing_gold_hash, player_index):
			RunData.get_player_effects(player_index)[Utils.foxlab_lost_hp_hash] -= value
			if wave_in_progress:
				emit_signal("healing_effect", 0, player_index, Keys.empty_hash)

func foxlab_is_wave_started() -> bool:
	return get_player_effect_bool(Utils.foxlab_wave_started_hash, 0)

# 这个调用是为了避免原版remove_item，unapply和erase实际上不是同一个对象的问题
func foxlab_remove_item_by_index(index: int, player_index: int, apply_replacement: bool = true) -> void :
	var removed_items = players_data[player_index].items
	var removed_item = removed_items[index]
	if removed_item.my_id_hash == Keys.item_hungry_hungry_dinosaur_hash:
		var dino_rank = 0
		for i in range(index):
			if removed_items[i].my_id_hash == removed_item.my_id_hash:
				dino_rank += 1
		var dino_pets = get_player_effect(Keys.stat_pets_hash, player_index)
		var pet_rank = 0
		for i in dino_pets.size():
			var pet = dino_pets[i]
			if not "fruits_eaten" in pet or pet.added_by_mutation:
				continue
			if pet_rank == dino_rank:
				if i > 0:
					dino_pets.remove(i)
					dino_pets.push_front(pet)
				break
			pet_rank += 1
	var item = players_data[player_index].items.pop_at(index)
	_update_item_caches(item, player_index)
	unapply_item_effects(item, player_index)
	remove_item_displayed(item, player_index)
	update_item_related_effects(player_index)
	LinkedStats.reset_player(player_index)

	if apply_replacement and item.replaced_by:
		foxlab_add_item_triggering_stat_gain_effects(item.replaced_by, player_index)

# item_data必须是已经在get_player_items_ref里的对象，这里为什么重写函数：
# 从存档反序列化恢复的游戏，如果初始物品相同且有构筑物等append(self)的效果，需要找到第一个相同的，才不会错位（例如炼丹师+陷阱大师的地雷）
# 这是由于RunData.remove_item写得有问题，里面erase的item和unapply_item_effect的item可能不是同一个，只是序列化之后的结果相同
# 同理，RunData.remove_weapon旧版也有这个问题，erase的weapon和unapply_item_effect的weapon不一样（比如只装备6个白扳手，乱序卖光后仍残留炮塔即典型症状）
# 不过1.2.0.8已修复：remove_weapon改为按实例全等匹配，erase与after_weapon_removed/unapply作用同一实例，未命中时直接返回0、不再调after_weapon_removed
func foxlab_remove_item_from_end(item_data, player_index: int, apply_replacement: bool = true) -> void:
	var items = get_player_items_ref(player_index)
	for i in range(items.size() - 1, -1, -1):
		if item_data == items[i]:
			foxlab_remove_item_by_index(i, player_index, apply_replacement)
			break

func foxlab_item_recycle_test():
	var failed_items = []
	for item in ItemService.get_items() + ItemService.get_characters():
		if item.my_id in failed_items:
			continue
		Utils.foxlab_log("test ", item.my_id)
		foxlab_add_item_triggering_stat_gain_effects(item, 0)
		remove_item(item, 0, false, false)
		if not item.can_be_looted or item is CharacterData:
			continue
		var new_item = ItemService.apply_item_effect_modifications(item, 0)
		foxlab_add_item_triggering_stat_gain_effects(new_item, 0)
		remove_item(new_item, 0, false, false)
	return true

func _foxlab_try_recover_lost_item(item_data: Resource, player_index: int) -> void:
	if _foxlab_forgetting:
		return
	if item_data == null or not item_data.can_be_looted:
		return
	if not (item_data is WeaponData or item_data is ItemData):
		return
	if item_data is CharacterData or item_data is UpgradeData or item_data is ConsumableData:
		return
	if item_data.my_id_hash in Utils.foxlab_recover_item_blacklist:
		return
	var effects = get_player_effects(player_index)
	var chance: int = effects.get(Utils.foxlab_recover_lost_item_hash, 0)
	if chance <= 0:
		return
	var recovered_items: Array = effects.get(Utils.foxlab_recovered_items_this_wave_hash, [])
	if not Utils.get_chance_success(chance / 100.0 / pow(2.0, recovered_items.size())):
		return
	add_tracked_value(player_index, Utils.item_foxlab_experiment_log_hash, 1)
	var recovered_item = item_data.duplicate()
	recovered_items.append(Utils.foxlab_get_item_name_with_flavor(recovered_item))
	recovered_item.effects = []
	for effect in item_data.effects:
		recovered_item.effects.append(effect.duplicate())
	if recovered_item is WeaponData:
		recovered_item.stats = item_data.stats.duplicate()
		recovered_item.tracked_value = 0
		recovered_item.tracked_value_added_this_wave = 0
		recovered_item.dmg_dealt_last_wave = 0
	call_deferred("_foxlab_recover_lost_item", recovered_item, player_index, players_data[player_index])

func _foxlab_recover_lost_item(item_data: Resource, player_index: int, player_data) -> void:
	if player_index >= players_data.size() or players_data[player_index] != player_data:
		return
	if item_data is WeaponData:
		var new_weapon = add_weapon(item_data, player_index)
		if new_weapon == null:
			return
		item_data = new_weapon
		emit_signal("foxlab_weapon_gear_changed", player_index)
		emit_signal("foxlab_item_gear_changed", player_index)
	else:
		foxlab_add_item_triggering_stat_gain_effects(item_data, player_index)
		emit_signal("foxlab_item_gear_changed", player_index)
	foxlab_push_recovered_marker(player_index)
	emit_signal("foxlab_gear_recovered", item_data, player_index)

func foxlab_push_recovered_marker(player_index: int) -> void:
	var lab_notes = get_player_item(Utils.item_foxlab_experiment_log_hash, player_index)
	if lab_notes == null:
		return
	var recently = players_data[player_index].recently_mutated
	if not recently.has(lab_notes):
		recently.push_back(lab_notes)

func get_foxlab_backpack_char_effects(player_index: int):
	if not _foxlab_backpack_char_effects_dirty[player_index]:
		return foxlab_backpack_char_effects[player_index]
	var mark_template = ItemService.get_element(ItemService.get_items(), Utils.item_foxlab_uv_mark_hash)
	if mark_template == null:
		return null
	var mark = mark_template.duplicate()
	var boolean_keys: Array = []
	var dlc_2_data = ItemService.get_dlc_data_by_id("primal_dread")
	if dlc_2_data != null:
		dlc_2_data._foxlab_init_mutation_rules()
		boolean_keys = dlc_2_data.mutation_boolean_keys
	var effects: Array = []
	for item in players_data[player_index].items:
		if not item is CharacterData:
			continue
		for effect in item.effects:
			if effect is TurretEffect or effect is SwapMaxMinStatEffect or effect is StatCapEffect\
				or effect is LinearScalingEffect or effect is GainMecaPartsEffect or effect is BurnChanceEffect\
				or effect is NullEffect\
				or effect.storage_method == Effect.StorageMethod.REPLACE or effect.storage_method == Effect.StorageMethod.APPEND_KEY\
				or effect.key_hash in FOXLAB_AURA_BLACKLIST_EFFECT or effect.custom_key_hash in FOXLAB_AURA_BLACKLIST_EFFECT\
				or boolean_keys.has(effect.key_hash)\
				or effect.get_id() in FOXLAB_AURA_UNSAFE_EFFECT_IDS:
				continue
			effects.append(effect)
	mark.effects = effects
	foxlab_backpack_char_effects[player_index] = mark
	add_item_to_item_count(mark)
	_foxlab_backpack_char_effects_dirty[player_index] = false
	return mark

func _foxlab_register_extra_char(character, player_index: int) -> void:
	_foxlab_register_extra_char_into(foxlab_extra_char_restrictions[player_index], character)
	ItemService.foxlab_mark_merged_char_dirty(player_index)

func _foxlab_unregister_extra_char(character, player_index: int) -> void:
	var restrictions: Dictionary = foxlab_extra_char_restrictions[player_index]
	var entry = restrictions.get(character.my_id_hash)
	if entry == null:
		return
	entry["count"] -= 1
	if entry["count"] <= 0:
		restrictions.erase(character.my_id_hash)
	ItemService.foxlab_mark_merged_char_dirty(player_index)

func _foxlab_register_extra_char_into(restrictions: Dictionary, character) -> void:
	var in_endless: bool = current_wave >= nb_of_waves
	if character.wanted_tags.empty() and character.banned_consumables.empty() and (in_endless or (character.banned_items.empty() and character.banned_item_groups.empty() and character.banned_upgrades.empty() and character.banned_meca_stats.empty())):
		return
	var entry = restrictions.get(character.my_id_hash)
	if entry == null:
		entry = {
			"count": 0,
			"wanted_tags": character.wanted_tags.duplicate(),
			"banned_items": [] if in_endless else character.banned_items.duplicate(),
			"banned_item_groups": [] if in_endless else character.banned_item_groups.duplicate(),
			"banned_upgrades": [] if in_endless else character.banned_upgrades.duplicate(),
			"banned_meca_stats": character.banned_meca_stats.duplicate(),
			"banned_consumables": character.banned_consumables.duplicate(),
		}
		restrictions[character.my_id_hash] = entry
	entry["count"] += 1

func foxlab_rebuild_extra_char_restrictions() -> void:
	for player_index in players_data.size():
		var restrictions: Dictionary = foxlab_extra_char_restrictions[player_index]
		restrictions.clear()
		_foxlab_backpack_char_effects_dirty[player_index] = true
		var current_character = players_data[player_index].current_character
		var skipped_own = false
		for item in players_data[player_index].items:
			if not item is CharacterData:
				continue
			if not skipped_own and current_character != null and item.my_id_hash == current_character.my_id_hash:
				skipped_own = true
				continue
			_foxlab_register_extra_char_into(restrictions, item)
	ItemService.foxlab_clear_merged_char_cache()

###### 扩展 ######
# 原版按 my_id 擦除第一个匹配的锁定条目，锁定列表里存在同名不同数据的商品（如诅咒+普通）时会擦错；
# 无重名、或精确匹配恰为首个同名条目时基类行为等价，走基类，否则精确移除
func unlock_player_shop_item(item_data, player_index: int) -> void :
	var player_locked_items = locked_shop_items[player_index]
	var first_same_name = -1
	var precise = -1
	for i in player_locked_items.size():
		var locked_item = player_locked_items[i]
		if locked_item[0].my_id_hash != item_data.my_id_hash:
			continue
		if first_same_name == -1:
			first_same_name = i
		if Utils.foxlab_same_shop_item(locked_item[0], item_data):
			precise = i
			break
	if precise == -1 or precise == first_same_name:
		.unlock_player_shop_item(item_data, player_index)
	else:
		player_locked_items.remove(precise)

func _reset_per_wave_properties() -> void :
	._reset_per_wave_properties()
	foxlab_killed_by_textures = [null, null, null, null]
	foxlab_current_living_structures = 0
	foxlab_current_different_enemies = 0
	foxlab_is_midnight = [false, false, false, false]
	foxlab_scapegoat_no_hurt = [[], [], [], []]
	foxlab_nb_died_scapegoat = [0, 0, 0, 0]
	foxlab_exposed_enemies.clear()
	for i in get_player_count():
		RunData.get_player_effects(i)[Utils.foxlab_uv_lamp_instance_hash] = 0

func add_gold(value: int, player_index: int) -> void :
	# 如果材料不是自己捡的，自己又是要控材料的角色，把材料先记着
	# Utils.foxlab_log("picking:", foxlab_current_picking_player, " value: ", value, " player: ", player_index, " ctrl: ", RunData.get_player_effect_bool(Utils.foxlab_material_ctrl_hash, player_index))
	if foxlab_current_picking_player >= 0 and player_index != foxlab_current_picking_player and RunData.get_player_effect_bool(Utils.foxlab_material_ctrl_hash, player_index):
		RunData.get_player_effects(player_index)[Utils.foxlab_pending_material_hash] += value
		# Utils.foxlab_log("pending")
	else:
		# Utils.foxlab_log("adding")
		.add_gold(value, player_index)
	foxlab_process_gold(value, player_index)

func remove_gold(value: int, player_index: int) -> void :
	var player_data = players_data[player_index]
	if foxlab_is_midnight[player_index]:
		player_data.gold = (player_data.gold - value) as int
		emit_signal("gold_changed", player_data.gold, player_index)
	else:
		.remove_gold(value, player_index)
	foxlab_process_gold(-value, player_index)

func on_wave_end() -> void :
	.on_wave_end()
	for player_index in players_data.size():
		if not get_player_effects(player_index)[Utils.foxlab_recovered_items_this_wave_hash].empty():
			foxlab_push_recovered_marker(player_index)

func on_wave_start(timer) -> void :
	for marker in _foxlab_pending_memory_markers:
		marker.value = current_wave
	_foxlab_pending_memory_markers.clear()
	for player_index in get_player_count():
		get_player_effects(player_index)[Utils.foxlab_recovered_items_this_wave_hash] = []
	.on_wave_start(timer)
	var effects = get_player_effects(0)
	effects[Utils.foxlab_shop_effects_checked_hash] = 0
	for i in range(get_player_count()):
		get_player_effects(i)[Utils.foxlab_buy_item_increase_tier_current_hash] = 0
	Utils.foxlab_log("foxlab_shop_effects_checked: set false")
	#公牛等没有武器的角色，不会执行add_starting_items_and_weapons
	effects[Utils.foxlab_wave_started_hash] = 1
	ItemService.foxlab_add_pet_structure_stats()

func get_next_level_xp_needed(player_index) -> float:
	var xp_needed = .get_next_level_xp_needed(player_index)
	if xp_needed > 0:
		return xp_needed
	# 防止需要的经验不是正数，导致无限升级爆栈
	var xp_needed_effect = max(get_player_effect(Keys.next_level_xp_needed_hash, player_index), -99)
	return get_xp_needed(get_player_level(player_index) + 1) * (1.0 + xp_needed_effect / 100.0)

func add_starting_items_and_weapons() -> void :
	_foxlab_forgetting = false
#	assert(foxlab_item_recycle_test())
	var effects = get_player_effects(0)
	var triggers_before: bool = _triggers_stat_gain_effects
	_triggers_stat_gain_effects = true
	.add_starting_items_and_weapons()
	_triggers_stat_gain_effects = triggers_before
	effects[Utils.foxlab_wave_started_hash] = 1
	foxlab_remembered_items = [ [], [], [], [] ]
	foxlab_remembered_weapons = [ [], [], [], [] ]
	foxlab_broken_remembered_weapons = [ [], [], [], [] ]
	foxlab_shop_items = [ [], [], [], [] ]
	ItemService.foxlab_add_pet_structure_stats()

var FOXLAB_ELITE_CHARS = [Keys.generate_hash("character_foxlab_war_master"),
					Keys.generate_hash("character_foxlab_survivor"),
					Keys.generate_hash("character_foxlab_kidnapper"),
					Keys.generate_hash("character_foxlab_wormhole_traveler"),
					Keys.generate_hash("character_foxlab_venom"),
					Keys.generate_hash("character_foxlab_bounty_hunter"),
					Keys.generate_hash("character_foxlab_ghost_envoy")]
var FOXLAB_HORDE_CHARS = [Keys.generate_hash("character_foxlab_pufferfish")]

func init_elites_spawn(base_wave: int = 10, horde_chance: float = 0.4) -> void :
	for player_index in get_player_count():
		var current_character = get_player_character(player_index)
		if current_character != null:
			if current_character.my_id_hash in FOXLAB_ELITE_CHARS:
				horde_chance = 0.0
			elif get_player_count() == 1 and current_character.my_id_hash in FOXLAB_HORDE_CHARS:
				horde_chance = 1.0
	.init_elites_spawn(base_wave, horde_chance)

# 初始携带就能增加统计数据的角色/道具（如面具、佛手、无面）
func revert_all_selections() -> void :
	.revert_all_selections()
	for player_index in range(get_player_count()):
		tracked_item_effects[player_index] = init_tracked_effects()

func get_player_appearances(player_index: int) -> Array:
	if players_data[player_index].foxlab_resumed_app:
		for item in get_player_items_ref(player_index):
			add_item_displayed(item, player_index)
		players_data[player_index].foxlab_resumed_app = false
	return .get_player_appearances(player_index)

func get_player_current_health(player_index: int) -> int:
	return .get_player_current_health(player_index) - RunData.get_player_effect(Utils.foxlab_lost_hp_hash, player_index)

func get_player_sets(player_index: int) -> Array:
	var sets = .get_player_sets(player_index)
	# 开局选择道具而不是武器
	if sets.empty():
		var selected_item = players_data[player_index].selected_item
		if selected_item != null:
			# 道具是构筑物，视为工具（程序员、傀儡忍者、技术宅等）
			if selected_item.is_structure_item() or "structure" in selected_item.tags:
				sets.append(Keys.generate_hash("set_tool"))
			# 其他，视为枪械（架构师）
			else:
				sets.append(Keys.generate_hash("set_gun"))
	return sets

func get_scaling_bonus(value: int, stat_scaled: String, nb_stat_scaled: int, perm_stats_only: bool, player_index: int) -> int:
	if stat_scaled == "foxlab_living_structure":
		var actual_nb_scaled = RunData.foxlab_current_living_structures as float
		return int(value * (actual_nb_scaled / nb_stat_scaled))
	elif stat_scaled == "foxlab_different_enemy":
		var actual_nb_scaled = RunData.foxlab_current_different_enemies as float
		return int(value * (actual_nb_scaled / nb_stat_scaled))
	return .get_scaling_bonus(value, stat_scaled, nb_stat_scaled, perm_stats_only, player_index)

func reset(restart: bool = false) -> void :
	_foxlab_pending_memory_markers.clear()
	# 佛手、面具的幸运、护甲等属性重置
	if restart:
		current_wave = DebugService.starting_wave
		TempStats.reset()
		LinkedStats.reset()
	foxlab_is_horde_wave = null
	for restrictions in foxlab_extra_char_restrictions:
		restrictions.clear()
	for player_index in _foxlab_backpack_char_effects_dirty.size():
		_foxlab_backpack_char_effects_dirty[player_index] = true
		foxlab_backpack_char_effects[player_index] = null
	ItemService.foxlab_clear_merged_char_cache()
	.reset(restart)

func resume_from_state(state: Dictionary) -> void :
	_foxlab_pending_memory_markers.clear()
	_foxlab_forgetting = false
	.resume_from_state(state)
	# 读档不走apply_item_effects，按恢复后的items重建次要角色限制登记
	foxlab_rebuild_extra_char_restrictions()

######### 次要角色限制登记 ############
func get_player_character(player_index: int) :
	if player_index >= 0 and player_index < players_data.size():
		var merged_character = ItemService._foxlab_get_merged_character(player_index)
		if merged_character != null:
			return merged_character
	return .get_player_character(player_index)

func apply_item_effects(item_data, player_index: int) -> void :
	.apply_item_effects(item_data, player_index)
	if item_data is CharacterData:
		_foxlab_backpack_char_effects_dirty[player_index] = true
		if item_data != players_data[player_index].current_character:
			_foxlab_register_extra_char(item_data, player_index)

func unapply_item_effects(item_data, player_index: int) -> void :
	_foxlab_try_recover_lost_item(item_data, player_index)
	if item_data is CharacterData:
		_foxlab_unregister_extra_char(item_data, player_index)
		_foxlab_backpack_char_effects_dirty[player_index] = true
	.unapply_item_effects(item_data, player_index)

func after_weapon_removed(weapon, player_index: int) -> void :
	.after_weapon_removed(weapon, player_index)
	if not foxlab_remembered_weapons[player_index].empty():
		foxlab_broken_remembered_weapons[player_index].push_back(weapon)
