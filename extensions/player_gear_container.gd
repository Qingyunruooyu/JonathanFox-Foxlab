extends "res://ui/menus/shop/player_gear_container.gd"

# TODO(jona): vanilla bug
# 原版 PlayerGearContainer 不把 player_index 转发给子 InventoryContainer，其 _elements 只在 _ready 时固定为 0，coop 玩家2-4的背包元素弹窗/焦点归属错人
func set_items_data(items: Array) -> void :
	items_container._elements.player_index = player_index
	.set_items_data(items)

func set_weapons_data(weapons: Array) -> void :
	weapons_container._elements.player_index = player_index
	.set_weapons_data(weapons)
