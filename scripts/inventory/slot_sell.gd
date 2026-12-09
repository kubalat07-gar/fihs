extends TextureRect

# Slot v obchode (prodej): ukaze prodejni cenu (vcetne boostu),
# tlacitko proda 1 kus za penize.

var item
var sellPrice = 0
@onready var vis = get_node("ItemVis")
@onready var amount = get_node("Amount")
@onready var price = get_node("Price")
@onready var button = get_node("Button")
@onready var info = get_node("Info")

# Prekresli slot podle item (Empty = prazdny slot)
func _update() -> void:
	var empty = item["name"] == "Empty"
	vis.visible = !empty
	amount.visible = !empty
	button.visible = !empty
	price.visible = false
	if empty:
		return
	vis.texture = load(item["ref"])
	UiHelpers._applyIconScale(vis, item)
	amount.text = str(item["amount"])
	# boost se jen pricita k zobrazene cene, item["price"] se nemeni
	sellPrice = Inventory._sellPrice(item)
	if sellPrice > 0:
		price.visible = true
		UiHelpers._setPrice(price, sellPrice)


# Prodej 1 kusu (veci s cenou 0 prodat nejdou)
func _on_button_pressed() -> void:
	if item["name"] != "Empty" and sellPrice != 0:
		Inventory._addMoney(sellPrice)
		Inventory._loseItem({"name" = item["name"], "amount" = 1})
		UiHelpers._findUI(self)._show()


# Najeti mysi = info okno (u ryb i modifier)
func _on_button_mouse_entered() -> void:
	if item["name"] != "Empty":
		info.visible = true
		info.get_child(0).text = item["name"]
		info.get_child(1).text = Inventory._itemInfoText(item, true)
		UiHelpers._placeInfo(info, self)
		UiHelpers._fitInfo(info)


func _on_button_mouse_exited() -> void:
	info.visible = false
