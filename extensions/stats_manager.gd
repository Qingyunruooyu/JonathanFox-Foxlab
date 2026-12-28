extends "res://global/stats_manager.gd"

######## 扩展 ######

# TODO(jona): vanilla bug
# 原版按场景文件名缓存结构属性，导致同场景的机械化构筑物白给，临时给is_cursed即可独立运算
func _dequeue_structures() -> void:
	var marked_structures = []
	var spawn_data: Dictionary = _entity_spawner.foxlab_pets_structures_node_data_map
	for queue in _structure_queues:
		for structure in queue:
			if structure.dead or structure.is_cursed:
				continue
			var effect = spawn_data.get(structure)
			if effect != null and effect.curse_factor == Utils.FOXLAB_MECA_STRUCTURE_CURSE_MARKER:
				structure.is_cursed = true
				marked_structures.append(structure)

	._dequeue_structures()
	for structure in marked_structures:
		structure.is_cursed = false
