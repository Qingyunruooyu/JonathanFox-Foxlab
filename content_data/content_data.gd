extends Resource

# ItemService
export (Resource) var update_data
export (Array, Resource) var characters = []
export (Array, Resource) var items = []
export (Array, Resource) var entities = []
# export (Array, Resource) var weapons = []
# export (Array, Resource) var sets = []
# export (Array, Resource) var upgrades = []
# export (Array, Resource) var consumables = []
# export (Array, Resource) var elites = []
# export (Array, Resource) var difficulties = []
export (Array, Resource) var effects = []
export (Array, Resource) var stats = []
export (Dictionary) var extra_banned_item = {} #给原版和其他MOD角色按tag添加物品禁用

# ChallengeService
# export (Array, Resource) var challenges = []

# RunData
export (Dictionary) var tracked_items = {}
export (Array, String) var effect_keys_with_weapon_stats = []
export (Array, String) var effect_keys_full_serialization = []

# Text
export (Dictionary) var translation_keys_needing_operator = {}
export (Dictionary) var translation_keys_needing_percent = {}

# EffectBehaviorService
# export(Array, Resource) var scene_effect_behaviors = []
export(Array, Resource) var enemy_effect_behaviors = []
export(Array, Resource) var player_effect_behaviors = []

export(Array, Translation) var translations = []

# characters
export (Dictionary) var weapon_characters = {}

func modify_characters():
	for character in ItemService.characters:
		for tag in extra_banned_item:
			if tag in character.wanted_tags:
				ProgressData._append_without_duplicates(character.banned_items, extra_banned_item[tag])
		if character.my_id == "character_vampire":
			character.banned_items.erase("item_foxlab_omnic_crisis")

	for weapon_id in weapon_characters:
		var weapon = ItemService.get_element_safe(ItemService.weapons, weapon_id)
		if weapon == null:
			continue
		for character_data in weapon_characters[weapon_id]:
			var already_has_starting_weapon = false
			for starting_weapon in character_data.starting_weapons:
				if starting_weapon.my_id == weapon.my_id:
					already_has_starting_weapon = true
					break
			if not already_has_starting_weapon:
				character_data.starting_weapons.push_back(weapon)


func add_stats():
	for stat in stats:
		stat.generate_hashes()
		if not ItemService.get_stat(stat.stat_hash):
			ItemService.base_game_item_set.stats.append(stat)

func add_resources(settings: Dictionary):
	update_data.item_set.items = items
	update_data.item_set.characters = characters if not settings["FOXLAB_DISABLE_CHARACTERS"] else [get_element_by_id(characters, "character_foxlab_faceless")]
	ProgressData._append_without_duplicates(ItemService.update_data_list, [update_data])
	ProgressData.refresh_active_update_data()
	ItemService.invalidate_characters_cache()
	ItemService.invalidate_items_cache()
	ItemService.invalidate_weapons_cache()

	if settings["FOXLAB_DISABLE_ITEMS"]:
		for item in items:
			item.can_be_looted = false

	ProgressData._append_without_duplicates(ItemService.entities, entities)
	ProgressData._append_without_duplicates(ItemService.effects, effects)
	ProgressData._append_without_duplicates(RunData.effect_keys_with_weapon_stats, Utils.convert_to_hash_array(effect_keys_with_weapon_stats))
	ProgressData._append_without_duplicates(RunData.effect_keys_full_serialization, Utils.convert_to_hash_array(effect_keys_full_serialization))

	RunData.init_tracked_items.merge(Utils.convert_dictionary_to_hash(tracked_items))

	Text.keys_needing_operator.merge(translation_keys_needing_operator)
	Text.keys_needing_percent.merge(translation_keys_needing_percent)

	# ProgressData._append_without_duplicates(EffectBehaviorService.scene_effect_behaviors, scene_effect_behaviors)
	ProgressData._append_without_duplicates(EffectBehaviorService.enemy_effect_behaviors, enemy_effect_behaviors)
	ProgressData._append_without_duplicates(EffectBehaviorService.player_effect_behaviors, player_effect_behaviors)

	for translation in translations:
		TranslationServer.add_translation(translation)

	modify_characters()
	add_stats()

func get_element_by_id(elements: Array, id: String):
	for element in elements:
		if element.my_id == id:
			return element
	return null
