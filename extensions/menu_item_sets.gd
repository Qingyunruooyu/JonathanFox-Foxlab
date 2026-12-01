extends "res://ui/menus/pages/menu_item_sets.gd"

const FOXLAB_ITEM_SET_ID = "jonathanfox_foxlab"
const FOXLAB_EXCLUSIVE_ITEMS_LABEL = "FOXLAB_EXCLUSIVE_ITEMS"
const FOXLAB_INVENTORY_CONTAINER_SCENE = "res://ui/menus/shop/inventory_container.tscn"
const FOXLAB_ELEMENTS_PATH = "ScrollSizeContainer/ScrollContainer/Elements"
const FOXLAB_SORT_BUTTON_PATH = "HBoxContainer/Sort_Inventory_button"

var _foxlab_exclusive_inventory = null

func _foxlab_get_exclusive_inventory():
	if _foxlab_exclusive_inventory != null:
		return _foxlab_exclusive_inventory
	var inventory = load(FOXLAB_INVENTORY_CONTAINER_SCENE).instance()
	inventory.name = "FoxlabExclusiveItems"
	inventory.reserve_column_count = inventory_items.reserve_column_count
	inventory.auto_resize_by_raws = inventory_items.auto_resize_by_raws
	inventory.display_locked_icon = inventory_items.display_locked_icon
	var sort_button = inventory.get_node(FOXLAB_SORT_BUTTON_PATH)
	var items_sort_button = inventory_items.get_node(FOXLAB_SORT_BUTTON_PATH)
	sort_button.by_default = items_sort_button.by_default
	sort_button.locked_elements_last = items_sort_button.locked_elements_last
	inventory.get_node(FOXLAB_ELEMENTS_PATH).element_size = inventory_items._elements.element_size
	var container = inventory_items.get_parent()
	container.add_child(inventory)
	container.move_child(inventory, inventory_items.get_index() + 1)
	_popup_manager.connect_inventory_container(inventory)
	var _err = inventory._elements.connect("element_hovered", self, "_on_element_focused")
	_err = inventory._elements.connect("element_focused", self, "_on_element_focused")
	_err = inventory._elements.connect("element_unhovered", self, "_on_element_unfocused")
	_err = inventory._elements.connect("element_unfocused", self, "_on_element_unfocused")
	_foxlab_exclusive_inventory = inventory
	return inventory

func _foxlab_hide_exclusive_inventory() -> void:
	if _foxlab_exclusive_inventory == null:
		return
	_foxlab_exclusive_inventory.hide()
	_foxlab_exclusive_inventory._elements.set_elements([])

######## 扩展 ######

func _focus(_button: UpdateEntryButton) -> void:
	var update = _button._get_update()
	if update.id != FOXLAB_ITEM_SET_ID:
		._focus(_button)
		_foxlab_hide_exclusive_inventory()
		return
	var normal_items: Array = []
	var exclusive_items: Array = []
	var replacement_ids: Array = _get_replacement_ids(update.item_set.items)
	for item in update.item_set.items:
		if _is_hidden_in_item_set(item) or replacement_ids.has(item.my_id):
			continue
		if item.can_be_looted:
			normal_items.append(item)
		else:
			exclusive_items.append(_with_item_lock_state(item))
	var filtered_update = update.duplicate()
	var filtered_set = update.item_set.duplicate()
	filtered_set.items = normal_items
	filtered_update.item_set = filtered_set
	_button.update = filtered_update
	._focus(_button)
	_button.update = update
	_fill_inventory(_foxlab_get_exclusive_inventory(), FOXLAB_EXCLUSIVE_ITEMS_LABEL, exclusive_items)
