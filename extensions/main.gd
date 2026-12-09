extends "res://main.gd"

#全局杀敌获得属性
var foxlab_enemy_killed_this_wave = [0, 0, 0, 0]
var foxlab_boss_killed_this_wave = [0, 0, 0, 0]
#基于当前属性值的击杀（分段）
var foxlab_enemy_killed_this_wave_piecewise = [{}, {}, {}, {}]
var foxlab_gain_stat_every_killed_enemies = [{}, {}, {}, {}] #有上限限制的属性

#异变相关
var foxlab_mutate_chance:Array = [0, 0, 0, 0]
var foxlab_should_check_mutation:Array = [false, false, false, false]
var foxlab_bosses_this_wave = [0, 0, 0, 0]

# 智械危机：构筑物暴击击杀的触发冷却（one_shot Timer，类似 lifesteal_timer）
var foxlab_struct_crit_cd_timers = [null, null, null, null]

const FOXLAB_STAT_MOD_CHANCE:float = 0.2
var foxlab_mutate_boost = [null, null, null, null]

#贯通改为反弹相关
var foxlab_original_piercing = [0, 0, 0, 0]

#超度相关
var foxlab_seed_timers = [null, null, null, null]
var foxlab_next_gold_player: int

# 额外碰撞判定
var foxlab_should_check_extra_hit = false

var FoxLabPriorityQueue = preload("res://mods-unpacked/JonathanFox-FoxLab/contents/data_structs/priority_queue.gd")
var foxlab_enemy_summary = {}
var foxlab_enemy_hp_priority_queue = null
var foxlab_enemy_dmg_priority_queue = null
var _foxlab_proj_on_death_stat_caches= [null, null, null, null]
var _foxlab_spawn_projectile_args = WeaponServiceSpawnProjectileArgs.new()
var _foxlab_bullet_color_gradient:Gradient = null

var _foxlab_explode_on_burn_args = [WeaponServiceExplodeArgs.new(), WeaponServiceExplodeArgs.new(), WeaponServiceExplodeArgs.new(), WeaponServiceExplodeArgs.new()]
var _foxlab_explode_on_burn_stats = [null, null, null, null]
var _foxlab_init_stats_args = WeaponServiceInitStatsArgs.new()

var foxlab_burning_particle = load("res://particles/burning/torch_burning_particles.tscn")
var _foxlab_fox_tiger_scene = load("res://mods-unpacked/JonathanFox-FoxLab/contents/entities/units/pet/fox_tiger/fox_tiger.tscn")

var _foxlab_entity_birth_entered_players = {}

var FoxLabBuilderTurretManager = preload("res://mods-unpacked/JonathanFox-FoxLab/contents/entities/structures/turret/builder_turret_mamaner/builder_turret_manager.gd")
var foxlab_builder_turret_manager = null

func foxlab_get_builder_turret_manager():
	if foxlab_builder_turret_manager == null:
		foxlab_builder_turret_manager = FoxLabBuilderTurretManager.new()
		add_child(foxlab_builder_turret_manager)
	return foxlab_builder_turret_manager

########### 波次开始获得东西相关 ##############
func foxlab_receive_item_stat_ready():
	for player_index in _players.size():
		var need_reset_player: bool = false
		# 条目格式：[道具key, 个数, 诅咒标记]
		var receive_item_effects: Array = RunData.get_player_effect(Utils.foxlab_effect_receive_item_at_wave_hash, player_index)
		if not receive_item_effects.empty():
			for receive_item_effect in receive_item_effects:
				foxlab_get_item(receive_item_effect[0], receive_item_effect[1], player_index, receive_item_effect[2])
			need_reset_player = true

		# [key, value, starting_wave, end_wave]
		var stats_end_of_wave_after_wave: Array = RunData.get_player_effect(Utils.foxlab_stats_end_of_wave_after_wave_hash, player_index)
		if not stats_end_of_wave_after_wave.empty():
			var remove_array= []
			for j in stats_end_of_wave_after_wave.size():
				var eff = stats_end_of_wave_after_wave[j]
				if RunData.current_wave == int(eff[2]):
					var effect_items: Array = RunData.get_player_effect(Keys.stats_end_of_wave_hash, player_index)
					var has_effect: bool = false
					for existing_item in effect_items:
						if existing_item[0] == eff[0]:
							existing_item[1] += int(eff[1])
							has_effect = true
							break
					if not has_effect:
						effect_items.append([eff[0], int(eff[1])])
				if RunData.current_wave == (int(eff[3]) + 1):
					var effect_items: Array = RunData.get_player_effect(Keys.stats_end_of_wave_hash, player_index)
					for i in effect_items.size():
						var effect_item = effect_items[i]
						if effect_item[0] == eff[0]:
							effect_item[1] -= eff[1]
							if effect_item[1] == 0:
								effect_items.remove(i)
							break

					remove_array.push_back(eff)
			for j in remove_array:
				stats_end_of_wave_after_wave.erase(j)

		if need_reset_player:
			# 重置cache用，不然武器伤害之类的不会更新
			RunData._are_player_stats_dirty[player_index] = true

########### 敌袭开始消耗材料袋召唤击杀过的敌人 ##############
# 能否转换：至少有一条效果条目（消耗>0且对应击杀记录非空）
func foxlab_can_spawn_enemy_via_gold_bag(player_index: int) -> bool:
	for effect in RunData.get_player_effect(Utils.foxlab_spawn_enemy_via_gold_bag_hash, player_index):
		if effect[1] <= 0:
			continue
		if not RunData.get_player_effect(Utils.foxlab_killed_enemies_hash, 0)[effect[0]].empty():
			return true
	return false

func foxlab_spawn_enemy_via_gold_bag_ready():
	var convertible_players: Array = []
	for player_index in _players.size():
		if foxlab_can_spawn_enemy_via_gold_bag(player_index):
			convertible_players.append(player_index)
	if convertible_players.empty():
		return

	var gold_budget_per_player: int = RunData.bonus_gold / convertible_players.size()
	for player_index in convertible_players:
		var gold_budget: int = gold_budget_per_player
		# 条目格式：[类型key(boss/looting_enemies), 每次消耗材料数, 是否魅惑, 每波上限]
		for effect in RunData.get_player_effect(Utils.foxlab_spawn_enemy_via_gold_bag_hash, player_index):
			# 击杀记录统一在0号玩家身上，全队共享
			var killed = RunData.get_player_effect(Utils.foxlab_killed_enemies_hash, 0)[effect[0]]
			if killed.empty():
				continue
			var cost: int = effect[1]
			if cost <= 0:
				continue
			var proc_left: int = effect[3] if effect[3] >= 0 else Utils.LARGE_NUMBER
			while proc_left > 0 and gold_budget >= cost and RunData.bonus_gold >= cost:
				var enemy_id_hash = Utils.get_rand_element(killed.keys())
				Utils.foxlab_log(" spawn ", Keys.hash_to_string[enemy_id_hash])
				var scene = ItemService.foxlab_get_enemy_scene(enemy_id_hash)
				if scene == null:
					break
				RunData.remove_bonus_gold(cost)
				gold_budget -= cost
				var pos = ZoneService.get_rand_pos()
				_entity_spawner.on_enemy_wanted_to_spawn_an_enemy(scene, pos, null, player_index if effect[2] else -1)
				proc_left -= 1

########### 敌袭开始第5秒复制构筑物/宠物 ##############
# 效果值X>0时，波次开始第5秒，复制离玩家最近的X个构筑物或宠物（玩家死亡则随机选X个；
# 超出场上总数则超出部分随机重复复制；场上没有则不发生；可以复制其他玩家的）
func foxlab_copy_pets_structures_ready():
	var need_check: bool = false
	for player_index in _players.size():
		if RunData.get_player_effect_bool(Utils.foxlab_copy_pets_structures_on_wave_start_hash, player_index):
			need_check = true
			break
	if need_check:
		var _error = get_tree().create_timer(Utils.FOXLAB_COPY_PETS_STRUCTURES_DELAY, false).connect("timeout", self, "_foxlab_copy_pets_structures")

func _foxlab_copy_pets_structures() -> void:
	if _cleaning_up:
		return
	for player_index in _players.size():
		_foxlab_copy_pets_structures_for_player(player_index)

func _foxlab_copy_pets_structures_for_player(player_index: int) -> void:
	var count: int = RunData.get_player_effect(Utils.foxlab_copy_pets_structures_on_wave_start_hash, player_index)
	if count <= 0:
		return

	# 只保留非空列表
	var jellyshields: Array = []
	for owner_player in _players:
		jellyshields.append_array(owner_player.jellyshields)
	var lists: Array = []
	for list in [_entity_spawner.structures, _entity_spawner.pets, jellyshields]:
		var visible_list: Array = []
		for entity in list:
			if entity.sprite.visible:
				visible_list.append(entity)
		if not visible_list.empty():
			lists.append(visible_list)
	if lists.empty():
		return

	var player = _players[player_index]
	var selected: Array = []
	if not player.dead:
		# 活着：topK取离玩家最近的前X个——小顶堆存负距离，堆满X个后淘汰最远的，O(N logK)
		var queue = FoxLabPriorityQueue.new()
		for list in lists:
			for original in list:
				if queue.size() < count:
					# 堆顶是最远的
					queue.push(original, -original.global_position.distance_squared_to(player.global_position))
				else:
					# 当前 K 个里最远的距离
					var farthest = -queue.top_priority()
					var current = original.global_position.distance_squared_to(player.global_position)
					if current < farthest:
						# 弹出最远的
						queue.pop()
						queue.push(original, -current) # 放入更近的
		while not queue.empty():
			var original = queue.pop()
			var targetable = queue.empty()
			selected.append([original, targetable])
	# 死亡（或超出场上总数）：随机补足（两级随机）
	while selected.size() < count:
		selected.append([Utils.get_rand_element(Utils.get_rand_element(lists)), false])

	for selection in selected:
		var original = selection[0]
		if original is Jellyshield:
			_foxlab_spawn_entity_birth_for_fox_copy(EntityType.PET, player.jellyshield_scene,
													original.global_position, null, player_index, selection[1], true)
			continue
		var scene = Utils.foxlab_pets_structures_pool_id_scene_map.get(original.pool_id)
		var data = _entity_spawner.foxlab_pets_structures_node_data_map.get(original)
		if scene == null:
			continue
		_foxlab_spawn_entity_birth_for_fox_copy(EntityType.PET if original is Pet else EntityType.STRUCTURE,
												scene,
												ZoneService.get_rand_pos_in_area(original.global_position, 250) if original is Pet else ZoneService.get_rand_pos(),
												data,
												player_index,
												selection[1])

func _foxlab_spawn_entity_birth_for_fox_copy(
	type: int,
	scene: PackedScene,
	pos: Vector2,
	data: Resource = null,
	player_index= - 1,
	targetable: bool = false,
	is_jellyshield: bool = false
):
	var entity_birth = get_node_from_pool(_entity_spawner._entity_birth_pool_id, _births_container)

	if entity_birth == null:
		entity_birth = _entity_spawner.entity_birth_scene.instance()
		add_birth(entity_birth)
	else:
		if entity_birth.is_connected("birth_timeout", _entity_spawner, "on_entity_birth_timeout"):
			entity_birth.disconnect("birth_timeout", _entity_spawner, "on_entity_birth_timeout")
	entity_birth.connect("birth_timeout", self, "_on_foxlab_fox_entity_birth_timeout", [targetable, is_jellyshield])

	var request = SpawnRequest.new(type, scene, pos)
	request.data = data
	request.player_index = player_index
	entity_birth.start(request)

func _on_foxlab_fox_entity_birth_timeout(birth: EntityBirth, targetable: bool, is_jellyshield: bool):
	if _cleaning_up:
		return
	_entity_spawner._spawn_entity_args._init(birth.global_position, -1 if is_jellyshield else birth.request.type)
	_entity_spawner._spawn_entity_args.player_index = birth.request.player_index

	var copy = null
	# 玩家死亡时，水母盾跟随死亡，不再召唤
	if not _cleaning_up and (not is_jellyshield or not _players[birth.request.player_index].dead):
		copy = _entity_spawner.spawn_entity(birth.request.scene, _entity_spawner._spawn_entity_args, birth.request.data, birth.request.source, birth.request.charmed_by)
	if copy is Jellyshield:
		var owner_player = _players[birth.request.player_index]
		owner_player.jellyshields.append(copy)
		var angle: float = owner_player.jellyshields[0]._angle
		for i in owner_player.jellyshields.size():
			var jellyshield = owner_player.jellyshields[i]
			jellyshield.init_trajectory(i, owner_player.jellyshields.size(), owner_player)
			jellyshield._angle = angle
		copy.update_highlight()
		owner_player.foxlab_connect_jelly_shields()

	birth.disconnect("birth_timeout", self, "_on_foxlab_fox_entity_birth_timeout")
	birth.connect("birth_timeout", _entity_spawner, "on_entity_birth_timeout")
	add_node_to_pool(birth, _entity_spawner._entity_birth_pool_id)

	if copy == null:
		return
	copy.add_outline(Color("#fd6a2d"))
	if targetable and not (copy is Pet and copy.can_be_targeted_by_enemies):
		var args = EntitySpawner.SpawnEntityArgs.new(copy.global_position, - 1)
		args.player_index = birth.request.player_index
		var fake_fox_pet = _entity_spawner.spawn_entity(_foxlab_fox_tiger_scene,args)
		fake_fox_pet.foxlab_set_original(copy)

########### 异变相关 ###############
func _foxlab_should_check_mutation(player_index: int)-> bool:
	foxlab_mutate_chance[player_index] = max(0, RunData.get_player_effect(Utils.foxlab_mutate_alive_enemy_hash, player_index))
	if foxlab_mutate_chance[player_index]:
		return true
	for structure_effect in RunData.get_player_effect(Keys.structures_hash, player_index):
		for effect in structure_effect.effects:
			if effect.key_hash == Utils.foxlab_mutate_alive_enemy_hash or effect.custom_key_hash == Utils.foxlab_mutate_alive_enemy_hash:
				return true
	for weapon in RunData.get_player_weapons_ref(player_index):
		for effect in weapon.effects:
			if effect.key_hash == Utils.foxlab_mutate_alive_enemy_hash or effect.custom_key_hash == Utils.foxlab_mutate_alive_enemy_hash:
				return true
	return false

func foxlab_mutation_ready():
	for i in RunData.get_player_count():
		foxlab_should_check_mutation[i] = _foxlab_should_check_mutation(i)
		if foxlab_should_check_mutation[i]:
			foxlab_mutate_boost[i] = BoostArgs.new()
			foxlab_mutate_boost[i].hp_boost = ItemService.foxlab_enemy_boost_args.hp_boost
			foxlab_mutate_boost[i].damage_boost = ItemService.foxlab_enemy_boost_args.damage_boost

func foxlab_seed_timers_ready():
	foxlab_next_gold_player = Utils.randi() % RunData.get_player_count()
	for player_index in RunData.get_player_count():
		if RunData.get_player_effect_bool(Utils.foxlab_enemy_interact_hash, player_index):
			# 类似lifesteal：one_shot计时器，每 1/FOXLAB_SEED_PER_SECOND 秒每个玩家最多生成一个种子
			var timer = Timer.new()
			timer.wait_time = 1.0 / Utils.FOXLAB_SEED_PER_SECOND
			timer.one_shot = true
			foxlab_seed_timers[player_index] = timer
			add_child(timer)

func foxlab_extra_hit_ready():
	for i in RunData.get_player_count():
		if RunData.get_player_effect_bool(Utils.foxlab_extra_hit_hash, i):
			foxlab_should_check_extra_hit = true
			break

func foxlab_enemy_priority_queue_ready():
	for i in RunData.get_player_count():
		var projectiles_on_type_change = RunData.get_player_effect(Utils.foxlab_projectile_on_enemy_type_change_hash, i)
		if not projectiles_on_type_change.empty():
			foxlab_enemy_hp_priority_queue = FoxLabPriorityQueue.new()
			foxlab_enemy_dmg_priority_queue = FoxLabPriorityQueue.new()
			_foxlab_bullet_color_gradient = Gradient.new()
			var offsets = [0, 0.4, 0.7, 0.9, 0.98]
			var colors = [Color("#EAE5E3"), Color("#A9BE7B"), Color("#F18f60"), Color("#CB523E"), Color("#822327")]
			for p in offsets.size():
				_foxlab_bullet_color_gradient.add_point(offsets[p], colors[p])
			break

func _on_enemy_took_damage_foxlab(enemy, value: int, _knockback_direction: Vector2, _is_crit: bool, _is_dodge: bool,\
		 _is_protected: bool, _armor_did_something: bool, args: TakeDamageArgs, _hit_type: int, _is_one_shot: bool) -> void :
	enemy._die_args_unit.from = Utils.foxlab_resolve_explosion_source(args.from)

	if args.from_player_index < 0 or args.from_player_index >= RunData.get_player_count():
		return

	foxlab_process_explode_on_burn(enemy, args)

	if enemy._pending_die:
		foxlab_process_landmine_on_death(enemy, args)
		foxlab_process_struct_crit_kill(_is_crit, args)
		_foxlab_process_frozen_unit_kill(enemy, args.from_player_index)
		return

	if not enemy.is_boosted and foxlab_should_check_mutation[args.from_player_index]:
		foxlab_process_enemy_mutate(enemy, args)

	foxlab_process_immed_burn(enemy, value, args)

func _on_neutral_took_damage_foxlab(neutral, _value: int, _knockback_direction: Vector2, _is_crit: bool, _is_dodge: bool, \
	_is_protected: bool, _armor_did_something: bool, args: TakeDamageArgs, _hit_type: int, _is_one_shot: bool) -> void :
	if args.from_player_index >= 0 and args.from_player_index < RunData.get_player_count():
		neutral._die_args_unit.from = Utils.foxlab_resolve_explosion_source(args.from)
		neutral._die_args_unit.killed_by_player_index = args.from_player_index

func foxlab_process_landmine_on_death(enemy, args: TakeDamageArgs):
	for _i in range(WeaponService.foxlab_spawn_landmines_on_enemy_death_count(args.hitbox, args.is_burning, args.from_player_index)):
		var pos = _entity_spawner.get_spawn_pos_in_area(enemy.global_position, 200)
		var queue = _entity_spawner.queues_to_spawn_structures[args.from_player_index]
		var request = SpawnRequest.new(EntityType.STRUCTURE, landmines_effect.scene, pos)
		request.data = landmines_effect
		queue.push_back(request)

func foxlab_process_struct_crit_kill(is_crit: bool, args: TakeDamageArgs):
	if is_crit and Utils.foxlab_resolve_explosion_source(args.hitbox.from) is Structure:
		if foxlab_struct_crit_cd_timers[args.from_player_index] == null:
			var timer = Timer.new()
			timer.one_shot = true
			foxlab_struct_crit_cd_timers[args.from_player_index] = timer
			add_child(timer)
		var cd_timer = foxlab_struct_crit_cd_timers[args.from_player_index]
		if cd_timer.is_stopped():
			cd_timer.start()
			for effect in RunData.get_player_effect(Utils.foxlab_temp_stats_on_structure_crit_hash, args.from_player_index):
				TempStats.add_stat(effect[0], effect[1], args.from_player_index)

func foxlab_process_enemy_mutate(enemy, args: TakeDamageArgs):
	var chance = foxlab_mutate_chance[args.from_player_index] / 100.0
	if is_instance_valid(args.hitbox):
		var foxlab_damage_source = Utils.foxlab_resolve_explosion_source(args.hitbox.from)
		for effect in foxlab_damage_source.effects if foxlab_damage_source is Structure else args.hitbox.effects:
			if effect.key_hash == Utils.foxlab_mutate_alive_enemy_hash:
				chance += effect.value / 100.0
	if enemy is Boss:
		chance = chance * 0.08 / (1 + foxlab_bosses_this_wave[args.from_player_index])
	if Utils.get_chance_success(chance):
		foxlab_bosses_this_wave[args.from_player_index] += ItemService.foxlab_spawn_random_enemy(enemy, foxlab_bosses_this_wave[args.from_player_index], args.from_player_index)
		if RunData.get_player_effect_bool(Utils.foxlab_gain_stat_on_mutate_hash, args.from_player_index) and Utils.get_chance_success(chance):
			var boost_enemy = Utils.get_rand_element(_entity_spawner.get_all_enemies(false))
			if not is_instance_valid(boost_enemy) or boost_enemy._pending_die:
				return

			foxlab_mutate_boost[args.from_player_index].speed_boost =  0 if boost_enemy is Boss else ItemService.foxlab_enemy_boost_args.attack_speed_boost
			var pre_state = boost_enemy.can_be_boosted
			boost_enemy.can_be_boosted = true
			boost_enemy.boost(foxlab_mutate_boost[args.from_player_index])
			boost_enemy.can_be_boosted = pre_state

			for _i in range(1 + RunData.current_wave / 5):
				var add_mod :bool = Utils.get_chance_success(FOXLAB_STAT_MOD_CHANCE)
				var stat = Utils.get_rand_element(Utils.foxlab_primary_stat_gain_map.keys()) if add_mod else Utils.get_rand_element(Utils.foxlab_primary_stat_gain_map.values())
				var value = Utils.randi_range(3, 5) if add_mod else Utils.randi_range(1, 2)
				if stat == Keys.stat_evolution_hash:
					var current = RunData.get_player_effect(stat, args.from_player_index)
					if current < 0:
						value = -value
					elif current == 0:
						if RunData.is_mutant_only(args.from_player_index) or\
						(not RunData.is_meca_only(args.from_player_index) and not RunData.is_dual_evolution(args.from_player_index) and Utils.get_chance_success(0.5)):
							value = -value
				RunData.add_stat(stat, value, args.from_player_index)
				RunData.add_tracked_value(args.from_player_index, Utils.character_foxlab_refactor_hash, abs(value), add_mod)

func foxlab_process_immed_burn(enemy, value: int, args: TakeDamageArgs):
	# 有hitbox（一定是非燃烧伤害）或者没有hitbox且没有燃烧（象宝宝之类）
	if (args.hitbox or not args.is_burning) and RunData.get_player_effect_bool(Utils.foxlab_instant_burn_hash, args.from_player_index) and\
		enemy._burning and (value >= enemy._burning.damage or Utils.get_chance_success(value / (enemy._burning.damage as float))):
		for _slot_id in enemy._burnings:
			enemy._burnings[_slot_id].duration += 1
		var health_before = enemy.current_stats.health
		enemy._on_BurningTimer_timeout()
		var health_after = enemy.current_stats.health
		RunData.add_tracked_value(args.from_player_index, Utils.character_foxlab_nyuba_hash, health_before - health_after)

func foxlab_process_explode_on_burn(enemy, args: TakeDamageArgs):
	# 不是燃烧或烧完了
	if (args.hitbox or not args.is_burning) or enemy._burning == null:
		return

	var player_index = args.from_player_index
	var effect = RunData.get_player_effect(Utils.foxlab_explode_on_burn_hash, player_index)

	var explosion_chance= 0.0
	for explosion in effect:
		explosion_chance += explosion.chance
	if not Utils.get_chance_success(explosion_chance):
		return

	var burning_data = _players[player_index].foxlab_get_burning_data()

	var first_effect = effect[0]
	if _foxlab_explode_on_burn_stats[player_index] == null:
		_foxlab_explode_on_burn_stats[player_index] = WeaponService.init_base_stats(first_effect.stats, player_index, _foxlab_init_stats_args, false, true)
	var first_stats = _foxlab_explode_on_burn_stats[player_index]

	var position = Utils.get_random_offset_position(enemy.global_position, 10)
	var explode_args = _foxlab_explode_on_burn_args[player_index]
	explode_args.pos = position
	explode_args.damage = enemy._burning.damage
	explode_args.scaling_stats = burning_data.scaling_stats
	explode_args.accuracy = first_stats.accuracy
	explode_args.crit_chance = first_stats.crit_chance
	explode_args.crit_damage = first_stats.crit_damage
	explode_args.burning_data = burning_data
	explode_args.from_player_index = player_index
	explode_args.ignored_objects = [ ]
	explode_args.damage_tracking_key_hash = first_effect.tracking_key_hash
	if is_instance_valid(enemy._burning.from):
		explode_args.from = enemy._burning.from
	else:
		explode_args.from = null
	var explosion = WeaponService.explode(first_effect, explode_args)
	if explode_args.from != null and explode_args.from is Weapon:
		explosion.connect("hit_something", explode_args.from, "on_weapon_hit_something", [explosion._hitbox])
		if not explosion.is_connected("killed_something", explode_args.from, "on_killed_something"):
			explosion.connect("killed_something", explode_args.from, "on_killed_something", [explosion._hitbox])

##########贯通改为反弹相关########
func foxlab_piercing_is_bounce_ready():
	for player_index in range(RunData.get_player_count()):
		if not RunData.get_player_effect_bool(Utils.foxlab_piercing_is_bounce_hash, player_index):
			continue
		var effects = RunData.get_player_effects(player_index)
		foxlab_original_piercing[player_index] = effects[Keys.pierce_on_crit_hash]
		if foxlab_original_piercing[player_index]:
			effects[Keys.pierce_on_crit_hash] = 0
			effects[Keys.bounce_on_crit_hash] += foxlab_original_piercing[player_index]

func foxlab_gain_stat_every_killed_enemies_ready():
	for player_index in range(RunData.get_player_count()):
		var effects = RunData.get_player_effect(Utils.foxlab_gain_stat_every_killed_enemies_hash, player_index)
		for effect in effects:
			if effect.size() > 3:
				foxlab_gain_stat_every_killed_enemies[player_index][effect[0]] = 0
			if effect[2] <= 0:
				foxlab_enemy_killed_this_wave_piecewise[player_index][effect[0]] = 0

# ref: func spawn_consumables(unit: Unit)，但是只要判定掉落消耗品，就会掉落箱子
func foxlab_spawn_crate(unit) -> bool:
	var consumable_to_spawn: ConsumableData = ItemService.get_consumable_to_drop(unit, 1.0)
	if consumable_to_spawn != null and consumable_to_spawn.my_id_hash in [Keys.consumable_item_box_hash, Keys.consumable_legendary_item_box_hash]:
		var consumable: Consumable = get_node_from_pool(_consumable_pool_id, _consumables_container)
		if consumable == null:
			consumable = consumable_scene.instance()
			_consumables_container.call_deferred("add_child", consumable)
			var _error = consumable.connect("picked_up", self, "on_consumable_picked_up")
			yield(consumable, "ready")

		consumable.already_picked_up = false
		consumable.consumable_data = consumable_to_spawn
		consumable.set_texture(consumable_to_spawn.icon)
		var pos = unit.global_position
		var dist = rand_range(50, 100 + unit.stats.gold_spread)
		var push_back_destination: Vector2 = ZoneService.get_rand_pos_in_area(pos, dist, 0)
		consumable.drop(pos, 0, push_back_destination)
		_consumables.push_back(consumable)
		return true
	return false

func foxlab_spawn_seed(unit, player_index: int):
	if Utils.foxlab_dependent_summon_hashes.has(unit.enemy_id_hash):
		return
	var timer = foxlab_seed_timers[player_index]
	if timer == null or not timer.is_stopped():
		return
	timer.start()

	var consumable_to_spawn: ConsumableData = ItemService.foxlab_seed_data.duplicate()
	var effects = []
	for effect in consumable_to_spawn.effects:
		if effect.get_id() == "foxlab_seed":
			effects.append(ItemService.foxlab_enemy_seed_effect_map[unit.pool_id])
		else:
			effects.append(effect)
	consumable_to_spawn.effects = effects

	var consumable: Consumable = get_node_from_pool(_consumable_pool_id, _consumables_container)
	if consumable == null:
		consumable = consumable_scene.instance()
		_consumables_container.call_deferred("add_child", consumable)
		var _error = consumable.connect("picked_up", self, "on_consumable_picked_up")
		yield(consumable, "ready")

	consumable.already_picked_up = false
	consumable.consumable_data = consumable_to_spawn
	var seed_texture: Texture = unit.stats.icon if unit.stats.icon else unit.sprite.texture
	consumable.set_texture(seed_texture)
	consumable.scale = Utils.foxlab_fit_item_icon_scale(seed_texture, 1.0)
	var pos = unit.global_position
	var dist= rand_range(150, 200 + unit.stats.gold_spread)
	var push_back_destination: Vector2 = ZoneService.get_rand_pos_in_area(pos, dist, 0)
	consumable.drop(pos, rand_range(0.25*PI, 1.75*PI), push_back_destination)
	_consumables.push_back(consumable)
	RunData.add_tracked_value(player_index, Utils.item_foxlab_salvation_hash, 1, 1)

#面具弹出相关
func _on_foxlab_sec_char_changed(new_characters, player_index):
	var pos = _players[player_index].global_position - Vector2(0, 50)
	for character in new_characters:
		var icon = character.icon
		var icon_scale = Utils.foxlab_fit_item_icon_scale(character.icon)
		_floating_text_manager.display("", pos, Color.white, icon, _floating_text_manager.duration * 2, true,  _floating_text_manager.direction, false, icon_scale)
		pos -= Vector2(30, 30)
	SoundManager2D.play(Utils.get_rand_element(_floating_text_manager.stat_pos_sounds), pos, -10)

func _on_foxlab_gear_recovered(item_data: Resource, player_index: int) -> void:
	if not RunData.wave_in_progress or player_index >= _players.size():
		return
	var player = _players[player_index]
	if not is_instance_valid(player) or player.dead or player.cleaning_up:
		return
	if item_data is WeaponData:
		_on_foxlab_weapon_added(item_data, player_index)
	else:
		foxlab_after_add_item({}, player_index)
		_on_foxlab_item_added(item_data, 1, player_index)

#中途添加武器相关（佛手）
func _on_foxlab_weapon_added(new_weapon: WeaponData, player_index: int):
	var player = _players[player_index]
	if player.dead or player.cleaning_up:
		return

	for effect in new_weapon.effects:
		if effect.key_hash == Keys.hit_protection_hash and effect.value > 0 and effect.get_id() == Effect.get_id():
			player._hit_protection += effect.value

	foxlab_after_add_item({}, player_index)
	player.call_deferred("foxlab_add_weapon", new_weapon)
	_on_foxlab_item_added(new_weapon, 1, player_index)

func _on_foxlab_item_added(new_item, item_count: int, player_index: int):
	call_deferred("_on_foxlab_item_added_core", new_item, item_count, player_index)

func _on_foxlab_item_added_core(new_item, item_count: int, player_index: int):
	if get_tree() == null or get_tree().current_scene != self:
		return
	if _players[player_index].dead:
		return
	var player = _players[player_index]
	var icon_scale = Utils.foxlab_fit_item_icon_scale(new_item.icon)
	var pos = player.global_position - 1.5 * _floating_text_manager.players_add_stats_count[player_index] * _floating_text_manager.offset
	_floating_text_manager.players_add_stats_count[player_index] += 1
	var text_str = ""
	var color:Color
	if item_count >= 0:
		text_str = "+" + str(item_count)
		color = Color(ProgressData.settings.color_positive)
		SoundManager2D.play(Utils.get_rand_element(_floating_text_manager.stat_pos_sounds), player.global_position, -10)
	else:
		text_str = str(item_count)
		color = Color(ProgressData.settings.color_negative)
		SoundManager2D.play(Utils.get_rand_element(_floating_text_manager.stat_neg_sounds), player.global_position, -15)
	if new_item.is_cursed:
		color = Utils.CURSE_COLOR
	elif new_item.is_meca:
		color = Utils.get_evolution_color(1)
	_floating_text_manager.display(text_str, pos, color, new_item.icon,\
			_floating_text_manager.duration * 2.5, true,  _floating_text_manager.direction, false, icon_scale, player_index)

#击杀慢速敌人相关
func _foxlab_process_frozen_unit_kill(unit: Node2D, player_index: int):
	var velocity = unit._integrate_forces_velocity
	if not unit._can_move or velocity.length_squared() < Utils.FOXLAB_FROZEN_SPEED * Utils.FOXLAB_FROZEN_SPEED:
		var frozen_effect = RunData.get_player_effect(Utils.foxlab_stats_on_frozen_enemy_kill_hash, player_index)
		if not frozen_effect.empty():
			for effect in frozen_effect:
				RunData.add_stat(effect[0], effect[1], player_index)
				RunData.add_tracked_value(player_index, Utils.character_foxlab_stargazer_hash, effect[1])
#超度
func _foxlab_enemy_interact(enemy: Node2D):
	var sum= 0
	for player_index in RunData.get_player_count():
		var value = RunData.get_player_effect(Utils.foxlab_enemy_interact_hash, player_index)
		if value > 0:
			RunData.foxlab_current_picking_player = player_index
			RunData.add_gold(-value, foxlab_next_gold_player)
			RunData.foxlab_current_picking_player = -1
			foxlab_next_gold_player = (foxlab_next_gold_player + 1) % RunData.get_player_count()
			foxlab_spawn_seed(enemy, player_index)
			RunData.add_tracked_value(player_index, Utils.item_foxlab_salvation_hash, value, 0)
			sum += value
	if sum > 0:
		on_player_wanted_to_spawn_gold(sum, enemy.global_position, 100)

# 本波额外敌人
func foxlab_process_extra_enemies():
	# 只有进商店才会重置随机敌人，和糖果袋出随机精英一样
	if RunData.foxlab_is_horde_wave == null:
		RunData.foxlab_extra_enemy_groups = [ ]
		var extra_enemies = 0
		for player_index in _players.size():
			for _i in range(Utils.get_stat(Utils.foxlab_extra_enemies_hash, player_index) as int):
				RunData.foxlab_extra_enemy_groups.append_array(Utils.foxlab_pickup_random_group_data())
				extra_enemies += 1
			for _i in range(Utils.get_stat(Utils.foxlab_extra_crash_zone_enemies_hash, player_index) as int):
				RunData.foxlab_extra_enemy_groups.append_array(Utils.foxlab_pickup_random_group_data("ZONE_CRASH_ZONE"))
				extra_enemies += 1
			for _i in range(Utils.get_stat(Utils.foxlab_extra_abyss_enemies_hash, player_index) as int):
				RunData.foxlab_extra_enemy_groups.append_array(Utils.foxlab_pickup_random_group_data("ZONE_ABYSS"))
				extra_enemies += 1

			for _i in range(Utils.get_stat(Utils.foxlab_extra_bosses_hash, player_index) as int):
				RunData.foxlab_extra_enemy_groups.append_array(Utils.foxlab_pickup_random_bosses())
			for _i in range(Utils.get_stat(Utils.foxlab_extra_unknown_elites_hash, player_index) as int):
				RunData.foxlab_extra_enemy_groups.append_array(Utils.foxlab_pickup_random_elites(true))
			for _i in range(Utils.get_stat(Utils.foxlab_extra_elites_hash, player_index) as int):
				RunData.foxlab_extra_enemy_groups.append_array(Utils.foxlab_pickup_random_elites(false))

			var extra_loot_aliens = Utils.get_stat(Utils.foxlab_extra_loot_aliens_hash, player_index) as int
			if extra_loot_aliens > 0:
				RunData.foxlab_extra_enemy_groups.append_array(Utils.foxlab_generate_loot_alien_group_data(extra_loot_aliens, _wave_timer))
			var extra_evil_mobs = Utils.get_stat(Utils.foxlab_extra_evil_mobs_hash, player_index) as int
			if extra_evil_mobs > 0:
				RunData.foxlab_extra_enemy_groups.append_array(Utils.foxlab_generate_evil_mob_group_data(extra_evil_mobs))
		RunData.foxlab_is_horde_wave = (extra_enemies > 4 * _players.size())

	if not RunData.foxlab_extra_enemy_groups.empty():
		if RunData.foxlab_is_horde_wave:
			_is_horde_wave = true
		_wave_manager.add_groups(RunData.foxlab_extra_enemy_groups)

#待处理的经验，亏欠的生命值
func foxlab_process_pending_states():
	for player_index in _players.size():
		var effects = RunData.get_player_effects(player_index)
		var pending_xp = effects[Utils.foxlab_pending_xp_hash]
		if pending_xp > 0:
			RunData.add_xp(pending_xp, player_index)
		effects[Utils.foxlab_pending_xp_hash] = 0
		_players[player_index].foxlab_process_lost_hp()

# 只处理这几个简单的，其他还有非常多只在一开始就判定这一波要不要生效的，不再做处理了
func foxlab_before_add_item(player_index: int) ->Dictionary:
	var pre_states = {}
	for stat in [Keys.hit_protection_hash, Keys.lose_hp_per_second_hash, Keys.temp_stats_per_interval_hash]:
		pre_states[stat] = RunData.get_player_effect(stat, player_index)
	return pre_states

func foxlab_after_add_item(pre_states: Dictionary, player_index: int):
	var player = _players[player_index]
	for stat in [Keys.hit_protection_hash, Keys.lose_hp_per_second_hash, Keys.temp_stats_per_interval_hash]:
		var new_effect = RunData.get_player_effect(stat, player_index)
		match stat:
			Keys.hit_protection_hash:
				var old_effect = pre_states.get(stat)
				if old_effect!= null and new_effect > old_effect:
					player._hit_protection += (new_effect - old_effect)
			Keys.lose_hp_per_second_hash:
				if new_effect > 0 and player._lose_health_timer.is_stopped():
					player._lose_health_timer.start()
			Keys.temp_stats_per_interval_hash:
				if not new_effect.empty() and player._one_second_timer.is_stopped():
					player._one_second_timer.start()

# curse_mode：>0必诅咒；==0不诅咒；<0（默认）按apply_item_effect_modifications的结果
func foxlab_get_item(item_id_hash: int, num: int, player_index: int, curse_mode: int = -1):
	var item_data = ItemService.get_item_from_id(item_id_hash)
	if not item_data == null:
		var pre_states = foxlab_before_add_item(player_index)
		var displayed_item = item_data
		var dlc = null
		if curse_mode > 0:
			dlc = Utils.foxlab_get_dlc("abyssal_terrors")
		for _i in num:
			var actual_item_data = item_data
			if dlc:
				actual_item_data = dlc.curse_item(item_data, player_index, false)
			elif curse_mode < 0:
				actual_item_data = ItemService.apply_item_effect_modifications(item_data, player_index)
			if actual_item_data.my_id_hash == Keys.item_axolotl_hash:
				for effect in actual_item_data.effects:
					if effect is SwapMaxMinStatEffect:
						effect.has_been_applied = false
						effect.stats_swapped = effect._find_min_max_stat_keys(player_index)
			RunData.foxlab_add_item_triggering_stat_gain_effects(actual_item_data, player_index)
			if actual_item_data.is_cursed:
				displayed_item = actual_item_data
		foxlab_after_add_item(pre_states, player_index)
		_on_foxlab_item_added(displayed_item, num, player_index)

##### 重复判定伤害 #####
func _on_foxlab_enemy_area_entered_deferred(hitbox: Area2D, enemy: Node2D):
	if not enemy._pending_die and hitbox.active and hitbox.deals_damage and\
		is_instance_valid(hitbox.from) and not hitbox.from is PlayerExplosion and\
		hitbox.from.player_index != -1:
		var extra_hit:int = RunData.get_player_effect(Utils.foxlab_extra_hit_hash, hitbox.from.player_index)
		if extra_hit > 0:
			var ignored_objects = hitbox.ignored_objects.duplicate()
			for _i in extra_hit:
				hitbox.ignored_objects.erase(enemy)
				enemy.hurt_area_entered_deferred(hitbox)
				if not hitbox.active:
					break
			hitbox.ignored_objects = ignored_objects

func _on_foxlab_enemy_Hurtbox_entered(hitbox: Area2D, enemy: Node2D):
	call_deferred("_on_foxlab_enemy_area_entered_deferred", hitbox, enemy)

func foxlab_change_turret_target(structure: Node2D):
	if EntityService.is_offensive(structure):
		var detect_range:Area2D = structure._range_shape.get_parent()
		detect_range.collision_mask = Utils.PLAYER_BIT
		var _err = detect_range.connect("body_entered", self, "_on_foxlab_turret_Range_body_entered", [structure])
		_err = detect_range.connect("body_exited", self, "_on_foxlab_turret_Range_body_exited", [structure])

func _on_foxlab_turret_Range_body_entered(body: Node, turret: Node) -> void :
	turret.add_outline(Color.skyblue)
	var _err = body.connect("died", self, "_on_foxlab_turret_target_died", [turret])

func _on_foxlab_turret_Range_body_exited(body: Node, turret: Node) -> void :
	body.disconnect("died", self, "_on_foxlab_turret_target_died")
	call_deferred("_foxlab_remove_turret_outline", turret)

func _on_foxlab_turret_target_died(_target: Node, _args: Entity.DieArgs, turret: Node) -> void :
	call_deferred("_foxlab_remove_turret_outline", turret)

func _foxlab_remove_turret_outline(turret: Node) -> void:
	if turret._targets_in_range.empty():
		turret.remove_outline(Color.skyblue)

func _on_foxlab_structure_died(_structure, _die_args) -> void:
	RunData.foxlab_current_living_structures -= 1

func _on_foxlab_EndWaveTimer_timeout() -> void :
	if not _is_wave_failed:
		for player_index in range(RunData.get_player_count()):
			if RunData.get_player_effect_bool(Utils.foxlab_remember_shop_items_hash, player_index):
				RunData.foxlab_forget_item(player_index)

func foxlab_modify_loong_rider_projectile(projectile: Node2D, bonus_bounce: int, ratio: float, enemy: Node2D, player_index: int):
	if not is_instance_valid(projectile):
		return
	projectile._bounce += bonus_bounce
	var col: Color = _foxlab_bullet_color_gradient.interpolate(ratio)
	projectile._sprite.material.set_shader_param("color_A", col)
	projectile._particles2D.modulate = col
	if player_index >= 0:
		var pos = _players[player_index].global_position
		pos = pos - Utils.randi_range(1, 6) * _floating_text_manager.offset
		var enemy_data = {"icon": enemy.sprite.texture}
		var scale = Utils.foxlab_fit_item_icon_scale(enemy_data.icon)
		_floating_text_manager.display("卍", pos , col, enemy.sprite.texture, _floating_text_manager.duration, false,\
			 _floating_text_manager.direction, false, scale)

func foxlab_on_enemy_type_change(delta: int, enemy: Node2D):
	RunData.foxlab_current_different_enemies += delta

	if not is_instance_valid(enemy):
		return

	var strongest_enemy_changed = false
	if foxlab_enemy_hp_priority_queue:
		if delta > 0:
			# 血量越高优先级越高， 所以传入负血量，优先队列是优先级数字越低越靠前
			foxlab_enemy_hp_priority_queue.push(enemy.pool_id, -enemy.stats.get_base_health(RunData.current_wave))
			foxlab_enemy_dmg_priority_queue.push(enemy.pool_id, -enemy.stats.get_base_damage(RunData.current_wave))

		# 场上最强的敌人
		strongest_enemy_changed = (enemy.pool_id == foxlab_enemy_hp_priority_queue.top() or\
			 enemy.pool_id == foxlab_enemy_dmg_priority_queue.top() or\
			 is_equal_approx(-enemy.stats.get_base_health(RunData.current_wave), foxlab_enemy_hp_priority_queue.top_priority()) or\
			 is_equal_approx(-enemy.stats.get_base_damage(RunData.current_wave), foxlab_enemy_dmg_priority_queue.top_priority()) )

		if delta < 0:
			foxlab_enemy_hp_priority_queue.remove(enemy.pool_id)
			foxlab_enemy_dmg_priority_queue.remove(enemy.pool_id)
	if not strongest_enemy_changed:
		return

	for player in _players:
		if player.dead:
			continue
		var player_index = player.player_index
		var projectiles_on_type_change = RunData.get_player_effect(Utils.foxlab_projectile_on_enemy_type_change_hash, player_index)
		if projectiles_on_type_change.empty():
			continue

		var enemy_max_hp = enemy.max_stats.health
		var player_max_hp =  Utils.get_capped_stat(Keys.stat_max_hp_hash, player_index)
		var times_player_max_hp = projectiles_on_type_change[3] / 100.0 * player_max_hp
		if enemy_max_hp < times_player_max_hp:
			continue
		var stats
		if _foxlab_proj_on_death_stat_caches[player_index] != null:
			stats = _foxlab_proj_on_death_stat_caches[player_index]
		else:
			stats = WeaponService.init_ranged_stats(projectiles_on_type_change[1], player_index, true)
			_foxlab_proj_on_death_stat_caches[player_index] = stats

		# hp ratio 在0到1范围内， 且enemy_max_hp越大，比例越大， 子弹颜色越高级
		var hp_ratio = 1 - times_player_max_hp / enemy_max_hp
		var pos = player.global_position
		if stats.shooting_sounds.size() > 0:
			SoundManager2D.play(Utils.get_rand_element(stats.shooting_sounds), pos, stats.sound_db_mod, 0.2)
		var auto_target_enemy: bool = projectiles_on_type_change[2]
		_foxlab_spawn_projectile_args.damage_tracking_key_hash = Utils.character_foxlab_loong_rider_hash
		_foxlab_spawn_projectile_args.from_player_index = player_index
		for i in projectiles_on_type_change[0]:
			var direction = rand_range( - PI, PI)
			if delta > 0 and not enemy is Boss: # 指向导致变化的敌人(BOSS不行，BOSS通过spawned激活的，此时BOSS的位置还未更新)
				direction = (enemy.global_position - pos).angle()
			elif auto_target_enemy:
				var target = Utils.get_rand_element(_entity_spawner.get_all_enemies())
				if target != null and is_instance_valid(target):
					direction = (target.global_position - pos).angle()
			_foxlab_spawn_projectile_args.knockback_direction = Vector2(cos(direction), sin(direction))
			var projectile = WeaponService.spawn_projectile(pos, stats, direction, player, _foxlab_spawn_projectile_args)
			foxlab_modify_loong_rider_projectile(projectile, RunData.foxlab_current_different_enemies, hp_ratio,
				enemy, player_index if i == 0 else -1)

func foxlab_on_entity_birth_timeout(birth):
	_foxlab_entity_birth_entered_players[birth].clear()

func _foxlab_on_EntityBirth_body_entered(body: Node, birth) -> void :
	if not (body is Player):
		return

	if not (birth.type == EntityType.ENEMY or birth.type == EntityType.BOSS):
		return

	var player_index: int = body.player_index
	if player_index in _foxlab_entity_birth_entered_players[birth]:
		return
	_foxlab_entity_birth_entered_players[birth].append(player_index)
	foxlab_process_copy_weapon_on_summon_birth(body,  birth)
	foxlab_process_spawn_landmine(body, birth)

func foxlab_process_copy_weapon_on_summon_birth(player, birth) -> void :
	if not (birth.request.charmed_by < 0 and is_instance_valid(birth.request.source) and birth.request.source is Enemy):
		return

	if player.foxlab_temp_weapons.size() >= RunData.get_player_effect(Utils.foxlab_troubleshooter_crisis_num_hash, player.player_index):
		return

	var copy_effects = RunData.get_player_effect(Utils.foxlab_copy_weapon_on_summon_birth_hash, player.player_index)
	if copy_effects.empty():
		return

	var weapons_ref = RunData.get_player_weapons_ref(player.player_index)
	if weapons_ref.empty():
		return

	for effect_entry in copy_effects:
		var stat_key: int = effect_entry[0]
		var stat_delta: int = effect_entry[1]
		var weapon_count: int = effect_entry[2]

		for _i in weapon_count:
			player.foxlab_add_temp_weapon( Utils.get_rand_element(weapons_ref))
		if stat_delta != 0:
			TempStats.add_stat(stat_key, stat_delta, player.player_index)


# 踩到敌人出生点生成可反复爆炸的地雷（每波最多FOXLAB_MOM_LANDMINE_MAX_PER_WAVE个，魅惑的除外）
func foxlab_process_spawn_landmine(player, birth) -> void :
	if birth.request.charmed_by > 0:
		return

	var count: int = RunData.get_player_effect(Utils.foxlab_spawn_landmine_on_entering_birth_area_hash, player.player_index)
	if count <= 0:
		return

	var to_spawn: int = min(count, Utils.FOXLAB_MOM_LANDMINE_MAX_PER_WAVE - player.foxlab_mom_landmine_spawned_this_wave) as int
	if to_spawn <= 0:
		return
	player.foxlab_mom_landmine_spawned_this_wave += to_spawn

	if player.foxlab_mom_landmine_effect == null:
		player.foxlab_mom_landmine_effect = load(player.FOXLAB_MOM_LANDMINE_EFFECT_PATH).duplicate()
		player.foxlab_mom_landmine_effect.scene = load(player.FOXLAB_MOM_LANDMINE_REUSABLE_SCENE_PATH)

	for _i in to_spawn:
		var pos = _entity_spawner.get_spawn_pos_in_area(birth.global_position, 200)
		var queue = _entity_spawner.queues_to_spawn_structures[player.player_index]
		var request = SpawnRequest.new(EntityType.STRUCTURE, player.foxlab_mom_landmine_effect.scene, pos)
		request.data = player.foxlab_mom_landmine_effect
		queue.push_back(request)

func _on_foxlab_disguise_enemy_tree_exiting(enemy, original_texture, collision_delta: Vector2, hurtbox_delta: Vector2, hitbox_delta: Vector2) -> void :
	enemy.sprite.texture = original_texture
	# 只减去换皮时的缩放差值，保留 set_size 后续添加的成长增量。
	enemy._collision.scale -= collision_delta
	enemy._hurtbox.scale -= hurtbox_delta
	enemy._hitbox.scale -= hitbox_delta
	enemy.disconnect("tree_exiting", self, "_on_foxlab_disguise_enemy_tree_exiting")

func foxlab_display_killed_by_popup(player) -> void :
	var foxlab_popup_layer = CanvasLayer.new()
	foxlab_popup_layer.name = "FoxlabKilledByPopupLayer" + str(player.player_index)
	foxlab_popup_layer.layer = 128
	var foxlab_popup = load("res://ui/menus/pages/killed_by_container.tscn").instance()
	foxlab_popup.name = "FoxlabKilledByPopup" + str(player.player_index)
	foxlab_popup.player_index = player.player_index
	var foxlab_life_bar = _players_ui[player.player_index].life_bar
	var foxlab_life_rect = foxlab_life_bar.get_global_rect()
	var foxlab_xp_bar = _players_ui[player.player_index].xp_bar
	var foxlab_xp_rect = foxlab_xp_bar.get_global_rect()
	var foxlab_viewport_size = get_viewport().get_visible_rect().size
	if foxlab_life_rect.position.x < foxlab_viewport_size.x / 2.0:
		foxlab_popup.margin_left = 24.0
		foxlab_popup.margin_right = 624.0
	else:
		foxlab_popup.margin_left = foxlab_viewport_size.x - 624.0
		foxlab_popup.margin_right = foxlab_viewport_size.x - 24.0
	if foxlab_life_rect.position.y < foxlab_viewport_size.y / 2.0:
		foxlab_popup.margin_top = foxlab_life_rect.position.y
		foxlab_popup.margin_bottom = foxlab_life_rect.position.y + 268.0
	else:
		foxlab_popup.margin_top = foxlab_xp_rect.end.y - 268.0
		foxlab_popup.margin_bottom = foxlab_xp_rect.end.y
	foxlab_set_mouse_ignore(foxlab_popup)
	var foxlab_popup_timer = Timer.new()
	foxlab_popup_timer.one_shot = true
	foxlab_popup_timer.wait_time = 1.5
	var _error_foxlab_popup_timer = foxlab_popup_timer.connect("timeout", foxlab_popup_layer, "queue_free")
	foxlab_popup.add_child(foxlab_popup_timer)
	foxlab_popup_layer.add_child(foxlab_popup)
	add_child(foxlab_popup_layer)
	foxlab_popup_timer.start()

func foxlab_set_mouse_ignore(node) -> void :
	if node is Control:
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for foxlab_child in node.get_children():
		foxlab_set_mouse_ignore(foxlab_child)

##############扩展################
func _on_WaveTimer_timeout() -> void :
	for player_index in range(RunData.get_player_count()):

		# 先移除临时武器，避免排险者的觉醒会合入临时武器
		_players[player_index].foxlab_remove_temp_weapon()

		# 敌袭结束后获得道具；条目格式：[道具key, 个数, 诅咒标记]
		for receive_item_effect in RunData.get_player_effect(Utils.foxlab_effect_receive_item_at_wave_end_hash, player_index):
			foxlab_get_item(receive_item_effect[0], receive_item_effect[1], player_index, receive_item_effect[2])

		var gain_effects = RunData.get_player_effect(Utils.foxlab_gain_scapegoat_no_hurt_hash, player_index)
		if !(gain_effects.empty() or RunData.foxlab_nb_died_scapegoat[player_index]):
			for gain_effect in gain_effects:
				foxlab_get_item(gain_effect[0], gain_effect[1], player_index)

	Utils._foxlab_vanilla_convert = true
	._on_WaveTimer_timeout()
	Utils._foxlab_vanilla_convert = false

	for player_index in range(RunData.get_player_count()):
		var effects = RunData.get_player_effects(player_index)

		if foxlab_original_piercing[player_index]:
			effects[Keys.pierce_on_crit_hash] += foxlab_original_piercing[player_index]
			effects[Keys.bounce_on_crit_hash] -= foxlab_original_piercing[player_index]

		var pending_material = effects[Utils.foxlab_pending_material_hash]
		if pending_material != 0:
			RunData.add_gold(pending_material, player_index)
			RunData.emit_signal("stat_added", Keys.stat_materials_hash, pending_material, - 15.0, player_index)
			effects[Utils.foxlab_pending_material_hash] = 0


func on_levelled_up(player_index: int) -> void :
	.on_levelled_up(player_index)
	var effects = RunData.get_player_effects(player_index)
	effects[Keys.stat_levels_hash] = RunData.get_player_level(player_index)

	var bonus_crate = RunData.get_player_effect(Utils.foxlab_level_up_bonus_crate_hash, player_index)
	if bonus_crate < 1:
		return

	# 1.2.0.0 can suppress upgrade generation, so the parent may not append a record.
	if _upgrades_to_process[player_index].empty():
		return
	var upgrade = _upgrades_to_process[player_index].back()
	var consumable_tier = Tier.UNCOMMON
	if upgrade.level % 5 == 0:
		consumable_tier = Tier.LEGENDARY
	var consumable_to_drop = ItemService.get_consumable_for_tier(consumable_tier).duplicate()
	consumable_to_drop.icon = preload("res://mods-unpacked/JonathanFox-FoxLab/contents/items/characters/bounty_hunter/cursed_chest.png")
	for _i in range(bonus_crate):
		var consumable_to_process = UpgradesUI.ConsumableToProcess.new()
		consumable_to_process.consumable_data = consumable_to_drop
		consumable_to_process.player_index = player_index
		_consumables_to_process[player_index].push_back(consumable_to_process)
		_things_to_process_player_containers[player_index].consumables.add_element(consumable_to_drop)

func _on_HalfWaveTimer_timeout() -> void :
	Utils._foxlab_vanilla_convert = true
	._on_HalfWaveTimer_timeout()
	Utils._foxlab_vanilla_convert = false

	var multi_stats = RunData.concat_all_player_effects(Utils.foxlab_multiply_stats_half_wave_hash).size()
	if multi_stats or RunData.concat_all_player_effects(Utils.foxlab_always_convert_stats_half_wave_hash).size() > 0:
		_wave_timer_label.change_color(Color.deepskyblue)

	if multi_stats:
		var bg_changed=false
		for i in range(RunData.get_player_count()):
			if RunData.foxlab_is_midnight[i]:
				_wave_timer_label.change_color(Utils.CURSE_COLOR)
				_floating_text_manager.display("FOXLAB_MIDNIGHT", _floating_text_manager.players[i].global_position, Utils.CURSE_COLOR)
				var player_ui = _players_ui[i]
				player_ui.gold.gold_label.add_color_override("font_color", Utils.CURSE_COLOR)
				if not bg_changed:
					RunData.reset_background()
					_tile_map.tile_set.tile_set_texture(0, RunData.get_background().get_tiles_sprite())
					_tile_map.outline.modulate = RunData.get_background().outline_color
					MusicManager.play(0)
					bg_changed = true

	for i in range(RunData.get_player_count()):
		if RunData.get_stat(Keys.stat_curse_hash, i) < 0:
			_players[i].foxlab_add_curse_particle()

	EntityService.reset_cache()

func _on_enemy_died(enemy, args: Entity.DieArgs) -> void :
	._on_enemy_died(enemy, args)
	if args.cleaning_up or _cleaning_up:
		return


	foxlab_enemy_summary[enemy.pool_id] -= 1
	if foxlab_enemy_summary[enemy.pool_id] == 0:
		foxlab_on_enemy_type_change(-1, enemy)

	# Utils.foxlab_log("killer: ", args.from, "is enemy: ", args.from is Enemy)
	if args.from is Enemy:
		_foxlab_enemy_interact(enemy)
	if args.enemy_killed_by_player and args.killed_by_player_index >= 0 and args.killed_by_player_index < RunData.get_player_count():
		var player_index = args.killed_by_player_index

		# 记录击杀过的敌人（消耗材料袋召唤用）：统一记录到0号玩家，全队共享
		var killed_enemies:Dictionary = RunData.get_player_effect(Utils.foxlab_killed_enemies_hash, 0)
		if enemy is Boss:
			killed_enemies[Utils.foxlab_killed_boss_hash][enemy.enemy_id_hash] = 1
		elif enemy.is_loot or not enemy.can_be_charmed:
			killed_enemies[Utils.foxlab_killed_looting_enemies_hash][enemy.enemy_id_hash] = 1

		for near_effect in RunData.get_player_effect(Utils.foxlab_heal_when_kill_nearby_hash, player_index):
			if not Utils.get_chance_success(near_effect[2] / 100.0):
				continue
			var player = _players[player_index]
			var dist_to_player = enemy.global_position.distance_squared_to(player.global_position)
			# 地雷、Bonk狗的爆炸可以监测，爆炸炮塔不行，原版代码没为受击之后触发的爆炸设置from，缺省设置成了PlayerExplosion
			if args.from is Pet or args.from is Structure:
				dist_to_player = min(enemy.global_position.distance_squared_to(args.from.global_position), dist_to_player)
			if dist_to_player <= pow(Utils.FOXLAB_BASE_NEARBY_KILL_DIST + WeaponService.sum_scaling_stat_values([[near_effect[0], near_effect[1]/100.0]], player_index), 2):
				if player.on_healing_effect(1, Utils.item_foxlab_inner_indomitable_hash) <= 0:
					RunData.add_gold(1, player_index)
					RunData.add_tracked_value(player_index, Utils.item_foxlab_inner_indomitable_hash, 1, 1)
					_floating_text_manager.display("", enemy.global_position - Vector2(40, 0), Color.white, ItemService.foxlab_kill_nearby_icon, \
						_floating_text_manager.duration, false, _floating_text_manager.direction, false)

		var effects = RunData.get_player_effect(Utils.foxlab_gain_stat_every_killed_enemies_hash, player_index)
		if not effects.empty():
			foxlab_enemy_killed_this_wave[player_index] += 1
			RunData.add_tracked_value(player_index, Utils.character_foxlab_bloody_wolf_hash, 1)
			for effect in effects:
				var num_killed = foxlab_enemy_killed_this_wave[player_index]
				var num = effect[2]
				if num <= 0:
					foxlab_enemy_killed_this_wave_piecewise[player_index][effect[0]] += 1
					num = max(1, abs(RunData.get_player_effect(effect[0], player_index)))
					num_killed = foxlab_enemy_killed_this_wave_piecewise[player_index][effect[0]]
				if num_killed % (num as int) == 0:
					if effect.size() > 3:
						if foxlab_gain_stat_every_killed_enemies[player_index][effect[0]] >= effect[3]:
							continue
						else:
							foxlab_gain_stat_every_killed_enemies[player_index][effect[0]] += effect[1]
					RunData.add_stat(effect[0], effect[1], player_index)
					if effect[2] <= 0:
						# Utils.foxlab_log("num: %d, num_killed: %d, total: %d" % [num, num_killed, foxlab_enemy_killed_this_wave[player_index]])
						foxlab_enemy_killed_this_wave_piecewise[player_index][effect[0]] = 0

		effects = RunData.get_player_effect(Utils.foxlab_gain_stat_every_killed_bosses_hash, player_index)
		if enemy is Boss and not effects.empty():
			foxlab_boss_killed_this_wave[player_index] += 1
			for effect in effects:
				var num_killed = foxlab_boss_killed_this_wave[player_index]
				var num = effect[2]
				if num_killed % (num as int) == 0:
					RunData.add_stat(effect[0], effect[1], player_index)

func _on_EntitySpawner_enemy_spawned(enemy) -> void :
	._on_EntitySpawner_enemy_spawned(enemy)
	var _error_took_damage = enemy.connect("took_damage", self, "_on_enemy_took_damage_foxlab")
	if not enemy.pool_id in foxlab_enemy_summary:
		foxlab_enemy_summary[enemy.pool_id] = 0

	# entityspawner 不会给boss发respawned信号，所以在这里判断
	if enemy is Boss:
		if foxlab_enemy_summary[enemy.pool_id] == 0:
			foxlab_on_enemy_type_change(1, enemy)
		foxlab_enemy_summary[enemy.pool_id] += 1

	if foxlab_should_check_extra_hit:
		var hurtbox = enemy.get_node("Hurtbox")
		var _err = hurtbox.connect("area_entered", self, "_on_foxlab_enemy_Hurtbox_entered", [enemy])

func _on_EntitySpawner_enemy_respawned(enemy) -> void :
	._on_EntitySpawner_enemy_respawned(enemy)

	# 如果给boss发了respawned，这里要屏蔽，避免多加（比如反应堆召唤的会发）
	if not enemy is Boss:
		if foxlab_enemy_summary[enemy.pool_id] == 0:
			foxlab_on_enemy_type_change(1, enemy)
		foxlab_enemy_summary[enemy.pool_id] += 1

	if is_instance_valid(enemy.source_spawner) and enemy.source_spawner is Enemy and not enemy._is_charmed:
		_foxlab_enemy_interact(enemy)

	if enemy.source_spawner is Reference and "foxlab_scene" in enemy.source_spawner:
		if enemy.is_connected("tree_exiting", self, "_on_foxlab_disguise_enemy_tree_exiting"):
			enemy.disconnect("tree_exiting", self, "_on_foxlab_disguise_enemy_tree_exiting")
		var disguise = ItemService.foxlab_get_enemy_entry_by_scene(enemy.source_spawner.foxlab_scene)
		var collision_radii: Vector3 = disguise.collision_radii
		var original_texture: Texture = enemy.sprite.texture
		var collision_ratio: float = collision_radii.x / enemy._collision.shape.radius
		var hurtbox_ratio: float = collision_radii.y / enemy._hurtbox._collision.shape.radius
		var hitbox_ratio: float = collision_radii.z / enemy._hitbox._collision.shape.radius
		var collision_delta: Vector2 = enemy._collision.scale * (collision_ratio - 1.0)
		var hurtbox_delta: Vector2 = enemy._hurtbox.scale * (hurtbox_ratio - 1.0)
		var hitbox_delta: Vector2 = enemy._hitbox.scale * (hitbox_ratio - 1.0)
		enemy.connect("tree_exiting", self, "_on_foxlab_disguise_enemy_tree_exiting", [enemy, original_texture, collision_delta, hurtbox_delta, hitbox_delta])
		enemy.sprite.texture = disguise.texture
		enemy._collision.scale *= collision_ratio
		enemy._hurtbox.scale *= hurtbox_ratio
		enemy._hitbox.scale *= hitbox_ratio
		if not enemy is EvilMob:
			enemy.can_drop_loot = false

func _on_EntitySpawner_neutral_spawned(neutral) -> void :
	._on_EntitySpawner_neutral_spawned(neutral)
	var _error_took_damage = neutral.connect("took_damage", self, "_on_neutral_took_damage_foxlab")

func _on_EntitySpawner_players_spawned(players: Array) -> void :
	._on_EntitySpawner_players_spawned(players)
	foxlab_process_extra_enemies()
	foxlab_process_pending_states()

func _on_EntitySpawner_structure_spawned(structure) -> void :
	._on_EntitySpawner_structure_spawned(structure)
	var _error_died = structure.connect("died", self, "_on_foxlab_structure_died")
	if RunData.get_player_effect_bool(Utils.foxlab_turret_target_hash, structure.player_index):
		call_deferred("foxlab_change_turret_target", structure)

func _on_EntitySpawner_structure_respawned(structure):
	._on_EntitySpawner_structure_respawned(structure)
	RunData.foxlab_current_living_structures += 1

func on_upgrade_selected(upgrade_data: UpgradeData, upgrade) -> void :
	if upgrade_data.has_meta("foxlab_item"):
		RunData.foxlab_add_item_triggering_stat_gain_effects(upgrade_data.get_meta("foxlab_item"), upgrade.player_index)
	else:
		.on_upgrade_selected(upgrade_data, upgrade)

func clean_up_room() -> void :
	.clean_up_room()
	for timer in foxlab_seed_timers:
		if timer is Timer:
			timer.stop()

func _on_player_died(player, args) -> void:
	RunData.foxlab_killed_by_textures[player.player_index] = null
	if is_instance_valid(args.from) and args.from is Enemy:
		var source = args.from.source_spawner
		if source is Reference and "foxlab_scene" in source:
			RunData.foxlab_killed_by_textures[player.player_index] = args.from.sprite.texture
	if RunData.is_coop_run:
		foxlab_display_killed_by_popup(player)
	# TODO(jona): vanilla bug
	# 原版固定显示0号玩家，改为显示最后阵亡的玩家
	var foxlab_killed_by_container = _retry_wave.get_node_or_null("Menu/KilledByContainer")
	if foxlab_killed_by_container != null:
		foxlab_killed_by_container.player_index = player.player_index
	._on_player_died(player, args)

func _on_player_health_updated(player, current_val: int, max_val: int) -> void :
	._on_player_health_updated(player, current_val, max_val)

	var player_ui = _players_ui[player.player_index]

	var player_life_bar = player_ui.player_life_bar
	if player_life_bar.visible and current_val >= max_val:
		player_life_bar.visible = false

	var lost_hp = RunData.get_player_effect(Utils.foxlab_lost_hp_hash, player.player_index)
	if lost_hp > 0:
		var life_label:Label = player_ui.life_label
		if life_label.visible:
			life_label.text = str(-lost_hp) + " | " + life_label.text

func on_gold_picked_up(gold: Node, player_index: int) -> void :
	RunData.foxlab_current_picking_player = player_index
	.on_gold_picked_up(gold, player_index)
	RunData.foxlab_current_picking_player = -1

func on_stats_updated(player_index: int) -> void :
	.on_stats_updated(player_index)
	_foxlab_proj_on_death_stat_caches[player_index] = null
	_players[player_index].foxlab_burning_data = null
	_foxlab_explode_on_burn_stats[player_index] = null

# 扩展 entity_birth.gd 兼容性不好（The BOSS rush）
func add_birth(instance: EntityBirth) -> void :
	.add_birth(instance)
	instance.connect("body_entered", self, "_foxlab_on_EntityBirth_body_entered", [instance])
	instance.connect("birth_timeout", self, "foxlab_on_entity_birth_timeout")
	_foxlab_entity_birth_entered_players[instance] = [ ]

func _ready():
	var _err = RunData.connect("foxlab_sec_char_changed", self, "_on_foxlab_sec_char_changed")
	_err = RunData.connect("foxlab_weapon_added", self, "_on_foxlab_weapon_added")
	_err = RunData.connect("foxlab_item_added", self, "_on_foxlab_item_added")
	_err = RunData.connect("foxlab_gear_recovered", self, "_on_foxlab_gear_recovered")
	_err = _end_wave_timer.connect("timeout", self, "_on_foxlab_EndWaveTimer_timeout")

	foxlab_receive_item_stat_ready()
	foxlab_spawn_enemy_via_gold_bag_ready()
	foxlab_copy_pets_structures_ready()
	foxlab_mutation_ready()
	foxlab_piercing_is_bounce_ready()
	foxlab_gain_stat_every_killed_enemies_ready()
	foxlab_seed_timers_ready()
	foxlab_extra_hit_ready()
	foxlab_enemy_priority_queue_ready()

func _on_neutral_died(neutral, args: Entity.DieArgs) -> void :
	._on_neutral_died(neutral, args)
	if args.cleaning_up or _cleaning_up:
		return
	var player_index: int = neutral._die_args_unit.killed_by_player_index
	if player_index >= 0 and player_index < RunData.get_player_count():
		_foxlab_process_frozen_unit_kill(neutral, player_index)
