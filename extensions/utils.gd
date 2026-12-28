extends "res://singletons/utils.gd"

const FOXLAB_BASE_NEARBY_KILL_DIST = 250
const FOXLAB_FROZEN_SPEED = 40
const FOXLAB_BOSS_SPAWN_CHANCE = 25
const FOXLAB_BOSS_SPAWN_NUM = 4
const FOXLAB_BOSS_INTERVAL = 30
const FOXLAB_SEED_DURATION = 5
const FOXLAB_LIVING_ENEMY_DURATION_BOOST = 15
const FOXLAB_SEED_PER_SECOND = 4
const FOXLAB_GET_ITEM_ON_BREAK_MAX_CHANCE = 0.81

const FOXLAB_ENCHANTED_EYES_CRATE_CHANCE = 20
const FOXLAB_FOX_FREE_REROLL = 1
const FOXLAB_MOM_LANDMINE_MAX_PER_WAVE = 6
const FOXLAB_COPY_PETS_STRUCTURES_DELAY = 8.0
const FOXLAB_MUTATION_EVOLUTION_PER_VALUE = 0.04
const FOXLAB_MECA_STRUCTURE_CURSE_MARKER = -0.707988
var FOXLAB_STRUCT_WITH_EFFECTS = [Keys.generate_hash("item_foxlab_reactor"), Keys.generate_hash("item_foxlab_tracker")]
var foxlab_dependent_summon_hashes = {Keys.generate_hash("brachiosaurus_foot"): 1}

# Effects
var foxlab_recover_lost_item_hash: int = Keys.generate_hash("foxlab_recover_lost_item")
var foxlab_hit_damage_against_empowered_enemies_hash: int = Keys.generate_hash("foxlab_hit_damage_against_empowered_enemies")
var foxlab_recovered_items_this_wave_hash: int = Keys.generate_hash("foxlab_recovered_items_this_wave")
var foxlab_cat_duplicate_item_hash = Keys.generate_hash("foxlab_cat_duplicate_item")
var foxlab_gain_xp_gain_hash: int = Keys.generate_hash("gain_xp_gain")
var foxlab_gain_enemy_health_hash: int = Keys.generate_hash("gain_enemy_health")
var foxlab_gain_enemy_speed_hash: int = Keys.generate_hash("gain_enemy_speed")
var foxlab_gain_enemy_damage_hash: int = Keys.generate_hash("gain_enemy_damage")
var foxlab_item_steal_warmhole_spawn_hash: int = Keys.generate_hash("foxlab_item_steal_warmhole_spawn")
var foxlab_extra_enemies_hash: int = Keys.generate_hash("foxlab_extra_enemies")
var foxlab_extra_crash_zone_enemies_hash: int = Keys.generate_hash("foxlab_extra_crash_zone_enemies")
var foxlab_extra_abyss_enemies_hash: int = Keys.generate_hash("foxlab_extra_abyss_enemies")
var foxlab_extra_loot_aliens_hash: int = Keys.generate_hash("foxlab_extra_loot_aliens")
var foxlab_extra_evil_mobs_hash: int = Keys.generate_hash("foxlab_extra_evil_mobs")
var foxlab_poet_next_curse_chance_hash: int = Keys.generate_hash("foxlab_poet_next_curse_chance")
var foxlab_tasks_hash: int = Keys.generate_hash("foxlab_tasks")
var foxlab_troubleshooter_crisis_num_hash: int = Keys.generate_hash("foxlab_troubleshooter_crisis_num")
var item_foxlab_trouble_mutation_hash: int = Keys.generate_hash("item_foxlab_trouble_mutation")
var foxlab_enemy_interact_hash: int = Keys.generate_hash("foxlab_enemy_interact")
var foxlab_dante_states_hash: int = Keys.generate_hash("foxlab_dante_states")
var foxlab_dante_penalty_hash: int = Keys.generate_hash("foxlab_dante_penalty")
var foxlab_cultivator_level_hash: int = Keys.generate_hash("foxlab_cultivator_level")
var foxlab_extra_bosses_hash: int = Keys.generate_hash("foxlab_extra_bosses")
var foxlab_extra_elites_hash: int = Keys.generate_hash("foxlab_extra_elites")
var foxlab_extra_unknown_elites_hash: int = Keys.generate_hash("foxlab_extra_unknown_elites")
var foxlab_wave_started_hash: int = Keys.generate_hash("foxlab_wave_started")
var foxlab_faceless_enable_upgrade_on_transform_hash: int = Keys.generate_hash("foxlab_faceless_enable_upgrade_on_transform")
var foxlab_faceless_upgrade_on_transform_wave_hash: int = Keys.generate_hash("foxlab_faceless_upgrade_on_transform_wave")
var foxlab_transform_pity_hash: int = Keys.generate_hash("foxlab_transform_pity")
var foxlab_mask_fail_refund_hash: int = Keys.generate_hash("foxlab_mask_fail_refund")
var foxlab_faceless_convert_stat_characters_hash: int = Keys.generate_hash("foxlab_faceless_convert_stat_characters")
var foxlab_faceless_transform_stack_hash: int = Keys.generate_hash("foxlab_faceless_transform_stack")
var foxlab_mask_history_hash: int=Keys.generate_hash("foxlab_mask_history")
var foxlab_transform_recent_hash: int = Keys.generate_hash("foxlab_transform_recent")
var foxlab_buddhas_hand_stack_hash: int = Keys.generate_hash("foxlab_buddhas_hand_stack")
var foxlab_convert_remainder_end_of_wave_hash: int = Keys.generate_hash("foxlab_convert_remainder_end_of_wave")
var foxlab_temp_stats_on_structure_crit_hash: int = Keys.generate_hash("foxlab_temp_stats_on_structure_crit")
var foxlab_landmines_on_death_chance_hash: int = Keys.generate_hash("foxlab_landmines_on_death_chance")
var foxlab_spawn_landmine_on_entering_birth_area_hash: int = Keys.generate_hash("foxlab_spawn_landmine_on_entering_birth_area")
var foxlab_copy_weapon_on_summon_birth_hash: int = Keys.generate_hash("foxlab_copy_weapon_on_summon_birth")
var foxlab_spawn_enemy_via_gold_bag_hash: int = Keys.generate_hash("foxlab_spawn_enemy_via_gold_bag")
var foxlab_meca_upgrade_modifications_hash: int = Keys.generate_hash("foxlab_meca_upgrade_modifications")
var foxlab_killed_enemies_hash: int = Keys.generate_hash("foxlab_killed_enemies")
var foxlab_killed_boss_hash: int = Keys.generate_hash("foxlab_boss")
var foxlab_killed_looting_enemies_hash: int = Keys.generate_hash("foxlab_looting_enemies")
var foxlab_copy_pets_structures_on_wave_start_hash: int = Keys.generate_hash("foxlab_copy_pets_structures_on_wave_start")
var foxlab_effect_receive_item_at_wave_hash: int = Keys.generate_hash("foxlab_effect_receive_item_at_wave")
var foxlab_effect_receive_item_at_wave_end_hash: int = Keys.generate_hash("foxlab_effect_receive_item_at_wave_end")
var foxlab_stats_end_of_wave_after_wave_hash: int = Keys.generate_hash("foxlab_stats_end_of_wave_after_wave")
var foxlab_mutate_alive_enemy_hash: int = Keys.generate_hash("foxlab_mutate_alive_enemy")
var foxlab_gain_stat_on_mutate_hash: int = Keys.generate_hash("foxlab_gain_stat_on_mutate")
var foxlab_no_trees_hash: int = Keys.generate_hash("foxlab_no_trees")
var foxlab_always_convert_stats_end_of_wave_hash: int = Keys.generate_hash("foxlab_always_convert_stats_end_of_wave")
var foxlab_always_convert_stats_half_wave_hash: int = Keys.generate_hash("foxlab_always_convert_stats_half_wave")
var foxlab_multiply_stats_half_wave_hash: int = Keys.generate_hash("foxlab_multiply_stats_half_wave")
var foxlab_multiply_stats_end_of_wave_hash: int = Keys.generate_hash("foxlab_multiply_stats_end_of_wave")
var foxlab_gain_stat_every_killed_enemies_hash: int = Keys.generate_hash("foxlab_gain_stat_every_killed_enemies")
var foxlab_gain_stat_every_killed_bosses_hash: int = Keys.generate_hash("foxlab_gain_stat_every_killed_bosses")
var foxlab_increase_tier_on_rerolls_hash: int = Keys.generate_hash("foxlab_increase_tier_on_rerolls")
var foxlab_force_remove_on_reroll_hash: int = Keys.generate_hash("foxlab_force_remove_on_reroll")
var foxlab_ball_lightning_hash: int = Keys.generate_hash("foxlab_ball_lightning")
var foxlab_assemble_tracker_on_hurt_hash: int = Keys.generate_hash("foxlab_assemble_tracker_on_hurt")
var foxlab_heal_when_kill_nearby_hash: int = Keys.generate_hash("foxlab_heal_when_kill_nearby")
var foxlab_piercing_is_bounce_hash: int = Keys.generate_hash("foxlab_piercing_is_bounce")
var item_foxlab_stargazer_hash: int = Keys.generate_hash("item_foxlab_stargazer")
var item_foxlab_split_hash: int = Keys.generate_hash("item_foxlab_split")
var item_foxlab_eggs_hash: int = Keys.generate_hash("item_foxlab_eggs")
var item_foxlab_experiment_log_hash: int = Keys.generate_hash("item_foxlab_experiment_log")
var foxlab_bonus_reroll_weapon_tier_hash: int = Keys.generate_hash("foxlab_bonus_reroll_weapon_tier")
var foxlab_level_up_bonus_crate_hash: int = Keys.generate_hash("foxlab_level_up_bonus_crate")
var foxlab_keep_random_weapon_hash: int = Keys.generate_hash("foxlab_keep_random_weapon")
var foxlab_shop_effects_checked_hash: int = Keys.generate_hash("foxlab_shop_effects_checked")
var foxlab_projectile_on_hit_hash: int = Keys.generate_hash("foxlab_projectile_on_hit")
var foxlab_projectile_on_hit_num_hash: int = Keys.generate_hash("foxlab_projectile_on_hit_num")
var foxlab_remember_shop_items_hash: int = Keys.generate_hash("foxlab_remember_shop_items")
var foxlab_previous_remembered_hash: int = Keys.generate_hash("foxlab_previous_remembered")
var foxlab_previous_remembered_names_hash: int = Keys.generate_hash("foxlab_previous_remembered_names")
var foxlab_buy_item_increase_tier_hash: int = Keys.generate_hash("foxlab_buy_item_increase_tier")
var foxlab_buy_item_increase_tier_current_hash: int = Keys.generate_hash("foxlab_buy_item_increase_tier_current")
var foxlab_materials_on_scapegoat_hit_hash: int = Keys.generate_hash("foxlab_materials_on_scapegoat_hit")
var foxlab_scapegoat_no_heal_hash: int = Keys.generate_hash("foxlab_scapegoat_no_heal")
var foxlab_stats_on_scapegoat_death_hash: int = Keys.generate_hash("foxlab_stats_on_scapegoat_death")
var foxlab_gain_scapegoat_no_hurt_hash: int = Keys.generate_hash("foxlab_gain_scapegoat_no_hurt")
var foxlab_stats_on_frozen_enemy_kill_hash: int = Keys.generate_hash("foxlab_stats_on_frozen_enemy_kill")
var foxlab_item_upgrade_hash: int = Keys.generate_hash("foxlab_item_upgrade")
var foxlab_instant_poisoned_attracting_hash: int = Keys.generate_hash("foxlab_instant_poisoned_attracting")
var foxlab_add_xp_on_getting_gold_hash: int = Keys.generate_hash("foxlab_add_xp_on_getting_gold")
var foxlab_pending_xp_hash: int = Keys.generate_hash("foxlab_pending_xp")
var foxlab_lost_hp_on_losing_gold_hash: int = Keys.generate_hash("foxlab_lost_hp_on_losing_gold")
var foxlab_lost_hp_hash: int = Keys.generate_hash("foxlab_lost_hp")
var foxlab_charm_all_when_fully_heal_hash: int = Keys.generate_hash("foxlab_charm_all_when_fully_heal")
var foxlab_charm_all_items_hash: int = Keys.generate_hash("foxlab_charm_all_items")
var foxlab_extra_hit_hash: int = Keys.generate_hash("foxlab_extra_hit")
var foxlab_turret_target_hash: int = Keys.generate_hash("foxlab_turret_target")
var foxlab_bounce_player_projectile_hash: int = Keys.generate_hash("foxlab_bounce_player_projectile")
var foxlab_living_structure_hash: int = Keys.generate_hash("foxlab_living_structure")
var foxlab_weapon_class_explode_hash: int = Keys.generate_hash("foxlab_weapon_class_explode")
var foxlab_knockback_aura_hash: int = Keys.generate_hash("foxlab_knockback_aura")
var foxlab_get_item_on_weapon_break_hash: int = Keys.generate_hash("foxlab_get_item_on_weapon_break")
var foxlab_one_shot_on_dodge_hash: int = Keys.generate_hash("foxlab_one_shot_on_dodge")
var foxlab_material_ctrl_hash: int = Keys.generate_hash("foxlab_material_ctrl")
var foxlab_pending_material_hash: int = Keys.generate_hash("foxlab_pending_material")
var foxlab_bonus_item_on_bought_hash: int = Keys.generate_hash("foxlab_bonus_item_on_bought")
var foxlab_lose_item_on_reroll_hash: int = Keys.generate_hash("foxlab_lose_item_on_reroll")
var foxlab_curse_item_by_price_hash: int = Keys.generate_hash("foxlab_curse_item_by_price")
var foxlab_price_digit_hash: int = Keys.generate_hash("foxlab_price_digit")
var foxlab_upgrade_locked_item_on_reroll_hash: int = Keys.generate_hash("foxlab_upgrade_locked_item_on_reroll")
var foxlab_camp_bonus_hash: int = Keys.generate_hash("foxlab_camp_bonus")
var foxlab_different_enemy_hash: int = Keys.generate_hash("foxlab_different_enemy")
var foxlab_projectile_on_enemy_type_change_hash: int = Keys.generate_hash("foxlab_projectile_on_enemy_type_change")
var foxlab_explode_on_burn_hash: int = Keys.generate_hash("foxlab_explode_on_burn")
var foxlab_instant_burn_hash: int = Keys.generate_hash("foxlab_instant_burn")
var foxlab_burning_scaling_stats_hash: int = Keys.generate_hash("foxlab_burning_scaling_stats")
var foxlab_burning_proof_hash: int = Keys.generate_hash("foxlab_burning_proof")
var foxlab_invert_item_healing_hash: int = Keys.generate_hash("foxlab_invert_item_healing")
var foxlab_gain_temp_stat_on_non_item_healing_hash: int = Keys.generate_hash("foxlab_gain_temp_stat_on_non_item_healing")
var foxlab_uv_lamp_hash: int = Keys.generate_hash("foxlab_uv_lamp")
var foxlab_uv_lamp_instance_hash: int = Keys.generate_hash("foxlab_uv_lamp_instance")

# weapon extra effects that will be kept on weapon upgrade
var foxlab_const_effect_begin_hash: int = Keys.generate_hash("foxlab_const_effect_begin")
var foxlab_const_effect_end_hash: int = Keys.generate_hash("foxlab_const_effect_end")
# remembered weapon effects that will be forgotten at wave end
var foxlab_remembered_effect_begin_hash: int = Keys.generate_hash("foxlab_remembered_effect_begin")
var foxlab_remembered_effect_end_hash: int = Keys.generate_hash("foxlab_remembered_effect_end")

# items
var character_foxlab_alchemist_hash: int = Keys.generate_hash("character_foxlab_alchemist")
var character_foxlab_antimatter_hash: int = Keys.generate_hash("character_foxlab_antimatter")
var character_foxlab_bloody_wolf_hash: int = Keys.generate_hash("character_foxlab_bloody_wolf")
var character_foxlab_faceless_hash: int = Keys.generate_hash("character_foxlab_faceless")
var character_foxlab_ghost_envoy_hash: int = Keys.generate_hash("character_foxlab_ghost_envoy")
var character_foxlab_mnemosyne_hash: int = Keys.generate_hash("character_foxlab_mnemosyne")
var character_foxlab_mom_hash: int = Keys.generate_hash("character_foxlab_mom")
var character_foxlab_pufferfish_hash: int = Keys.generate_hash("character_foxlab_pufferfish")
var character_foxlab_refactor_hash: int = Keys.generate_hash("character_foxlab_refactor")
var character_foxlab_staff_officer_hash: int = Keys.generate_hash("character_foxlab_staff_officer")
var character_foxlab_toxic_healer_hash: int = Keys.generate_hash("character_foxlab_toxic_healer")
var character_foxlab_turtle_hash: int = Keys.generate_hash("character_foxlab_turtle")
var character_foxlab_goat_keeper_hash: int = Keys.generate_hash("character_foxlab_goat_keeper")
var character_foxlab_stargazer_hash: int = Keys.generate_hash("character_foxlab_stargazer")
var character_foxlab_bounty_hunter_hash: int = Keys.generate_hash("character_foxlab_bounty_hunter")
var character_foxlab_loong_rider_hash: int = Keys.generate_hash("character_foxlab_loong_rider")
var character_foxlab_golem_ninja_hash: int = Keys.generate_hash("character_foxlab_golem_ninja")
var item_foxlab_angel_hash: int = Keys.generate_hash("item_foxlab_angel")
var item_foxlab_ball_lightning_0_hash: int = Keys.generate_hash("item_foxlab_ball_lightning_0")
var item_foxlab_ball_lightning_1_hash: int = Keys.generate_hash("item_foxlab_ball_lightning_1")
var item_foxlab_ball_lightning_2_hash: int = Keys.generate_hash("item_foxlab_ball_lightning_2")
var item_foxlab_ball_lightning_3_hash: int = Keys.generate_hash("item_foxlab_ball_lightning_3")
var item_foxlab_buddhas_hand_hash: int = Keys.generate_hash("item_foxlab_buddhas_hand")
var item_foxlab_demon_hash: int = Keys.generate_hash("item_foxlab_demon")
var item_foxlab_fishing_net_hash: int = Keys.generate_hash("item_foxlab_fishing_net")
var item_foxlab_funnel_hash: int = Keys.generate_hash("item_foxlab_funnel")
var item_foxlab_inner_indomitable_hash: int = Keys.generate_hash("item_foxlab_inner_indomitable")
var item_foxlab_mask_hash: int = Keys.generate_hash("item_foxlab_mask")
var item_foxlab_reactor_hash: int = Keys.generate_hash("item_foxlab_reactor")
var item_foxlab_tracker_hash: int = Keys.generate_hash("item_foxlab_tracker")
var item_foxlab_tortoise_shell_hash: int = Keys.generate_hash("item_foxlab_tortoise_shell")
var item_foxlab_uv_lamp_hash: int = Keys.generate_hash("item_foxlab_uv_lamp")
var item_foxlab_uv_mark_hash: int = Keys.generate_hash("character_foxlab_uv_mark")
var item_foxlab_faceless_guide_hash: int = Keys.generate_hash("item_foxlab_faceless_guide")
var item_foxlab_enchanted_eyes_hash: int = Keys.generate_hash("item_foxlab_enchanted_eyes")
var item_foxlab_wanted_hash: int = Keys.generate_hash("item_foxlab_wanted")
var item_foxlab_wanted_unknown_hash: int = Keys.generate_hash("item_foxlab_wanted_unknown")
var item_foxlab_salvation_hash: int = Keys.generate_hash("item_foxlab_salvation")
var consumable_foxlab_seed_hash: int = Keys.generate_hash("consumable_foxlab_seed")
var item_foxlab_shadow_hash: int = Keys.generate_hash("item_foxlab_shadow")
var character_foxlab_nyuba_hash: int = Keys.generate_hash("character_foxlab_nyuba")
var foxlab_therizinosaurus_hash: int = Keys.generate_hash("therizinosaurus")

var foxlab_recover_item_blacklist = {
	item_foxlab_experiment_log_hash: 0,
	Keys.generate_hash("item_knot"): 0,
	Keys.generate_hash("item_handcuffs"): 0,
	Keys.generate_hash("item_shackles"): 0,
	Keys.generate_hash("item_axolotl"): 0,
	Keys.generate_hash("item_foxlab_mask"): 0,
}

# hash sets
var foxlab_ignored_floating_stat_hash = {
	Keys.no_heal_hash: 0,
	Keys.negative_knockback_hash: 0,
	Keys.enemy_damage_hash: 0,
	Keys.enemy_health_hash: 0,
	Keys.enemy_speed_hash: 0,
	Keys.stronger_elites_on_kill_hash: 0,
	Keys.next_level_xp_needed_hash: 0,
	Keys.items_price_hash: 0,
	Keys.reroll_price_hash: 0,
	}
# primary stat gain -> primary stat
var foxlab_primary_stat_gain_map = {}
# 主属性表（本体 + DLC 诅咒/进化）。不改动 _primary_stat_keys，官方蝾螈保持只换本体属性的原版行为
var foxlab_primary_stat_keys = []
# stats in order of stat panel
var foxlab_stats_in_container = []
var foxlab_stats_container: Node = null
var foxlab_stats_invisible_in_container = {}
# 0: tier COMMON level up value of primary (defaults to 1)
# 1: basic upgrade id
var foxlab_primary_stat_level_up_map = []
var foxlab_structure_stats = {
		Keys.structure_range_hash: Keys.stat_structure_range_hash,
		Keys.structure_percent_damage_hash: Keys.stat_structure_percent_damage_hash
	}
var foxlab_enemy_stats = [Keys.enemy_damage_hash, Keys.enemy_health_hash, Keys.enemy_speed_hash]

var foxlab_keys_raw_text = [foxlab_mask_history_hash, foxlab_previous_remembered_names_hash, foxlab_recovered_items_this_wave_hash]

var foxlab_item_wanted = []
var foxlab_item_wanted_hash = {}
var foxlab_unknown_elites = []

var foxlab_gaster_group = null

var foxlab_evil_mob_units = []

# pool_id -> PackedScene（复制构筑物/宠物用，entity_spawner.spawn_entity里记录；pool_id与scene一一对应）
var foxlab_pets_structures_pool_id_scene_map = {}
var foxlab_object_effect_item = {}

#反序列化之后，物品回收相关，快速查找effect id对应的effect对象
var foxlab_effect_id_dict = {}

var foxlab_item_with_descrip = {item_foxlab_buddhas_hand_hash: 0, item_foxlab_mask_hash: 0, item_foxlab_salvation_hash: 0}

var foxlab_item_pinned_in_inventory = {
		item_foxlab_faceless_guide_hash: 0,
		item_foxlab_mask_hash: 0,
		item_foxlab_trouble_mutation_hash: 0,
		Keys.generate_hash("item_foxlab_refactor_mutation"): 0,
		item_foxlab_ball_lightning_0_hash: 0,
		item_foxlab_ball_lightning_1_hash: 0,
		item_foxlab_ball_lightning_2_hash: 0,
		item_foxlab_ball_lightning_3_hash: 0,
		item_foxlab_demon_hash: 0,
		item_foxlab_angel_hash: 0,
		item_foxlab_experiment_log_hash: 0,
		item_foxlab_uv_mark_hash: 0,
		Keys.generate_hash("item_foxlab_devil_trigger"): 0,
		Keys.generate_hash("item_foxlab_magical_hat"): 0,
		item_foxlab_split_hash: 0,
		item_foxlab_eggs_hash: 0,
		item_foxlab_stargazer_hash: 0,
		Keys.generate_hash("item_foxlab_spacetime_machine_yang"): 0,
		Keys.generate_hash("item_foxlab_spacetime_machine_yin"): 0,
		Keys.generate_hash("item_foxlab_expand"): 0,
		Keys.generate_hash("item_foxlab_shrink"): 0,
		Keys.item_builder_turret_n_hash[0]: 0,
		Keys.item_builder_turret_n_hash[1]: 0,
		Keys.item_builder_turret_n_hash[2]: 0,
		Keys.item_builder_turret_n_hash[3]: 0,
		Keys.generate_hash("item_foxlab_wind"): 0,
		Keys.generate_hash("item_foxlab_forest"): 0,
		Keys.generate_hash("item_foxlab_fire"): 0,
		Keys.generate_hash("item_foxlab_mountain"): 0,
		item_foxlab_shadow_hash: 0,
		Keys.generate_hash("item_foxlab_thunder"): 0,
}

var foxlab_on_android: bool = false

var foxlab_weapon_bound_key_hashes = {
	# 原版
	Keys.crit_on_whip_tip_hash: true,
	# QMtato
	Keys.generate_hash("face_puncher_burning"): true,
	Keys.generate_hash("gold_on_kill"): true,
	Keys.generate_hash("gyrojets_effect"): true,
	Keys.generate_hash("lose_gold_on_shot"): true,
	Keys.generate_hash("piranha_effect"): true,
	Keys.generate_hash("qmtato_reverse_knife_shotgun"): true,
	Keys.generate_hash("qmtato_whip_effect"): true,
	# Capybara
	Keys.generate_hash("capybara_damage_on_consumable_pick_up"): true,
	Keys.generate_hash("capybara_three_weapon_stats"): true,
}

var foxlab_weapon_bound_text_keys = {
	# 原版
	"EFFECT_BOOMERANG_RETURN": true,
	# QMtato
	"EFFECT_QMTATO_WHIP_RANGE": true,
	"EFFECT_QMTATO_YONGCHUN_FIST": true,
	"WEAPON_QMTATO_MATERIALS_GUN_DETAIL": true,
	# Fantasy
	"EFFECT_FANTASY_CANTCOMBINE": true,
	"EFFECT_FANTASY_DEADEYE": true,
	"EFFECT_FANTASY_EIGHTFOLD_INFERNO": true,
	"EFFECT_FANTASY_GOSPEL_ATTACK": true,
	"EFFECT_FANTASY_HARP": true,
	"EFFECT_FANTASY_SLOW_ENEMY_ON_CRIT": true,
	# Capybara
	"EFFECT_CAPYBARA_FOREST_BOOK_NO_TREE_DAMAGE": true,
	"EFFECT_CAPYBARA_LISTENER_HIGH_FREQUENCY_BEAM": true,
	# FengLiu
	"EFFECT_ADAPTOR_SMG_0": true,
	"EFFECT_CRESCENT_STAFF_MOON": true,
	"EFFECT_DIAMOND_CAN_DROP_ITEM": true,
	"EFFECT_IRON_CAN_DROP_ITEM": true,
	"EFFECT_ORDINARY_GREATSWORD": true,
	"EFFECT_RANDOM_COOLDOWN_DAMAGE_TEXT": true,
	"EFFECT_RANDOM_PROJECTILES_TEXT": true,
	"EFFECT_STONE_CAN_DROP_ITEM": true,
	"EFFECT_STRONG_SUN_RANDOM_RAYS": true,
	"EFFECT_TRACKING_PROJECTILE_TEXT": true,
	"EFFECT_UNIVERSAL_PULL_METEOR": true,
	"EFFECT_UNIVERSAL_PULL_NO_ATTACK": true,
	"EFFECT_WEAPONS_NO_RECOIL": true,
	"EFFECT_WOOD_CAN_DROP_ITEM": true,
}

var foxlab_weapon_bound_effect_ids = {
	# QMtato
	"qmtato_serialize_terra_blade_effect": true,
	# Fantasy
	"fantasy_annihilation_ray": true,
	"fantasy_kou_b_hand": true,
	"fantasy_longinus": true,
	"fantasy_phantom_gale": true,
	"fantasy_tambourine_shockwave": true,
	"weapon_bloodstained_banner": true,
	"weapon_bloodstained_banner_sacrifice": true,
	"weapon_cross_staff": true,
	"weapon_crusader_hammer": true,
	"weapon_dead_hand": true,
	"weapon_earthshatter": true,
	"weapon_finger_snap": true,
	"weapon_frostspray": true,
	"weapon_myriad_flourish": true,
	"weapon_myriad_windblades": true,
	"weapon_sage_staff": true,
	"weapon_seven_star_sword": true,
	"weapon_shamisen": true,
	"weapon_silver_cross": true,
	# Capybara
	"capybara_no_hit_effect": true,
}

func foxlab_log(arg1 = "", arg2 = "", arg3 = "", arg4 = "", arg5 = "", arg6 = "", arg7 = "", arg8 = "", arg9 = "", arg10 = "", arg11 = "", arg12 = "", arg13 = "", arg14 = "", arg15 = "", arg16 = "") -> void:
	var message = str(arg1, arg2, arg3, arg4, arg5, arg6, arg7, arg8, arg9, arg10, arg11, arg12, arg13, arg14, arg15, arg16)
	if foxlab_on_android:
		DebugService.log_data(message)
	else:
		ModLoaderLog.info(message, "JonathanFox-FoxLab")

func foxlab_uv_lamp_present() -> bool:
	return RunData.sum_all_player_effects(foxlab_uv_lamp_hash) > 0 or\
		RunData.sum_all_player_effects(foxlab_uv_lamp_instance_hash) > 0

static func foxlab_get_tracking_text(item_id: int, tracking_text: String,  player_index: int) -> String:
	var text : String = ""
	if player_index != RunData.DUMMY_PLAYER_INDEX:
		var item_effect = RunData.tracked_item_effects[player_index][item_id]
		if item_effect is Array:
			for i in RunData.tracked_item_effects[player_index][item_id].size():
				var tracked_count = RunData.tracked_item_effects[player_index][item_id][i]

				var tracking_text_to_use
				match [item_id, i]:
					[Utils.item_foxlab_inner_indomitable_hash, 1]:
						tracking_text_to_use = "MATERIALS_GAINED"
					[Utils.character_foxlab_refactor_hash, 1]:
						tracking_text_to_use = "FOXLAB_MODIFICATION_GAINED"
					[Utils.item_foxlab_reactor_hash, 1]:
						tracking_text_to_use = "FOXLAB_BOSSES_INVOKED"
					[Utils.item_foxlab_reactor_hash, 2]:
						tracking_text_to_use = "FOXLAB_BOSSES_RESURRECTED"
					[Utils.character_foxlab_goat_keeper_hash, 1]:
						tracking_text_to_use = "FOXLAB_CRATES_DROPPED"
					[Utils.item_foxlab_salvation_hash, 1]:
						tracking_text_to_use = "FOXLAB_SEEDS_DROPPED"
					[Utils.item_foxlab_salvation_hash, 2]:
						tracking_text_to_use = "FOXLAB_SEEDS_ACTIVATED"
					[Utils.item_foxlab_shadow_hash, 1]:
						tracking_text_to_use = "ONE_SHOT_COUNT"
					[Utils.item_foxlab_uv_lamp_hash, 1]:
						tracking_text_to_use = "FOXLAB_ENEMIES_MUTUAL_DAMAGE"
					_:
						tracking_text_to_use = tracking_text

				text += "\n[color=#" + Utils.SECONDARY_FONT_COLOR.to_html() + "]" + Text.text(tracking_text_to_use.to_upper(), [Text.get_formatted_number(tracked_count)]) + "[/color]"
		else:
			var after = ""
			if item_id == Keys.item_fish_hook_hash:
				after = "%"
			text = "\n[color=#" + Utils.SECONDARY_FONT_COLOR.to_html() + "]" + Text.text(tracking_text.to_upper(), [Text.get_formatted_number(item_effect) + after]) + "[/color]"
	return text

func _foxlab_init_primary_stat_gain_map():
	# 不能读 RunData.dummy_player_effects：它在 RunData._ready 才赋值，而本函数随 reset_stat_keys
	# 在 ProgressData/ItemService 初始化期被调（自动加载顺序都在 RunData 之前），读到的恒为空字典
	var effects = PlayerRunData.init_effects()
	for stat in foxlab_primary_stat_keys:
		var gain_stat = "gain_" + Keys.hash_to_string[stat]
		var gain_stat_hash = Keys.generate_hash(gain_stat)
		if gain_stat_hash in effects:
			foxlab_primary_stat_gain_map[gain_stat_hash] = stat
			Utils.foxlab_log("gain stat ", gain_stat)

func foxlab_get_colored_stat_str(stat_hash: int, player_index: int = RunData.DUMMY_PLAYER_INDEX) -> String:
	var stat_data = ItemService.get_stat(stat_hash)
	var stat_str = Keys.hash_to_string[stat_hash]
	if stat_data == null or not stat_data.is_dlc_stat:
		return tr(stat_str.to_upper())

	var color = stat_data.color_override
	if stat_data.has_negative_color_override and player_index != RunData.DUMMY_PLAYER_INDEX:
		var current_value = RunData.get_player_effect(stat_hash, player_index)
		if current_value < 0:
			color = stat_data.negative_color_override
		elif current_value == 0:
			color = Color.black

	if color == Color.black:
		return tr(stat_str.to_upper())
	return "[color=#%s]%s[/color]" % [color.to_html(), tr(stat_str.to_upper())]

func foxlab_get_item_name_with_flavor(item) -> String:
	if item == null:
		return ""
	return foxlab_append_flavor_text(item.get_name_text(), item.is_cursed, item.is_meca, item.is_mutant)

func foxlab_append_flavor_text(text: String, is_cursed: bool, is_meca: bool = false, is_mutant: bool = false) -> String:
	if is_cursed:
		text += tr("EFFECT_FOXLAB_LPAREN") + "[color=#%s]%s[/color]" % [CURSE_COLOR.to_html(), tr("FOXLAB_CURSED_TEXT")] + tr("EFFECT_FOXLAB_RPAREN")
	if is_meca:
		text += tr("EFFECT_FOXLAB_LPAREN") + "[color=#%s]%s[/color]" % [get_evolution_color(1).to_html(), tr("FOXLAB_MECA_TEXT")] + tr("EFFECT_FOXLAB_RPAREN")
	if is_mutant:
		text += tr("EFFECT_FOXLAB_LPAREN") + "[color=#%s]%s[/color]" % [get_evolution_color(-1).to_html(), tr("FOXLAB_MUT_TEXT")] + tr("EFFECT_FOXLAB_RPAREN")
	return text

####### 生成敌人相关 ##########
const FOXLAB_DRAGON_FISH_PATH = "res://dlcs/dlc_1/zones/common/gangster/gangster_group.tres"
func foxlab_pickup_random_group_data(zone_id: String = "") -> Array:
	var ret_groups = []
	var extra_group_chance = 0.01
	var zone_data = null
	if zone_id != "":
		for zone in foxlab_get_available_zones():
			if zone.name == zone_id:
				zone_data = zone
				break;
	if zone_data == null:
		zone_data = get_rand_element(foxlab_get_available_zones())

	if ResourceLoader.exists(FOXLAB_DRAGON_FISH_PATH) and ProgressData.has_item_set("abyssal_terrors"):
		if get_chance_success(extra_group_chance / 2.0):
			if foxlab_gaster_group == null:
				# preload会提前加载enemy.gd，导致兼容性问题
				foxlab_gaster_group = load(FOXLAB_DRAGON_FISH_PATH)
			ret_groups.append(foxlab_gaster_group)
			ret_groups.append(foxlab_gaster_group)
	# var min_wave = min(9, RunData.current_wave) as int
	# var max_wave = clamp(RunData.current_wave*2.5, 1, zone_data.waves_data.size()) as int
	var min_wave = 11
	var max_wave = zone_data.waves_data.size()
	var wave = min_wave + randi()%(max_wave - min_wave + 1) - 1
	assert (wave < zone_data.waves_data.size())
	var wave_data = zone_data.waves_data[wave].groups_data.duplicate()
	wave_data.shuffle()
	for data in wave_data:
		if not data.is_boss and data.min_difficulty <= RunData.current_difficulty and RunData.current_difficulty <= data.max_difficulty:
			ret_groups.append(data)
			break

	if RunData.current_wave >= min_wave:
		for groups in [zone_data.groups_data_in_all_waves, zone_data.horde_groups]:
			if get_chance_success(extra_group_chance):
				ret_groups.append(get_rand_element(groups))
	return ret_groups

func foxlab_pickup_random_bosses() -> Array:
	var all_bosses = foxlab_get_available_zone_units(true)
	if all_bosses.empty():
		return [ ]
	var bosses = all_bosses.duplicate()
	bosses.shuffle()
	if bosses.size() > FOXLAB_BOSS_SPAWN_NUM:
		bosses = bosses.slice(0, FOXLAB_BOSS_SPAWN_NUM - 1)
	elif bosses.size() < FOXLAB_BOSS_SPAWN_NUM:
		while bosses.size() < FOXLAB_BOSS_SPAWN_NUM:
			bosses.append(Utils.get_rand_element(all_bosses))

	assert(bosses.size() == FOXLAB_BOSS_SPAWN_NUM)
	var boss_chance: float = FOXLAB_BOSS_SPAWN_CHANCE / 100.0
	var second_chance: float = (FOXLAB_BOSS_SPAWN_NUM * (FOXLAB_BOSS_SPAWN_NUM - 1) / 2.0) * boss_chance * boss_chance * pow(1.0 - boss_chance, FOXLAB_BOSS_SPAWN_NUM - 2)
	var opening_group = preload("res://zones/common/elite/group_elite.tres").duplicate()
	opening_group.repeating = -1
	opening_group.wave_units_data = [
		foxlab_create_boss_wave_unit(bosses[0].scene, 1.0),
		foxlab_create_boss_wave_unit(bosses[1].scene, second_chance)
	]

	var repeating_group = preload("res://zones/common/elite/group_elite.tres").duplicate()
	repeating_group.spawn_chance = 0.0
	repeating_group.repeating_interval = FOXLAB_BOSS_INTERVAL
	repeating_group.repeating = 999
	var units = []
	for boss in bosses:
		units.append(foxlab_create_boss_wave_unit(boss.scene, FOXLAB_BOSS_SPAWN_CHANCE / 100.0))
	repeating_group.wave_units_data = units
	return [opening_group, repeating_group]

func foxlab_create_boss_wave_unit(scene: PackedScene, chance: float) :
	var wave_unit_data = WaveUnitData.new()
	wave_unit_data.type = EntityType.BOSS
	wave_unit_data.spawn_chance = chance
	wave_unit_data.unit_scene = scene
	return wave_unit_data

func foxlab_pickup_random_elites(is_unknown: bool) -> Array:
	var group = preload("res://zones/common/elite/group_elite.tres").duplicate()
	var wave_unit_data = WaveUnitData.new()
	wave_unit_data.type = EntityType.BOSS
	if is_unknown:
		if foxlab_item_wanted.empty():
			foxlab_collect_item_foxlab_wanted()
		if not foxlab_unknown_elites.empty():
			wave_unit_data.unit_scene = foxlab_unknown_elites.pick_random()
	if wave_unit_data.unit_scene == null:
		var all_elites = foxlab_get_available_zone_units(false)
		if all_elites.empty():
			return [ ]
		wave_unit_data.unit_scene = all_elites.pick_random().scene
	group.wave_units_data = [wave_unit_data]
	return [group]

func foxlab_generate_loot_alien_group_data(num: int, wave_timer)->Array:
	var ret_groups = []
	for i in num:
		var zone_data = get_rand_element(foxlab_get_available_zones())
		for group in zone_data.loot_alien_groups:
			var new_group = group.duplicate()
			new_group.spawn_timing = rand_range(5, wave_timer.time_left - 10)
			ret_groups.push_back(new_group)
	return ret_groups

func foxlab_generate_evil_mob_group_data(num: int)->Array:
	if foxlab_evil_mob_units.empty():
		for zone_data in ZoneService.zones:
			for group in zone_data.groups_data_in_all_waves:
				for unit in group.wave_units_data:
					if "evil_mob" in unit.unit_scene_name:
						var my_unit = unit.duplicate()
						my_unit.spawn_chance = 1.0
						foxlab_evil_mob_units.append(my_unit)
	var group = preload("res://mods-unpacked/JonathanFox-FoxLab/contents/zones/inplace_operation/group_evil_mob.tres").duplicate()
	for i in num:
		group.wave_units_data.append(foxlab_evil_mob_units.pick_random())
	return [group]

func foxlab_get_available_zones() -> Array:
	var result = []
	for zone in ZoneService.zones:
		if zone.dlc_id != "" and not ProgressData.has_item_set(zone.dlc_id):
			continue
		result.append(zone)
	return result

func foxlab_get_available_zone_units(is_boss: bool) -> Array:
	var result = []
	for zone in foxlab_get_available_zones():
		if is_boss:
			result.append_array(zone.bosses)
		else:
			result.append_array(zone.elites + zone.meca_elites + zone.mutant_elites)
	return result

func foxlab_collect_item_foxlab_wanted():
	var unknown_wanted_item = null
	var elite_ids = {}
	for item in ItemService.get_items():
		if item.name == "ITEM_FOXLAB_WANTED":
			if not ItemService._foxlab_requirements_met(item):
				continue
			if item.my_id_hash == item_foxlab_wanted_unknown_hash:
				unknown_wanted_item = item
				continue
			foxlab_item_wanted.append(item)
			foxlab_item_wanted_hash[item.my_id_hash] = 1
			for effect in item.effects:
				if effect.custom_key_hash == Keys.extra_enemies_next_wave_hash:
					elite_ids[effect.key2_hash] = 1
	if unknown_wanted_item:
		var all_elites = foxlab_get_available_zone_units(false)
		if foxlab_item_wanted.size() < all_elites.size():
			for elite in all_elites:
				if not elite.my_id_hash in elite_ids:
					foxlab_unknown_elites.append(elite.scene)
			if not foxlab_unknown_elites.empty():
				foxlab_item_wanted.append(unknown_wanted_item)
				foxlab_item_wanted_hash[unknown_wanted_item.my_id_hash] = 1

func foxlab_wanted_pool_filtered(player_index: int):
	var evolution = RunData.get_player_effect(Keys.stat_evolution_hash, player_index)
	if RunData.is_dual_evolution(player_index) and abs(evolution) > ItemService.EVOLUTION_CAMP_LOCK_THRESHOLD:
		return foxlab_item_wanted
	var pool = []
	for item in foxlab_item_wanted:
		if item.is_meca and evolution <= ItemService.EVOLUTION_CAMP_LOCK_THRESHOLD:
			continue
		if item.is_mutant and evolution >= - ItemService.EVOLUTION_CAMP_LOCK_THRESHOLD:
			continue
		pool.append(item)
	return pool

func foxlab_get_random_item_foxlab_wanted(player_index: int):
	if foxlab_item_wanted.empty():
		foxlab_collect_item_foxlab_wanted()
	if RunData.get_nb_item(item_foxlab_enchanted_eyes_hash, player_index) > 0:
		RunData.add_tracked_value(player_index, item_foxlab_enchanted_eyes_hash, 1)
	if RunData.get_nb_item(character_foxlab_bounty_hunter_hash, player_index) > 0:
		RunData.add_tracked_value(player_index, character_foxlab_bounty_hunter_hash, 1)
	return foxlab_wanted_pool_filtered(player_index).pick_random()

func foxlab_find_buddhas_hand_effect(item_data):
	if item_data is WeaponData:
		return null
	for effect in item_data.effects:
		if effect.get_id() == "foxlab_get_rand_weapon":
			return effect
	return null

func foxlab_graft_buddhas_hand_display(item_data, player_index: int):
	var effect = foxlab_find_buddhas_hand_effect(item_data)
	if effect == null:
		return null
	effect.try_generate(player_index)
	var meta = RunData.get_foxlab_buddhas_hand_meta(player_index)[0 if effect.value == 1 else 1]
	var options = []
	if meta.weapon.is_meca:
		for e in meta.weapon.effects:
			if e is EffectOption:
				options.append(e.duplicate())
	var has_stale = item_data.is_meca
	if not has_stale:
		for e in item_data.effects:
			if e is EffectOption:
				has_stale = true
				break
	if options.size() < 2 and not has_stale:
		return null
	var display = item_data.duplicate()
	var cleaned = []
	for e in item_data.effects:
		if e is EffectOption:
			continue
		cleaned.append(e)
	display.effects = cleaned
	if options.size() >= 2:
		display.is_meca = true
		display.effects.append_array(options)
	else:
		display.is_meca = false
	return display

func foxlab_store_buddhas_hand_choice(item_data, choice: int, player_index: int) -> void:
	var effect = foxlab_find_buddhas_hand_effect(item_data)
	if effect == null:
		return
	var meta = RunData.get_foxlab_buddhas_hand_meta(player_index)[0 if effect.value == 1 else 1]
	meta.meca_choice = choice
	var cleaned = []
	for e in item_data.effects:
		if e is EffectOption:
			continue
		cleaned.append(e)
	item_data.effects = cleaned
	item_data.is_meca = false

# 不直接销毁武器， 因为武器可能还有投射物、爆炸在外面，防止他们引用野地址
func foxlab_queue_free_weapon(weapon: Node2D):
	weapon._current_cooldown = 99999999.9
	weapon.disable_hitbox()
	weapon.disable_target_tracking()
	weapon.visible = false
	disable_node(weapon)
	# Utils.foxlab_log("disable weapon ", weapon)

# 鱼叉/电击枪减速区、轨道炮增伤、铲子挖箱、光剑反弹、碳弓箭矢属性、燃烧瓶火洼、连枷尖端暴击、回旋镖返回提示
func foxlab_is_weapon_bound_effect(effect) -> bool:
	return effect is SlowInZoneEffect or effect is PlayerNoHitEffect or effect is CrateDigChanceEffect\
		or effect is DeflectProjectilesEffect or effect is CarbonBowStatEffect or effect is FirePuddleOnHitEffect\
		or effect.key_hash in foxlab_weapon_bound_key_hashes\
		or effect.get_id() in foxlab_weapon_bound_effect_ids\
		or effect.text_key.to_upper() in foxlab_weapon_bound_text_keys

func foxlab_has_projectiles_on_hit(weapon) -> bool:
	for effect in weapon.effects:
		if effect is ProjectilesOnHitEffect:
			return true
	return false

func foxlab_is_useless_weapon_effect(effect, weapon, has_projectiles_on_hit = null) -> bool:
	if foxlab_is_weapon_bound_effect(effect):
		return true
	var is_melee = weapon.type == WeaponData.Type.MELEE
	var is_boomerang = weapon.weapon_id_hash == Keys.weapon_boomerang_hash
	if is_melee and effect.key_hash == Keys.modify_every_x_projectile_hash:
		return true
	if (is_melee or is_boomerang) and (effect.key_hash == Keys.bounce_on_crit_hash or effect.key_hash == Keys.pierce_on_crit_hash):
		if has_projectiles_on_hit == null:
			has_projectiles_on_hit = foxlab_has_projectiles_on_hit(weapon)
		return not has_projectiles_on_hit
	return false

func foxlab_has_useful_weapon_effect(effects: Array, weapon) -> bool:
	if effects.empty():
		return false
	var has_projectiles_on_hit = (weapon.type == WeaponData.Type.MELEE or weapon.weapon_id_hash == Keys.weapon_boomerang_hash) and foxlab_has_projectiles_on_hit(weapon)
	for effect in effects:
		if not foxlab_is_useless_weapon_effect(effect, weapon, has_projectiles_on_hit):
			return true
	return false

func foxlab_get_primary_stat_level_up_map():
	if foxlab_primary_stat_level_up_map.empty():
		foxlab_primary_stat_level_up_map = [{}, {}]
		var level_up_value_map = foxlab_primary_stat_level_up_map[0]
		var level_up_id_map = foxlab_primary_stat_level_up_map[1]
		var primary_stats = Utils.foxlab_get_stats_in_container()[0]
		Utils.foxlab_log("vanilla primary stat upgrades:")
		for upgrade in ItemService.get_pool(0, ItemService.TierData.UPGRADES):
			if upgrade.effects.size() == 1:
				var effect = upgrade.effects[0]
				if effect.custom_key_hash == Keys.empty_hash and effect.key_hash in primary_stats and effect.get_id() == Effect.get_id():
					if not effect.key_hash in level_up_value_map:
						level_up_value_map[effect.key_hash] = effect.value
						level_up_id_map[upgrade.upgrade_id_hash] = 1
						Utils.foxlab_log(tr(upgrade.get_name_text()))
		Utils.foxlab_log("primary stats that not in upgrades:")
		for stat in primary_stats:
			if not stat in level_up_value_map:
				level_up_value_map[stat] = 1
				Utils.foxlab_log(tr(Keys.hash_to_string[stat].to_upper()))
	return foxlab_primary_stat_level_up_map

func foxlab_is_vanilla_upgrade(upgrade_data):
	return upgrade_data.effects.size() == 1 and (upgrade_data.upgrade_id_hash in Utils.foxlab_get_primary_stat_level_up_map()[1] or\
			upgrade_data.upgrade_id_hash == ItemService.weapon_slot_upgrade_data.upgrade_id_hash)

class FoxlabHiddenStatRow extends Reference:
	var row
	var parent: Node
	var index: int = 0

func foxlab_snapshot_hidden_stat_rows(stats_container) -> Array:
	var hidden_stat_rows = []
	for stats_vbox_path in ["MarginContainer/VBoxContainer2/PrimaryStats", "MarginContainer/VBoxContainer2/SecondaryStats"]:
		var stats_vbox = stats_container.get_node_or_null(stats_vbox_path)
		if stats_vbox == null:
			continue
		for stat_row in stats_vbox.get_children():
			if "key" in stat_row and not stat_row.visible:
				var hidden_row = FoxlabHiddenStatRow.new()
				hidden_row.row = stat_row
				hidden_row.parent = stats_vbox
				hidden_row.index = stat_row.get_index()
				hidden_stat_rows.append(hidden_row)
	for hidden_row in hidden_stat_rows:
		hidden_row.parent.move_child(hidden_row.row, 0)
	return hidden_stat_rows

func foxlab_restore_hidden_stat_rows(hidden_stat_rows: Array) -> void:
	for i in range(hidden_stat_rows.size() - 1, -1, -1):
		var hidden_row = hidden_stat_rows[i]
		hidden_row.parent.move_child(hidden_row.row, hidden_row.index)

func foxlab_get_stats_in_container():
	if foxlab_stats_in_container.empty():
		var stats_container = foxlab_stats_container
		var hidden_stat_rows = foxlab_snapshot_hidden_stat_rows(stats_container)
		add_child(stats_container)
		stats_container.visible = false
		var hidden_stats_shown = false
		for tab_value in [stats_container.Tab.SECONDARY, stats_container.Tab.PRIMARY]:
			stats_container.update_tab(tab_value)
			for hidden_row in hidden_stat_rows:
				if hidden_row.row.visible:
					hidden_stats_shown = true
		foxlab_restore_hidden_stat_rows(hidden_stat_rows)
		if not hidden_stats_shown:
			for hidden_row in hidden_stat_rows:
				foxlab_stats_invisible_in_container[Keys.generate_hash(hidden_row.row.key.to_lower())] = 0
		Utils.foxlab_log("stats container order: ")
		if stats_container._primary_stats != null and stats_container._secondary_stats != null:
			for container in [stats_container._primary_stats, stats_container._secondary_stats]:
				foxlab_stats_in_container.append([])
				Utils.foxlab_log("========")
				var stats_added = {}
				var stats = foxlab_stats_in_container.back()
				for stat in container.get_children():
					if "key_hash" in stat and not stat.key_hash in foxlab_stats_invisible_in_container and not stat.key_hash in stats_added:
						stats.append(stat.key_hash)
						stats_added[stat.key_hash] = 1
						Utils.foxlab_log(Keys.hash_to_string[stat.key_hash], " visible: ", stat.visible)
		stats_container.queue_free()
		Utils.foxlab_log("====order end====")
	return foxlab_stats_in_container

func foxlab_try_complete_tasks(player_index: int):
	var effects = RunData.get_player_effects(player_index)
	if effects[Utils.foxlab_tasks_hash].empty():
		return
	for task in effects[Utils.foxlab_tasks_hash]:
		if (task.max_execs < 0 or effects[task.custom_key_hash] < task.max_execs):
			var stat_value = RunData.get_stat(task.key_hash, player_index)
			if (task.comparison >= 0 and stat_value >= task.value) or\
				(task.comparison < 0 and stat_value < task.value):
				RunData.add_stat(task.custom_key_hash, 1, player_index)
				for effect in task.sub_effects:
					effect.apply(player_index)

func foxlab_item_has_object_effect(item_data) -> bool:
	if item_data.my_id_hash in foxlab_object_effect_item:
		return foxlab_object_effect_item[item_data.my_id_hash]
	if item_data.is_structure_item() or item_data.is_pet_item():
		foxlab_object_effect_item[item_data.my_id_hash] = true
	else:
		foxlab_object_effect_item[item_data.my_id_hash] = false
		for effect in item_data.effects:
			var checking_key_hash = (effect.key_hash if effect.custom_key_hash == Keys.empty_hash else effect.custom_key_hash)
			if checking_key_hash != Keys.empty_hash and checking_key_hash in RunData.effect_keys_full_serialization:
					foxlab_object_effect_item[item_data.my_id_hash] = true
					break
	return foxlab_object_effect_item[item_data.my_id_hash]

func foxlab_get_dlc(dlc_id: String):
	if dlc_id in ProgressData.active_update_data:
		return ItemService.get_dlc_data_by_id(dlc_id)
	return null

func foxlab_fit_item_icon_scale(texture: Texture, base_scale: float = 0.5) -> Vector2:
	var standard_icon_size = ItemService.get_characters()[0].icon.get_size()
	var texture_size = texture.get_size()
	var scale_factor = base_scale
	if texture_size != standard_icon_size:
		scale_factor = base_scale * standard_icon_size.x / max(texture_size.x, texture_size.y)
	return Vector2(scale_factor, scale_factor)

func foxlab_is_sellable_item(item_data)->bool:
	return item_data.can_be_looted and not item_data is CharacterData

func foxlab_shopaholic_get_items_to_lose(player_index: int, count: int) -> Array:
	var result: Array = []
	if count <= 0:
		return result
	var effects = RunData.get_player_effects(player_index)
	var forced_hashes = {}
	for entry in effects[foxlab_force_remove_on_reroll_hash]:
		forced_hashes[entry[0]] = true
	var items_ref = RunData.get_player_items_ref(player_index)
	var tier_consumed_item = null
	var increase_tier_effects: Array = RunData.get_player_effect(Keys.increase_tier_on_reroll_hash, player_index)
	if not increase_tier_effects.empty():
		for player_item in items_ref:
			if player_item.my_id_hash != increase_tier_effects[0][0]:
				continue
			for effect in player_item.effects:
				if effect.custom_key_hash == Keys.increase_tier_on_reroll_hash and effect.value == increase_tier_effects[0][1]:
					tier_consumed_item = player_item
					break
			if tier_consumed_item != null:
				break
	for i in range(items_ref.size() - 1, -1, -1):
		var item_data = items_ref[i]
		if item_data == tier_consumed_item or forced_hashes.has(item_data.my_id_hash):
			continue
		if foxlab_is_sellable_item(item_data):
			result.append(item_data)
			if result.size() >= count:
				break
	return result

# 同名商店商品的同一性判断（用于区分诅咒/普通等同名不同数据的变体）：
# 不同名直接判不同；同名先比实例（会话内各处共享实例，正常游玩都在此命中）；
# 实例不同（存档恢复后是两批实例）再按序列化数据比较，与原版 is_same_item 同法，武器同样适用
func foxlab_same_shop_item(a, b) -> bool:
	if a.my_id_hash != b.my_id_hash:
		return false
	if a == b:
		return true
	return str(a.serialize()) == str(b.serialize())

# 商店元组 [item_data, wave_value] 的同一性判断，波次（基础价）不同即视为不同条目
func foxlab_same_shop_tuple(a: Array, b: Array) -> bool:
	return a[1] == b[1] and foxlab_same_shop_item(a[0], b[0])

func foxlab_is_same_prev_item(a, b) -> bool:
	if a == null or b == null:
		return false
	if a.my_id_hash in Keys.item_builder_turret_n_hash and b.my_id_hash in Keys.item_builder_turret_n_hash:
		return true
	return ItemService.is_same_item(a, b)

func foxlab_multiply_stats(stats: Array, player_index: int, permanent: bool = true) -> void :
	if stats.empty():
		return
	for stat_to_mul in stats:
		var stat = stat_to_mul[0]
		var mul = stat_to_mul[1] as float
		if stat == Keys.materials_hash:
			var gold = RunData.get_player_gold(player_index)
			var gold_delta = gold * mul - gold
			RunData.add_gold(gold_delta, player_index)
			if not permanent:
				var actual_gain = gold * abs(mul) - gold
				if RunData.get_player_gold(player_index) < 0:
					RunData.foxlab_is_midnight[player_index] = true
				RunData.emit_signal("stat_added", Keys.stat_materials_hash, actual_gain, 0.0, player_index)
				RunData.add_tracked_value(player_index, character_foxlab_ghost_envoy_hash, actual_gain)
		else:
			var value = RunData.get_stat(stat, player_index)
			var value_delta = value * mul - value
			var stat_gain = RunData.get_stat_gain(stat, player_index)
			var actual_value_delta = value_delta
			if stat_gain > 0.0:
				actual_value_delta = round(value_delta / stat_gain) as int
			if actual_value_delta != 0:
				if permanent:
					RunData.add_stat(stat, actual_value_delta, player_index)
				else:
					TempStats.add_stat(stat, actual_value_delta, player_index)
					RunData.emit_signal("stat_added", stat, value_delta, 0.0, player_index)

var _foxlab_vanilla_convert = false


func foxlab_convert_remainder(stats: Array, player_index:int):
	if stats.empty():
		return
	for stat_to_convert in stats:
		var pct_converted:float = stat_to_convert.pct_converted/100.0
		var stat_name :int= stat_to_convert.key_hash
		var stat_dividend :int= stat_to_convert.value
		var remainder_offset:int = stat_to_convert.offset
		var keep_value = stat_to_convert.keep_value
		var to_stat:int = stat_to_convert.to_stat_hash
		var to_stat_scaling:float= stat_to_convert.to_stat_scaling
		var storage_method = stat_to_convert.storage_method
		var is_negative_key:bool = stat_to_convert.is_negative_key

		var stat_value :int = 0
		if stat_name == Keys.materials_hash:
			stat_value = RunData.get_player_gold(player_index)
		elif stat_name == Keys.random_hash:
			stat_value = Utils.randi()
		else:
			stat_value = RunData.get_stat(stat_name, player_index) as int
		stat_value = (stat_value * pct_converted) as int
		if stat_value != 0 and stat_value < 0 != is_negative_key:
			continue
		var stat_remainder = stat_value if stat_dividend == 0 else stat_value % stat_dividend
		stat_remainder += remainder_offset
		var actual_stat_added = round(stat_remainder * to_stat_scaling) as int
		var stat_added_gain = RunData.get_stat_gain(to_stat, player_index)
		if stat_added_gain > 0.0:
			actual_stat_added = round(actual_stat_added / stat_added_gain) as int

		if storage_method == Effect.StorageMethod.REPLACE:
			if to_stat in [Keys.lock_current_weapons_hash, Keys.disable_item_locking_hash, Keys.item_steals_hash]:
				actual_stat_added = max(0, actual_stat_added)
			RunData.get_player_effects(player_index)[to_stat] = actual_stat_added
		else:
			RunData.get_player_effects(player_index)[to_stat] += actual_stat_added
		if actual_stat_added != 0:
			RunData.emit_signal("stat_added", to_stat, actual_stat_added, 0.0, player_index)

		Utils.foxlab_log("remainder stat: %s, stat_value: %d, stat_dividend: %d, remainder: %d, actual_stat_added: %d, to_stat: %s" %
			[stat_name, stat_value, stat_dividend, stat_remainder, actual_stat_added, to_stat ])

		if keep_value == 1 or stat_name == Keys.random_hash:
			continue

		if keep_value == 0:
			RunData.get_player_effects(player_index)[stat_name] = 0
			continue

		var actual_stat_removed = stat_remainder
		var stat_removed_gain = RunData.get_stat_gain(stat_name, player_index)
		if stat_removed_gain > 0.0:
			actual_stat_removed = round(stat_remainder / stat_removed_gain) as int
		if stat_name == Keys.materials_hash:
			RunData.remove_gold(actual_stat_removed, player_index)
		else:
			RunData.remove_stat(stat_name, actual_stat_removed, player_index)

# 不用is BuilderTurret：解析期引用全局类会提前加载脚本链，且被扩展重绑定后判定失效
func foxlab_is_builder_turret(node) -> bool:
	return node != null and node.get("_init_stats_args_build") != null and node.get("_stats_every_x_shots") != null and node.get("projectiles_on_hit") != null

func foxlab_resolve_explosion_source(from):
	var source = from
	if is_instance_valid(source) and source is PlayerExplosion:
		source = source.source
	return source if is_instance_valid(source) else null

# 通缉令缓存依赖内容集/DLC状态，懒重建；item_sets_changed / dlc 变化时主动清空
func foxlab_clear_wanted_caches() -> void :
	foxlab_item_wanted.clear()
	foxlab_item_wanted_hash.clear()
	foxlab_unknown_elites.clear()

func foxlab_is_dlc_stat_active(stat_hash: int) -> bool:
	if stat_hash == Keys.stat_curse_hash:
		return ProgressData.is_curse_active()
	if stat_hash == Keys.stat_evolution_hash:
		return ProgressData.is_evolution_active()
	return true

######## 扩展 ######

func _init() -> void :
	foxlab_on_android = OS.get_name() == "Android"

func reset_stat_keys() -> void :
	.reset_stat_keys()
	# 原版 ItemService.stats 是编辑器数组，只含本体属性；DLC 主属性（诅咒/进化）挂在
	# 各内容集的 item_set.stats 里，补进 mod 自建的主属性表，主属性修改/例外显示才能覆盖它们
	foxlab_primary_stat_keys = _primary_stat_keys.duplicate()
	Utils.foxlab_log("======extra primary stats:======")
	for update_data in ItemService.update_data_list:
		if update_data == null or update_data.item_set == null:
			continue
		for stat in update_data.item_set.stats:
			if stat.is_dlc_stat and not foxlab_is_dlc_stat_active(stat.stat_hash):
				continue
			if stat.is_primary_stat and not foxlab_primary_stat_keys.has(stat.stat_hash):
				foxlab_primary_stat_keys.append(stat.stat_hash)
				Utils.foxlab_log("stat: ", Keys.hash_to_string[stat.stat_hash])
	Utils.foxlab_log("======end======")
	foxlab_clear_wanted_caches()
	foxlab_evil_mob_units.clear()

	foxlab_stats_in_container.clear()
	foxlab_stats_invisible_in_container.clear()
	if is_instance_valid(foxlab_stats_container):
		foxlab_stats_container.queue_free()
	foxlab_stats_container = load("res://ui/menus/shop/stats_container.tscn").instance()

	foxlab_primary_stat_level_up_map.clear()
	foxlab_primary_stat_gain_map.clear()
	_foxlab_init_primary_stat_gain_map()

func convert_stats(stats: Array, player_index: int, permanent: bool = true) -> void :
	# 敌袭结束时，在恶魔转换执行之前执行尾数转换
	if _foxlab_vanilla_convert:
		if permanent: #敌袭结束
			foxlab_multiply_stats(RunData.get_player_effect(foxlab_multiply_stats_end_of_wave_hash, player_index), player_index, permanent)
			foxlab_convert_remainder(RunData.get_player_effect(foxlab_convert_remainder_end_of_wave_hash, player_index), player_index)
			for effect in RunData.get_player_effect(foxlab_always_convert_stats_end_of_wave_hash, player_index):
				.convert_stats([effect], player_index, permanent)
		else: #敌袭中途
			foxlab_multiply_stats(RunData.get_player_effect(foxlab_multiply_stats_half_wave_hash, player_index), player_index, permanent)
			for effect in RunData.get_player_effect(foxlab_always_convert_stats_half_wave_hash, player_index):
				.convert_stats([effect], player_index, permanent)

	.convert_stats(stats, player_index, permanent)

	if _foxlab_vanilla_convert:
		if permanent:
			foxlab_try_complete_tasks(player_index)

	LinkedStats.reset_player(player_index)
