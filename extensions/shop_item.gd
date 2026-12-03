extends "res://ui/menus/shop/shop_item.gd"

onready var foxlab_material_icon = preload("res://items/materials/material_ui.png")

const FOXLAB_PAUSE_BAN_BLOCK_MSEC = 2000

var _foxlab_steal_timer: Timer
var foxlab_unpause_msec: int = -1

func foxlab_pause_ban_blocked() -> bool :
	var tree = get_tree()
	if tree == null:
		return false
	if tree.paused:
		return true
	return foxlab_unpause_msec >= 0 and OS.get_ticks_msec() - foxlab_unpause_msec < FOXLAB_PAUSE_BAN_BLOCK_MSEC

## 扩展 ##

func set_shop_item(p_item_data: ItemParentData, p_wave_value: int = RunData.current_wave)->void :
	var grafted = Utils.foxlab_graft_buddhas_hand_display(p_item_data, player_index)
	if grafted != null:
		p_item_data = grafted
	.set_shop_item(p_item_data, p_wave_value)
	if !RunData.get_player_effect_bool(Keys.hp_shop_hash, player_index):
		if RunData.is_coop_run:
			_button.set_material_icon(foxlab_material_icon, CoopService.get_player_color(player_index))
		else:
			_button.set_material_icon(foxlab_material_icon, Utils.GOLD_COLOR)

func manage_effect_choice_button_visibility() -> void :
	.manage_effect_choice_button_visibility()
	var effect_options = []
	for effect in item_data.effects:
		if effect is EffectOption:
			effect_options.append(effect)
	for i in effect_options.size():
		if effect_options[i].value < 0:
			var button = _effect_button_0 if i == 0 else _effect_button_1
			button.set_text(str(effect_options[i].value))

func steal_item() -> void :
	#既能偷又能锁，则双击是偷，单击只会切换锁定
	if not _lock_button.disabled:
		if _foxlab_steal_timer == null:
			_foxlab_steal_timer = Timer.new()
			_foxlab_steal_timer.wait_time = 0.3
			_foxlab_steal_timer.one_shot = true
			add_child(_foxlab_steal_timer)
		if _foxlab_steal_timer.is_stopped():
			_foxlab_steal_timer.start()
			return
	.steal_item()

# TODO(jona): vanilla bug
# 原版商店场景整树 pause_mode=PROCESS 且 base_shop._input 无暂停守卫，泄漏的 B 键输入会在暂停/返回商店后意外禁掉道具或拆掉武器
func _notification(what):
	if what == NOTIFICATION_UNPAUSED:
		foxlab_unpause_msec = OS.get_ticks_msec()

func _on_BanButton_button_down():
	if foxlab_pause_ban_blocked():
		return
	._on_BanButton_button_down()

func _release_BanButton():
	if foxlab_pause_ban_blocked():
		ban_button_pressed = false
		return
	._release_BanButton()

func _on_BanButton_pressed():
	if foxlab_pause_ban_blocked():
		return
	._on_BanButton_pressed()

func _on_DismantleButton_pressed():
	if foxlab_pause_ban_blocked():
		Utils.foxlab_log("foxlab_pause_ban_block dismantle id=", item_data.my_id, " player=", player_index)
		return
	._on_DismantleButton_pressed()

func ban_item() -> void :
	if foxlab_pause_ban_blocked():
		Utils.foxlab_log("foxlab_pause_ban_block swallowed id=", item_data.my_id, " player=", player_index, " paused=", get_tree().paused)
		return
	.ban_item()