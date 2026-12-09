extends TextureRect

# Slot v akvarku (jeden druh ryby): pocet ryb, level, tlacitko + / MAX
# a info okno s boosty.

var item
@onready var vis = get_node("ItemVis")
@onready var amount = get_node("Amount")
@onready var level = get_node("Amount2")
@onready var info = get_node("Info")
@onready var add = get_node("Add")

# Prekresli slot podle boostu (item = zaznam z Inventory.boosts)
func _update() -> void:
	var empty = item["name"] == "Empty"
	for n in [vis, amount, level, add]:
		n.visible = !empty
	if empty:
		return
	vis.texture = load(item["ref"])
	# ryba, kterou jeste v akvarku nemas, je tmava
	vis.modulate = Color(1, 1, 1) if item["amount"] > 0 else Color(0.15, 0.15, 0.2)
	amount.text = str(item["amount"])
	level.text = str(item["level"])
	if item["next"] <= 0:
		# max level: misto + je napis MAX a dalsi ryby uz pridat nejdou
		_setAddButton("MAX", true, 14, Color(1, 0.85, 0.2), 8, 56)
	else:
		# + jde zmacknout jen kdyz mas tuhle rybu v inventari
		var noFish = Inventory._cheapestFish(item["fish"]).is_empty()
		_setAddButton("+", noFish, 22, Color(0.7, 0.7, 0.7), 18, 46)

func _setAddButton(text: String, disabled: bool, font_size: int, disabledColor: Color, left: float, right: float) -> void:
	add.text = text
	add.disabled = disabled
	add.add_theme_font_size_override("font_size", font_size)
	add.add_theme_color_override("font_disabled_color", disabledColor)
	add.offset_left = left
	add.offset_right = right


# Najeti mysi = info okno (pocet, dalsi milestone, boosty)
func _on_item_vis_mouse_entered() -> void:
	if item["name"] != "Empty":
		info.visible = true
		info.get_child(0).text = item.get("fish", item["name"])
		var txt = "Current: " + str(item["amount"]) + "\nNext: " + (str(item["next"]) if item["next"] > 0 else "MAX")
		txt += "\n" + Inventory._boostText(item)   # boost, ktery dava tahle ryba
		UiHelpers._coinText(info.get_child(1), txt)   # "$" = ikona mince
		UiHelpers._fitInfo(info)


# Zelene + : da do akvarka nejlevnejsi rybu tohoto druhu z inventare
func _on_add_pressed() -> void:
	if item == null or item["name"] == "Empty" or item["next"] <= 0:
		return
	var fish = Inventory._cheapestFish(item["fish"])
	if fish.is_empty():
		return
	Inventory._addToAquarium(fish)
	UiHelpers._findUI(self)._show()


func _on_item_vis_mouse_exited() -> void:
	info.visible = false
