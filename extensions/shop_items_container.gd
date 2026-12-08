extends "res://ui/menus/shop/shop_items_container.gd"

func foxlab_on_buy_button_pressed(shop_item) -> void :
	if not RunData.is_coop_run or not shop_item.active:
		return
	if shop_item.item_data == null or not shop_item.item_data.is_meca or shop_item.effect_choice_selected >= 0:
		return
	var focused = Utils.get_player_focused_control(self, player_index)
	if focused != shop_item._effect_button_0 and focused != shop_item._effect_button_1:
		give_focus_to_mecha_choice(shop_item)

## 扩展 ##

func connect_shop_items() -> void :
	.connect_shop_items()
	for shop_item in _shop_items:
		if not shop_item.is_connected("buy_button_pressed", self, "foxlab_on_buy_button_pressed"):
			shop_item.connect("buy_button_pressed", self, "foxlab_on_buy_button_pressed")
