extends TextureRect

# Jeden slot v okne inventare: ikona, pocet, cena a info okno pri najeti mysi.
# Vybavena vec (prut/hook/bait) je v inventari ve vlastnim poli vlevo (showinv.gd).

var item
@onready var vis = get_node("ItemVis")
@onready var amount = get_node("Amount")
@onready var price = get_node("Price")
@onready var info = get_node("Info")

func _ready() -> void:
	vis.gui_input.connect(_on_item_vis_gui_input)

# Kliknuti na prut / hook / bait = zacne se pouzivat (presune se do pole vlevo)
func _on_item_vis_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if item and item.get("type", -1) in Inventory.GEAR_TYPES:
			info.visible = false
			Inventory._equipItem(item)
			var inv_ui = UiHelpers._findUI(self)
			if inv_ui:
				inv_ui._show()


# Prekresli slot podle item (Empty = prazdny slot)
func _update() -> void:
	var empty = item["name"] == "Empty"
	vis.visible = !empty
	amount.visible = !empty
	price.visible = false
	if empty:
		return
	vis.texture = load(item["ref"])
	UiHelpers._applyIconScale(vis, item)
	amount.text = str(item["amount"])
	var p = Inventory._sellPrice(item)
	if p > 0:
		price.visible = true
		UiHelpers._setPrice(price, p)


# Najeti mysi = ukaze info okno s popisem itemu
func _on_item_vis_mouse_entered() -> void:
	if item["name"] != "Empty":
		info.visible = true
		info.get_child(0).text = item["name"]
		info.get_child(1).text = Inventory._itemInfoText(item)
		UiHelpers._placeInfo(info, self)
		UiHelpers._fitInfo(info)


# Odjeti mysi = schova info okno
func _on_item_vis_mouse_exited() -> void:
	info.visible = false
