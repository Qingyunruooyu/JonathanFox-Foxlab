extends "res://entities/units/enemies/jungle/bosses/brachiosaurus/brachiosaurus_foot/brachiosaurus_foot.gd"

# TODO(jona): vanilla bug
# 原版腕龙脚用 find_node("Brachiosaurus") 绑宿主，多腕龙同场时所有脚都绑到同名第一只身上
func set_source(source) -> void :
	.set_source(source)
	if is_instance_valid(source) and source is Enemy and source != dino_mom and source.enemy_id == "brachiosaurus":
		dino_mom = source
		_is_meca = source._is_meca
		_is_mutant = source._is_mutant
		if source._current_movement_behavior != null:
			source._current_movement_behavior.move_away()
